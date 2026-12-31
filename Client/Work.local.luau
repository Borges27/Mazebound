--!strict
-- This player's side of the work: shows only the prompts they can use now, and the board with their tasks.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Professions = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Professions"))

local TAG = "WorkPrompt"
local ALONG = "WorkAlong"
local PAPER = Color3.fromRGB(44, 38, 31)
local INK = Color3.fromRGB(226, 214, 190)
local FADED = Color3.fromRGB(168, 154, 130)
local DONE = Color3.fromRGB(142, 158, 104)

local player = Players.LocalPlayer
local work = ReplicatedStorage:WaitForChild("Work")
local putDown = work:WaitForChild("PutDown") :: RemoteEvent

---------------------------------------------------------------- prompts

local function duty(profession: string): number?
	return player:GetAttribute("Duty_" .. profession) :: number?
end

local function show(prompt: ProximityPrompt)
	local profession = prompt:GetAttribute("Profession") :: string?
	local speed = if profession then duty(profession) else 1
	local own = player.Character ~= nil and prompt:IsDescendantOf(player.Character)
	local sketches = not prompt:GetAttribute("NeedsSketches") or ((player:GetAttribute("Sketches") or 0) :: number) > 0
	prompt.Enabled = speed ~= nil
		and not own
		and sketches
		and prompt:GetAttribute("Ready") == true
		and prompt:GetAttribute("Carrying") == (player:GetAttribute("Carrying") or "")
	if speed then
		prompt.HoldDuration = (prompt:GetAttribute("Hold") :: number) / speed
	end
end

local function onPrompt(prompt: Instance)
	if prompt:IsA("ProximityPrompt") then
		show(prompt)
		prompt:GetAttributeChangedSignal("Ready"):Connect(function()
			show(prompt)
		end)
	end
end

---------------------------------------------------------------- board

local gui = Instance.new("ScreenGui")
gui.Name = "TaskBoard"
gui.ResetOnSpawn = false

local function label(size: number, color: Color3, weight: Enum.FontWeight, order: number, parent: Instance): TextLabel
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.FontFace = Font.new("rbxasset://fonts/families/Merriweather.json", weight)
	text.TextSize = size
	text.TextColor3 = color
	text.TextXAlignment = Enum.TextXAlignment.Left
	text.TextWrapped = true
	text.AutomaticSize = Enum.AutomaticSize.Y
	text.Size = UDim2.fromScale(1, 0)
	text.LayoutOrder = order
	text.Parent = parent
	return text
end

local board = Instance.new("Frame")
board.Name = "Board"
board.Position = UDim2.fromOffset(12, 8)
board.Size = UDim2.fromOffset(250, 0)
board.AutomaticSize = Enum.AutomaticSize.Y
board.BackgroundColor3 = PAPER
board.BackgroundTransparency = 0.25
board.BorderSizePixel = 0
board.Parent = gui
local padding = Instance.new("UIPadding")
padding.PaddingTop = UDim.new(0, 8)
padding.PaddingBottom = UDim.new(0, 10)
padding.PaddingLeft = UDim.new(0, 12)
padding.PaddingRight = UDim.new(0, 10)
padding.Parent = board
local list = Instance.new("UIListLayout")
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Padding = UDim.new(0, 5)
list.Parent = board

-- on a phone the board would hide too much of the world
local scale = Instance.new("UIScale")
scale.Parent = board
local function fit()
	local camera = workspace.CurrentCamera
	scale.Scale = if camera then math.clamp(camera.ViewportSize.Y / 720, 0.8, 1.15) else 1
end

local function clear()
	for _, child in board:GetChildren() do
		if child:IsA("TextLabel") then
			child:Destroy()
		end
	end
end

