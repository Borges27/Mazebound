--!strict
-- Tells this player what to do: who they are, the task they are on, its next step and where that is.
-- The task is their own profession's first one that can be done now; then the ones they cover.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cold = require(Shared:WaitForChild("Cold"))
local Daylight = require(Shared:WaitForChild("Daylight"))
local Hunger = require(Shared:WaitForChild("Hunger"))
local Paper = require(Shared:WaitForChild("Paper"))
local Professions = require(Shared:WaitForChild("Professions"))
local Ride = require(Shared:WaitForChild("Ride"))

local ORDER = { "Medic", "Builder", "Farmer", "Cook", "Maintainer", "Runner" }
local GLADE_EDGE = 245 -- from the middle to the walls
local GATE = Vector3.new(0, 4, 252) -- the south one, by the Map Room, opens by day for the Runners
local FIRE = Vector3.new(-62, 2, 40) -- Council.FirePit
local SKETCHES = 4 -- worth going back to draw
local NEAR = 9 -- the prompt itself takes over from the marker

local player = Players.LocalPlayer
local work = ReplicatedStorage:WaitForChild("Work")
local owner: { [string]: { string } } = {} -- of the tasks that belong to a profession
for profession, list in Professions.TASKS do
	for _, job in list do
		owner["Done_" .. job.id] = { profession, job.text }
	end
end

type Goal = { profession: string, job: Professions.Task, step: number, text: string, target: Instance | Vector3 | nil, blocked: boolean? }

---------------------------------------------------------------- what to do

local function duty(profession: string): number?
	return player:GetAttribute("Duty_" .. profession) :: number?
end

local function living(): number
	local count = 0
	for _, other in Players:GetPlayers() do
		local condition = other:GetAttribute("Condition")
		if condition and condition ~= "Dead" and not other:GetAttribute("Escaped") then
			count += 1
		end
	end
	return count
end

local function progress(job: Professions.Task): (number, number)
	return (work:GetAttribute("Done_" .. job.id) or 0) :: number, Professions.target(job, living())
end

local function positionOf(prompt: Instance): Vector3?
	local place = prompt.Parent
	if place and place:IsA("Attachment") then
		return place.WorldPosition
	elseif place and place:IsA("BasePart") then
		return place.Position
	end
	return nil
end

-- the nearest place for a step, and whether anybody could do it now
local function find(action: string, from: Vector3): (ProximityPrompt?, boolean)
	local best: ProximityPrompt?, nearest, ready = nil, math.huge, false
	for _, prompt in CollectionService:GetTagged("WorkPrompt") do
		if prompt:IsA("ProximityPrompt") and prompt.ActionText == action and prompt:GetAttribute("Ready") then
			ready = true
			local position = positionOf(prompt)
			local away = position and (position - from).Magnitude or math.huge
			if prompt:GetAttribute("Usable") and away < nearest then
				best, nearest = prompt, away
			end
		end
	end
	return best, ready
end

-- no time to go into the maze: the gate is shut, or about to be
local function shut(): boolean
	local phase = workspace:GetAttribute("MazePhase")
	return phase == "Warning" or phase == "Closed"
end

local function consider(profession: string, job: Professions.Task, from: Vector3): Goal?
	local done, target = progress(job)
	local carrying = player:GetAttribute("Carrying")
	local sketches = (player:GetAttribute("Sketches") or 0) :: number
	local clues = (player:GetAttribute("Clues") or 0) :: number
	if job.id == "Explore" and clues > 0 and not carrying then
		if math.max(math.abs(from.X), math.abs(from.Z)) < GLADE_EDGE then
			return nil -- to the map with it, whatever else there is to do
		elseif not shut() then
			return { profession = profession, job = job, step = 1, text = "What you found belongs on the map. Bring it back before sunset", target = GATE }
		end
	end
	if job.id == "Explore" then
		if done >= target or carrying then
			return nil
		end
		local inside = math.max(math.abs(from.X), math.abs(from.Z)) < GLADE_EDGE
		local phase = workspace:GetAttribute("MazePhase")
		if phase == "Warning" and not inside then
			return { profession = profession, job = job, step = 1, text = "The gate is about to close. Get back to the Glade", target = GATE }
		end
		if inside and sketches > 0 or sketches >= SKETCHES then
			return nil -- back to the map first
		end
		if shut() then
			if inside then
				return nil -- there is other work to do until the morning
			end
			return { profession = profession, job = job, step = 1, text = "You are shut out. Stay alive until morning", target = nil }
		end
		return {
			profession = profession, job = job, step = 1,
			text = if inside then "Go through the south gate into the maze" else "Every new part you cross is sketched. Look for anything strange",
			target = if inside then GATE else nil,
		}
	end
	if done >= target and not carrying and not (job.id == "Draw" and clues > 0) then -- what is in the hands still has a place to go
		return nil
	end
	for i = #job.steps, 1, -1 do
		local step = job.steps[i]
		local prompt, ready = find(step.action, from)
		if prompt then
			-- no use starting what cannot be finished
			local _, last = find(job.steps[#job.steps].action, from)
			if last or i == #job.steps then
				return { profession = profession, job = job, step = i, text = step.text, target = prompt }
			end
		end
		if not ready and i == #job.steps and #job.steps > 1 and not carrying then
			break
		end
	end
	return nil
end

-- a meal is waiting, and there is a reason not to leave it for later
local function mealtime(from: Vector3): Goal?
	local late = workspace:GetAttribute("MazePhase") ~= "Open"
	if not late and Hunger.level(player) == 0 then
		return nil
	end
	local prompt = find("Eat", from)
	return if prompt then { profession = player:GetAttribute("Profession") :: string, job = Professions.EAT, step = 1, text = "", target = prompt } else nil
end

-- what the night asks for, before any other work
local function nightfall(from: Vector3): Goal?
	local own = player:GetAttribute("Profession") :: string
	local level = Cold.level(player)
	local unlit = find("Light the fire", from)
	if unlit and (level > 0 or duty("Maintainer")) then
		return { profession = own, job = Professions.LIGHT, step = 1, text = "", target = unlit }
	end
	if level >= 2 and work:GetAttribute("FireLit") and not player:GetAttribute("Carrying") and math.max(math.abs(from.X), math.abs(from.Z)) < GLADE_EDGE then
		return { profession = own, job = Professions.WARM, step = 1, text = "Sit by the fire until you stop shaking", target = FIRE }
	end
	return nil
end

local current: Goal? = nil

local function choose(): Goal?
	local own = player:GetAttribute("Profession") :: string?
	local character = player.Character
	if not own or not character then
		return nil
	end
	local from = character:GetPivot().Position
	local urgent = nightfall(from) or mealtime(from)
	if urgent then
		return urgent
	end
	-- the task already begun comes first, unless it was only a favour and there is own work again
	if current and owner["Done_" .. current.job.id] and not current.blocked and duty(current.profession) and (current.profession == own or player:GetAttribute("Carrying")) then
		local same = consider(current.profession, current.job, from)
		if same then
			return same
		end
	end
	local professions = { own }
	if current and not current.blocked and duty(current.profession) then
		table.insert(professions, current.profession)
	end
	for _, speed in { 1, 0.5 } do
		for _, profession in ORDER do
			if profession ~= own and duty(profession) == speed then
				table.insert(professions, profession)
			end
		end
	end
	for _, profession in professions do
		for _, job in Professions.TASKS[profession] or {} do
			local goal = consider(profession, job, from)
			if goal then
				return goal
			end
		end
	end
	for _, job in Professions.TASKS[own] or {} do
		local done, target = progress(job)
		local why = if job.id == "Explore" and shut() then "The south gate opens in the morning"
			elseif job.frost and ((workspace:GetAttribute("Frost") or 0) :: number) >= 2 then job.frost
			else job.blocked
		if done < target and why ~= "" then
			return { profession = own, job = job, step = 0, text = why, target = nil, blocked = true }
		end
	end
	return nil
end

---------------------------------------------------------------- the board

local gui = Instance.new("ScreenGui")
gui.Name = "Guide"
gui.ResetOnSpawn = false

local board = Paper.sheet(gui, 0.22)
board.Name = "Board"
board.Position = UDim2.fromOffset(12, 8)
board.Size = UDim2.fromOffset(264, 0)
board.AutomaticSize = Enum.AutomaticSize.Y
Paper.pad(board, 12, 10)
Paper.list(board, 6)
local scale = Instance.new("UIScale")
scale.Parent = board

local function ordered<T>(item: T & GuiObject, order: number): T
	item.LayoutOrder = order
	return item
end

local role = ordered(Paper.text(board, 12, Paper.FADED), 0)
local title = ordered(Paper.text(board, 19, Paper.INK, Enum.FontWeight.Bold), 1)
local steps = Instance.new("Frame")
steps.BackgroundTransparency = 1
steps.Size = UDim2.fromScale(1, 0)
steps.AutomaticSize = Enum.AutomaticSize.Y
steps.LayoutOrder = 2
steps.Parent = board
Paper.list(steps, 4)
local count = ordered(Paper.text(board, 12, Paper.FADED), 3)
local bar, fill = Paper.bar(board, 5)
bar.LayoutOrder = 4
local others = Instance.new("Frame")
others.BackgroundTransparency = 1
others.Size = UDim2.fromScale(1, 0)
others.AutomaticSize = Enum.AutomaticSize.Y
others.LayoutOrder = 5
others.Parent = board
Paper.list(others, 3)
local food = ordered(Paper.text(board, 13, Paper.FADED), 6)
local cold = ordered(Paper.text(board, 13, Paper.MARK), 7)

local function empty(frame: Instance)
	for _, child in frame:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local STATES = {
	Hungry = "Hungry: you tire fast, and your wounds no longer heal. ",
	Weak = "Weak: another dawn without food will kill you. ",
} :: { [string]: string }
local function writeFood()
	local condition = player:GetAttribute("Condition")
	food.Visible = condition ~= nil and condition ~= "Dead"
	local state = STATES[(player:GetAttribute("Hunger") or "") :: string] or ""
	local ate = player:GetAttribute("Ate")
	food.Text = state
		.. if ate then "You ate today" elseif player:GetAttribute("Ration") then "You have a ration to eat" else "You have not eaten today"
	food.TextColor3 = if ate and state == "" then Paper.DONE
		elseif state ~= "" or workspace:GetAttribute("MazePhase") ~= "Open" then Paper.MARK
		else Paper.FADED
end

local CHILLED = {
	"Cold: you tire faster. A roof helps, the fire helps more.",
	"Very cold: you are slow, and wounds no longer heal.",
	"Freezing: the cold is killing you.",
}
local function writeCold()
	local text = CHILLED[Cold.level(player)]
	cold.Visible = text ~= nil
	cold.Text = if player:GetAttribute("Shelter") == "Fire" then "The fire is warming you" else text or ""
	cold.TextColor3 = if player:GetAttribute("Shelter") == "Fire" then Paper.DONE else Paper.MARK
end

local arriving = false -- coming up with the Box, until this player has read who they are
local shownStep = ""
local function write()
	local own = player:GetAttribute("Profession") :: string?
	board.Visible = own ~= nil and not arriving
	if not own then
		return
	end
	writeFood()
	writeCold()
	local goal = current
	empty(steps)
	empty(others)
	count.Visible = goal ~= nil and goal.job ~= Professions.WARM
	bar.Visible = count.Visible
	if goal then
		role.Text = if goal.profession == own then own else `{own}, helping as {goal.profession}`
		title.Text = goal.job.text
		local done, target = progress(goal.job)
		if goal.blocked or #goal.job.steps == 0 then
			Paper.text(steps, 14, if goal.blocked then Paper.MARK else Paper.INK).Text = goal.text
		else
			for i, step in goal.job.steps do
				local passed = i < goal.step
				local label = Paper.text(steps, if i == goal.step then 14 else 13, if i == goal.step then Paper.INK else Paper.FADED, if i == goal.step then Enum.FontWeight.Bold else nil)
				label.LayoutOrder = i
				label.RichText = true
				label.Text = if passed then `<s>{i}. {step.text}</s>` else `{i}. {step.text}`
				label.TextTransparency = if passed then 0.4 else 0
			end
		end
		local have = {}
		for _, thing in goal.job.stock or {} do
			table.insert(have, `{thing:lower()}: {work:GetAttribute("Stock_" .. thing) or 0}`)
		end
		count.Text = `{math.min(done, target)} of {target}` .. if #have > 0 then `    {table.concat(have, ", ")}` else ""
		TweenService:Create(fill, TweenInfo.new(0.5, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(math.clamp(done / target, 0, 1), 1) }):Play()
	else
		role.Text = own
		title.Text = "Your work is done for now"
		Paper.text(steps, 14, Paper.INK).Text = "See who needs a hand."
	end
	local order = 0
	for _, job in Professions.TASKS[own] or {} do
		if not goal or job ~= goal.job then
			local done, target = progress(job)
			order += 1
			local line = Paper.text(others, 13, if done >= target then Paper.DONE else Paper.FADED)
			line.LayoutOrder = order
			line.Text = `{job.text}  {if done >= target then "done" else `{done} of {target}`}`
		end
	end
	-- a new step slides in, so that it is noticed
	local key = if goal then `{goal.job.id}{goal.step}{goal.text}` else ""
	if key ~= shownStep then
		shownStep = key
		steps.Position = UDim2.new()
		for _, label in steps:GetChildren() do
			if label:IsA("TextLabel") and label.TextTransparency == 0 then
				label.TextTransparency = 1
				TweenService:Create(label, TweenInfo.new(0.5), { TextTransparency = 0 }):Play()
			end
		end
	end
end

---------------------------------------------------------------- the marker

local marker = Instance.new("Frame")
marker.Name = "Marker"
marker.BackgroundTransparency = 1
marker.AnchorPoint = Vector2.new(0.5, 0.5)
marker.Size = UDim2.fromOffset(120, 56)
marker.Visible = false
marker.Parent = gui
local pin = Instance.new("Frame")
pin.AnchorPoint = Vector2.new(0.5, 0.5)
pin.Position = UDim2.new(0.5, 0, 0, 14)
pin.Size = UDim2.fromOffset(13, 13)
pin.Rotation = 45
pin.BackgroundColor3 = Paper.MARK
pin.BorderSizePixel = 0
pin.Parent = marker
local edge = Instance.new("UIStroke")
edge.Color = Paper.PAPER
edge.Thickness = 2.5
edge.Parent = pin
local away = Paper.text(marker, 13, Paper.INK, Enum.FontWeight.Bold)
away.Position = UDim2.fromOffset(0, 28)
away.TextXAlignment = Enum.TextXAlignment.Center
local outline = Instance.new("UIStroke")
outline.Color = Paper.PAPER
outline.Thickness = 1.5
outline.Transparency = 0.3
outline.Parent = away

local function place()
	local camera = workspace.CurrentCamera
	local character = player.Character
	local target = current and current.target
	local position = if typeof(target) == "Vector3" then target elseif target then positionOf(target) else nil
	if not camera or not character or not position or arriving then
		marker.Visible = false
		return
	end
	local distance = ((character:GetPivot().Position - position) * Vector3.new(1, 0, 1)).Magnitude
	marker.Visible = distance > NEAR
	if not marker.Visible then
		return
	end
	local view = camera.ViewportSize
	local point = camera:WorldToViewportPoint(position + Vector3.new(0, 3, 0))
	local middle = view / 2
	local offset = Vector2.new(point.X, point.Y) - middle
	if point.Z < 0 then
		offset = -offset
		offset = Vector2.new(offset.X, math.max(offset.Y, view.Y)) -- behind: along the bottom
	end
	local room = Vector2.new(middle.X - 60, middle.Y - 90)
	local over = math.max(math.abs(offset.X) / room.X, math.abs(offset.Y) / room.Y)
	if over > 1 then
		offset /= over
	end
	-- out from under the board
	local at = middle + offset
	local corner = board.AbsolutePosition + board.AbsoluteSize
	if at.X < corner.X + 40 and at.Y < corner.Y + 40 then
		at = Vector2.new(corner.X + 40, at.Y)
	end
	local inset = gui.AbsolutePosition
	marker.Position = UDim2.fromOffset(at.X - inset.X, at.Y - inset.Y)
	local beat = 13 + 2 * math.max(0, math.sin(os.clock() * 4))
	pin.Size = UDim2.fromOffset(beat, beat)
	away.Text = `{math.round(distance)}`
end

---------------------------------------------------------------- when something is achieved

local banner = Instance.new("Frame")
banner.Name = "Banner"
banner.AnchorPoint = Vector2.new(0.5, 0)
banner.Position = UDim2.fromScale(0.5, 0.12)
banner.Size = UDim2.fromOffset(460, 96)
banner.BackgroundTransparency = 1
banner.Visible = false
banner.Parent = gui
Paper.list(banner, 6).HorizontalAlignment = Enum.HorizontalAlignment.Center
local headline = ordered(Paper.text(banner, 30, Paper.INK, Enum.FontWeight.Bold), 1)
local line = Instance.new("Frame")
line.BackgroundColor3 = Paper.MARK
line.BorderSizePixel = 0
line.Size = UDim2.fromOffset(0, 2)
line.LayoutOrder = 2
line.Parent = banner
local under = ordered(Paper.text(banner, 16, Paper.INK), 3)
for _, label in { headline, under } do
	label.TextXAlignment = Enum.TextXAlignment.Center
	local stroke = Instance.new("UIStroke")
	stroke.Color = Paper.PAPER
	stroke.Thickness = 1.5
	stroke.Transparency = 0.35
	stroke.Parent = label
end

local function fade(sheet: Frame, to: number, time: number)
	for _, item in sheet:GetDescendants() do
		local goal: { [string]: number }? = if item:IsA("TextLabel") then { TextTransparency = to }
			elseif item:IsA("UIStroke") then { Transparency = 0.35 + 0.65 * to }
			elseif item:IsA("Frame") then { BackgroundTransparency = to }
			else nil
		if goal then
			TweenService:Create(item, TweenInfo.new(time), goal):Play()
		end
	end
end

local function ring(volume: number, pitch: number)
	local bell = Instance.new("Sound")
	bell.SoundId = "rbxassetid://9113421363"
	bell.Volume = volume
	bell.PlaybackSpeed = pitch
	bell.PlayOnRemove = true
	bell.Parent = SoundService
	bell:Destroy()
end

local queue: { { string } } = {}
local telling = false
local function announce(head: string, text: string)
	table.insert(queue, { head, text })
	if telling then
		return
	end
	telling = true
	task.spawn(function()
		while #queue > 0 do
			while arriving or player:GetAttribute("Underground") do -- not on the way up (Client/Box)
				task.wait(0.25)
			end
			local said = table.remove(queue, 1) :: { string }
			headline.Text, under.Text = said[1], said[2]
			line.Size = UDim2.fromOffset(0, 2)
			fade(banner, 1, 0)
			banner.Visible = true
			fade(banner, 0, 0.35)
			TweenService:Create(line, TweenInfo.new(0.7, Enum.EasingStyle.Quint), { Size = UDim2.fromOffset(220, 2) }):Play()
			ring(0.6, 0.8)
			task.wait(4)
			fade(banner, 1, 0.6)
			task.wait(0.7)
			banner.Visible = false
		end
		telling = false
	end)
end

-- "+2 firewood", from the hands that brought it up to the board
local function float(text: string)
	local camera = workspace.CurrentCamera
	local character = player.Character
	if not camera or not character then
		return
	end
	local point = camera:WorldToViewportPoint(character:GetPivot().Position + Vector3.new(0, 3.5, 0))
	local label = Paper.text(gui, 20, Paper.INK, Enum.FontWeight.Bold)
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Size = UDim2.fromOffset(260, 0)
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.Position = UDim2.fromOffset(point.X - gui.AbsolutePosition.X, point.Y - gui.AbsolutePosition.Y)
	label.Text = text
	local stroke = Instance.new("UIStroke")
	stroke.Color = Paper.PAPER
	stroke.Thickness = 2
	stroke.Parent = label
	local size = Instance.new("UIScale")
	size.Scale = 0.5
	size.Parent = label
	TweenService:Create(size, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	task.delay(0.8, function()
		local leaving = TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		TweenService:Create(size, leaving, { Scale = 0.5 }):Play()
		local tween = TweenService:Create(label, leaving, { Position = UDim2.fromOffset(120, 60), TextTransparency = 0.5 })
		tween.Completed:Once(function()
			label:Destroy()
		end)
		tween:Play()
	end)
end

local acted = 0 -- when this player last finished something
local function onPrompt(prompt: Instance)
	(prompt :: ProximityPrompt).Triggered:Connect(function(who)
		if who == player then
			acted = os.clock()
		end
	end)
end
CollectionService:GetInstanceAddedSignal("WorkPrompt"):Connect(onPrompt)
for _, prompt in CollectionService:GetTagged("WorkPrompt") do
	onPrompt(prompt)
end

local known: { [string]: number } = {}
for attribute, value in work:GetAttributes() do
	known[attribute] = value :: number
end

---------------------------------------------------------------- who this player is, told when the Box is up

local card = Instance.new("Frame")
card.Name = "Role"
card.AnchorPoint = Vector2.new(0.5, 0.5)
card.Position = UDim2.fromScale(0.5, 0.23) -- over the head of the player
card.Size = UDim2.fromOffset(820, 0)
card.BackgroundTransparency = 1
card.Visible = false
card.Parent = gui
local cardScale = Instance.new("UIScale")
cardScale.Parent = card
local band = Paper.sheet(card, 0)
band.AnchorPoint = Vector2.new(0, 0.5)
band.Size = UDim2.fromScale(1, 0)
band.AutomaticSize = Enum.AutomaticSize.Y
local worn = Instance.new("UIGradient") -- the daylight is behind it, and it has no edges
worn.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.28, 0.12),
	NumberSequenceKeypoint.new(0.72, 0.12),
	NumberSequenceKeypoint.new(1, 1),
})
worn.Parent = band
Paper.pad(band, 120, 14)
Paper.list(band, 6).HorizontalAlignment = Enum.HorizontalAlignment.Center
local youAre = ordered(Paper.text(band, 22, Paper.INK), 1)
youAre.Text = "You are a"
local roleName = ordered(Paper.text(band, 92, Paper.INK, Enum.FontWeight.Bold), 2)
local roleLine = Instance.new("Frame")
roleLine.BackgroundColor3 = Paper.MARK
roleLine.BorderSizePixel = 0
roleLine.LayoutOrder = 3
roleLine.Parent = band
local purpose = ordered(Paper.text(band, 22, Paper.INK), 4)
for _, label in { youAre, roleName, purpose } do
	label.TextXAlignment = Enum.TextXAlignment.Center