local function write()
	clear()
	local own = player:GetAttribute("Profession") :: string?
	if not own then
		return
	end
	local living = 0
	for _, other in Players:GetPlayers() do
		if other:GetAttribute("Condition") ~= "Dead" then
			living += 1
		end
	end
	local order = 1
	local function section(profession: string)
		for _, job in Professions.TASKS[profession] do
			local target = Professions.target(job, living)
			local done = (work:GetAttribute("Done_" .. job.id) or 0) :: number
			local full = done >= target
			order += 1
			label(14, if full then DONE else INK, Enum.FontWeight.Regular, order, board).Text = `{job.text}  {math.min(done, target)}/{target}`
			if job.stock and not full then
				local have = {}
				for _, thing in job.stock do
					table.insert(have, `{thing} {work:GetAttribute("Stock_" .. thing) or 0}`)
				end
				order += 1
				label(12, FADED, Enum.FontWeight.Regular, order, board).Text = table.concat(have, "   ")
			end
		end
	end
	label(19, INK, Enum.FontWeight.Bold, 0, board).Text = own
	section(own)
	local sketches = (player:GetAttribute("Sketches") or 0) :: number
	if sketches > 0 then
		order += 1
		label(12, FADED, Enum.FontWeight.Regular, order, board).Text = `Sketches on you: {sketches}`
	end
	local untrained = {}
	for _, profession in { "Medic", "Builder", "Farmer", "Cook", "Maintainer", "Runner" } do
		local speed = duty(profession)
		if profession == own or not speed then
			continue
		elseif speed == 1 then
			order += 1
			label(13, FADED, Enum.FontWeight.Bold, order, board).Text = `Covering for the {profession}`
			section(profession)
		else
			table.insert(untrained, profession)
		end
	end
	if #untrained > 0 then
		order += 1
		label(12, FADED, Enum.FontWeight.Regular, order, board).Text = `Nobody is {table.concat(untrained, ", ")}: anyone can do it, slowly`
	end
end

---------------------------------------------------------------- putting down

local button = Instance.new("TextButton")
button.Name = "PutDown"
button.AnchorPoint = Vector2.new(0.5, 1)
button.Position = UDim2.new(0.5, 0, 1, -14)
button.Size = UDim2.fromOffset(0, 34)
button.AutomaticSize = Enum.AutomaticSize.X
button.BackgroundColor3 = PAPER
button.BackgroundTransparency = 0.25
button.BorderSizePixel = 0
button.FontFace = Font.new("rbxasset://fonts/families/Merriweather.json")
button.TextSize = 14
button.TextColor3 = INK
button.Visible = false
local sides = Instance.new("UIPadding")
sides.PaddingLeft = UDim.new(0, 14)
sides.PaddingRight = UDim.new(0, 14)
sides.Parent = button
button.Parent = gui

local context = Instance.new("InputContext")
context.Name = "CarryContext"
context.Enabled = false
local action = Instance.new("InputAction")
action.Name = "PutDown"
action.Parent = context
for _, key in { Enum.KeyCode.G, Enum.KeyCode.ButtonB } do
	local binding = Instance.new("InputBinding")
	binding.KeyCode = key
	binding.Parent = action
end
local tap = Instance.new("InputBinding")
tap.UIButton = button
tap.Parent = action
context.Parent = gui
action.Pressed:Connect(function()
	putDown:FireServer()
end)

local function carry()
	local carrying = player:GetAttribute("Carrying") :: string?
	context.Enabled = carrying ~= nil
	button.Visible = carrying ~= nil
	if carrying then
		local input = UserInputService.PreferredInput
		local key = if input == Enum.PreferredInput.Touch then "" elseif input == Enum.PreferredInput.Gamepad then "B  " else "G  "
		button.Text = `{key}Put down: {carrying}`
	end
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
		for _, prompt in CollectionService:GetTagged(TAG) do
			show(prompt :: ProximityPrompt)
		end
		carry()
		write()
	end)
end

CollectionService:GetInstanceAddedSignal(TAG):Connect(onPrompt)
for _, prompt in CollectionService:GetTagged(TAG) do
	onPrompt(prompt)
end
player.AttributeChanged:Connect(update)
player.CharacterAdded:Connect(update)
work.AttributeChanged:Connect(update)
Players.PlayerAdded:Connect(update)
Players.PlayerRemoving:Connect(update)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(carry)
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
fit()
update()
gui.Parent = player:WaitForChild("PlayerGui")

-- on long things (a row, a rail, a trunk) the prompt stays beside the player
while true do
	task.wait(0.15)
	local character = player.Character
	if character then
		local position = character:GetPivot().Position
		for _, spot in CollectionService:GetTagged(ALONG) do
			local part = spot.Parent
			if part and part:IsA("BasePart") and spot:IsA("Attachment") then
				local size = part.Size
				local axis = if size.X > size.Z then Vector3.xAxis else Vector3.zAxis
				local half = math.max(size.X, size.Z) / 2 - 1
				local own = spot.Position
				local where = math.clamp(part.CFrame:PointToObjectSpace(position):Dot(axis), -half, half)
				spot.Position = own - axis * own:Dot(axis) + axis * where
			end
		end
	end
end