end

local function tellRole()
	local own = player:GetAttribute("Profession") :: string?
	if not own then
		return
	end
	roleName.Text, purpose.Text = own, Professions.PURPOSE[own]
	roleLine.Size = UDim2.fromOffset(0, 3)
	fade(card, 1, 0)
	card.Visible = true
	fade(card, 0, 0.6)
	TweenService:Create(roleLine, TweenInfo.new(1.1, Enum.EasingStyle.Quint), { Size = UDim2.fromOffset(300, 3) }):Play()
	ring(0.7, 0.6)
	task.wait(5)
	fade(card, 1, 0.8)
	task.wait(0.9)
	card.Visible = false
end

---------------------------------------------------------------- keeping up

local waiting = false
local function update()
	if waiting then
		return
	end
	waiting = true
	task.defer(function()
		waiting = false
		current = choose()
		write()
	end)
end

work.AttributeChanged:Connect(function(attribute)
	local value = work:GetAttribute(attribute) or 0
	if typeof(value) ~= "number" then
		update()
		return
	end
	local gained = value - (known[attribute] or 0)
	known[attribute] = value
	local mine = os.clock() - acted < 1.5
	local thing = attribute:match("^Stock_(.+)")
	if thing and gained > 0 and mine then
		float(`+{gained} {thing:lower()}`)
	end
	local whose = owner[attribute]
	if whose and gained > 0 then
		for _, job in Professions.TASKS[whose[1]] do
			if "Done_" .. job.id == attribute then
				local _, target = progress(job)
				if value >= target and value - gained < target then
					announce(whose[2], `The {whose[1]}s did their part. {if whose[1] == player:GetAttribute("Profession") then "Good work." else "The Glade is better for it."}`)
				elseif mine then
					ring(0.18, 1.25)
				end
			end
		end
	end
	update()
end)
player.AttributeChanged:Connect(function(attribute)
	if attribute ~= "Strike" then
		update()
	end
end)
player:GetAttributeChangedSignal("Hunger"):Connect(function()
	local state = player:GetAttribute("Hunger")
	if player:GetAttribute("Ate") then
		return -- better than before
	elseif state == "Hungry" then
		announce("You are hungry", "You tire fast, and your wounds no longer heal. Eat today.")
	elseif state == "Weak" then
		announce("You are weak with hunger", "Another dawn without food will kill you.")
	elseif state == "Starved" then
		announce("You starved", "Three dawns without a meal.")
	end
end)

local felt = 0
player:GetAttributeChangedSignal("Cold"):Connect(function()
	local level = Cold.level(player)
	if player:GetAttribute("Cold") == "Frozen" then
		announce("You froze", "No fire, and no roof.")
	elseif level > felt and level == 2 then
		announce("You are very cold", "You move slowly. Get to the fire.")
	elseif level > felt and level == 3 then
		announce("You are freezing", "Find a fire now, or die out here.")
	end
	felt = level
end)
work:GetAttributeChangedSignal("FireLit"):Connect(function()
	if not work:GetAttribute("FireLit") and Cold.isNight(Daylight.hour()) and workspace:GetAttribute("MazePhase") ~= "Fallen" then
		announce("The fire went out", "The wood did not last the night.")
	end
end)
workspace:GetAttributeChangedSignal("Frost"):Connect(function()
	local frost = workspace:GetAttribute("Frost")
	if frost == 1 then
		announce("Frost", "Half of the Gardens died in the night.")
	elseif frost == 2 then
		announce("The frost took the rest", "No crops and no berries. What is stored is all there is.")
	end
end)
local function warnOfCold()
	if player:GetAttribute("Condition") and player:GetAttribute("Condition") ~= "Dead" and not work:GetAttribute("FireLit") then
		announce("The night is cold", if ((work:GetAttribute("Stock_Fuel") or 0) :: number) > 0 then "The night fire is not lit." else "There is no wood for the night fire.")
	end
end
local function remindToEat()
	local condition = player:GetAttribute("Condition")
	if condition == nil or condition == "Dead" or player:GetAttribute("Ate") then
		return
	end
	announce("You have not eaten today", if player:GetAttribute("Ration") then "You still have your ration."
		elseif ((work:GetAttribute("Stock_Meals") or 0) :: number) > 0 then "There is stew on the Kitchen tables."
		else "The tables are empty. The Cooks need ingredients and firewood.")
end

-- what everybody hears of the maze
local boxCame = true
local function onPhase()
	local phase = workspace:GetAttribute("MazePhase")
	if phase == "Open" then
		local first = workspace:GetAttribute("Day") == 1
		if workspace:GetAttribute("BoxStopped") then
			if boxCame then
				boxCame = false
				announce("The Box did not come", "No supplies this morning, and nobody new.")
			end
		else
			boxCame = true
			if not first then
				announce("The Box is coming up", "It brings supplies for the day.")
			end
		end
		announce("The south gate opens", if first then "Runners, the maze is yours until sunset." else "The maze moved in the night. Old maps may be wrong.")
	elseif phase == "Warning" then
		announce("The maze is closing", "Runners, back to the Glade before the gate shuts.")
		remindToEat()
	elseif phase == "Closed" then
		warnOfCold()
	elseif phase == "Nightfall" then
		announce("Night is falling", "Everybody back to the Glade. This time the gate stays open.")
		remindToEat()
		warnOfCold()
	elseif phase == "Invasion" then
		announce("The other gates are opening", "Stay together until dawn.")
	elseif phase == "Escape" then
		announce("First light", "The way out is open. Cross the maze together.")
	elseif phase == "Escaped" then
		announce("Out of the maze", "Some of you made it.")
	elseif phase == "Fallen" then
		announce("The Glade has fallen", "Nobody is left.")
	end
	update()
end
workspace:GetAttributeChangedSignal("MazePhase"):Connect(onPhase)

-- every ride ends with who the player is. Skipping it moves its start back, so this waits again for the new one
local ending: thread? = nil
local function onRide()
	if ending then
		task.cancel(ending)
		ending = nil
		card.Visible = false
	end
	local start = player:GetAttribute("BoxRide") :: number?
	arriving = start ~= nil
	update()
	if not start then
		return
	end
	ending = task.spawn(function()
		task.wait(start + Ride.LENGTH - workspace:GetServerTimeNow())
		while player:GetAttribute("Underground") do -- until the camera is behind them
			task.wait()
		end
		tellRole()
		arriving = false
		ending = nil
		update()
	end)
end
player:GetAttributeChangedSignal("BoxRide"):Connect(onRide)
player:GetAttributeChangedSignal("Profession"):Connect(function()
	current = nil -- the old one's task is not theirs any more
end)
onRide()

local function fit()
	local camera = workspace.CurrentCamera
	scale.Scale = if camera then math.clamp(camera.ViewportSize.Y / 720, 0.72, 1.15) else 1
	cardScale.Scale = if camera then math.clamp(math.min(camera.ViewportSize.Y / 720, camera.ViewportSize.X / 860), 0.6, 1.4) else 1
end
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
fit()
gui.Parent = player:WaitForChild("PlayerGui")
RunService.PreRender:Connect(place)
local function hide()
	gui.Enabled = not player:GetAttribute("Underground")
end
player:GetAttributeChangedSignal("Underground"):Connect(hide)
hide()

while true do
	update() -- the nearest place changes as the player walks
	task.wait(0.5)
end
