--!strict
-- The work of the Glade: what can be done, where, by whom, and what it gives.
-- Every place of work is a ProximityPrompt. The server decides; the client only hides the prompts its player cannot use
-- (Client/Prompts), from the prompt's attributes: Profession, Carrying (what must be in the hands, "" for nothing) and Ready.
-- ReplicatedStorage.Work holds what the community has and has done, as attributes: Stock_<thing> and Done_<task>,
-- and FireLit, whether the night fire burns. Its wood is Stock_Fuel.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cold = require(ReplicatedStorage.Shared.Cold)
local Daylight = require(ReplicatedStorage.Shared.Daylight)
local Hunger = require(ReplicatedStorage.Shared.Hunger)
local Carrying = require(script.Parent.Carrying)
local Clues = require(script.Parent.Clues)
local Maze = require(script.Parent.Maze)
local Meals = require(script.Parent.Meals)
local PlayerCondition = require(script.Parent.PlayerCondition)
local Roster = require(script.Parent.Roster)

local REACH = 9
local REGROW = 60 -- bushes
local GROW = 50 -- a watered row, from bare to ripe
local GROW_STEPS = 5
local WARMED = 5 -- players that one firewood keeps warm for a night
local FROSTED, WITHERED = Color3.fromRGB(104, 92, 72), Color3.fromRGB(150, 128, 104)
local BOARDS = 5 -- to close a gate
local BREAK_EVERY = 75
local MAX_BROKEN = 3
local HERB_BUSHES, HERB_SPACING = 14, 28
local ACROSS = 3 -- cells of the maze on each side of a square of the map
local SECTION = Maze.CELL * ACROSS -- studs
local SECTIONS = (Maze.CELLS / ACROSS - 1) / 2 -- on each side of the middle one
local GLADE = 1 -- squares that are the Glade, not the maze

local glade = workspace:WaitForChild("Map"):WaitForChild("Glade")

local work = Instance.new("Folder")
work.Name = "Work"
local AT_FIRST = { Ingredients = 2, Firewood = 2, Fuel = 0, Meals = 0, Wood = 2, Herbs = 0, Medicine = 1, Metal = 0, Fabric = 0 }
for thing, amount in AT_FIRST do
	work:SetAttribute("Stock_" .. thing, amount)
end
local putDown = Instance.new("RemoteEvent")
putDown.Name = "PutDown"
putDown.Parent = work
work.Parent = ReplicatedStorage

type Job = {
	profession: string?, -- nil: anybody
	action: string,
	work: string?, -- how it looks: Shared/Works
	object: string,
	hold: number,
	carrying: string?, -- must be in the hands, and loses one use
	gives: string?, -- into the hands
	uses: { [string]: number }?, -- from the stock
	makes: { [string]: number }?, -- into the stock
	counts: string?, -- the task it counts for
	ready: ((player: Player?) -> boolean)?, -- without a player: could anybody do it?
	done: ((player: Player) -> ())?,
}

local jobs: { [ProximityPrompt]: Job } = {}
local resets: { () -> () } = {} -- what puts each place back as it was, for a new session

local function stock(thing: string): number
	return work:GetAttribute("Stock_" .. thing) :: number
end

local function add(attribute: string, amount: number)
	work:SetAttribute(attribute, ((work:GetAttribute(attribute) or 0) :: number) + amount)
end

local function possible(job: Job, player: Player?): boolean
	for thing, amount in job.uses or {} do
		if stock(thing) < amount then
			return false
		end
	end
	return not job.ready or job.ready(player)
end

local function refresh()
	for prompt, job in jobs do
		prompt:SetAttribute("Ready", possible(job))
	end
end

local function finish(player: Player, job: Job)
	for thing, amount in job.uses or {} do
		add("Stock_" .. thing, -amount)
	end
	for thing, amount in job.makes or {} do
		add("Stock_" .. thing, amount)
	end
	if job.carrying then
		Carrying.use(player)
	end
	if job.gives then
		Carrying.give(player, job.gives)
	end
	if job.counts then
		add("Done_" .. job.counts, 1)
	end
	if job.done then
		job.done(player)
	end
	refresh()
end

-- to the nearest point of the thing worked on, or to the exact spot when that is closer
local function distance(from: Vector3, place: Instance): number
	local part = (if place:IsA("Attachment") then place.Parent else place) :: BasePart
	local reach = part.Size / 2
	local nearest = part.CFrame:PointToObjectSpace(from):Max(-reach):Min(reach)
	local apart = (part.CFrame:PointToWorldSpace(nearest) - from).Magnitude
	return if place:IsA("Attachment") then math.min(apart, (place.WorldPosition - from).Magnitude) else apart
end

local function offer(parent: Instance, job: Job): ProximityPrompt
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = job.action
	prompt.ObjectText = job.object
	prompt.HoldDuration = job.hold
	-- The engine measures to where the server has the spot, but on long things each client moves it beside its player.
	-- So here it reaches to the ends, the client goes back to REACH, and distance() below is the real check.
	local part = (if parent:IsA("Attachment") then parent.Parent else parent) :: BasePart
	prompt.MaxActivationDistance = REACH + part.Size.Magnitude / 2
	prompt:SetAttribute("Reach", REACH)
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("Profession", job.profession)
	prompt:SetAttribute("Carrying", job.carrying or "")
	prompt:SetAttribute("Hold", job.hold)
	prompt:SetAttribute("Work", job.work)
	prompt.Style = Enum.ProximityPromptStyle.Custom -- drawn by Client/Prompts
	prompt:SetAttribute("Ready", possible(job))
	prompt:AddTag("WorkPrompt")

	local began: { [Player]: number } = {}
	prompt.PromptButtonHoldBegan:Connect(function(player)
		began[player] = os.clock()
		if player.Character then
			player.Character:SetAttribute("Leaning", job.work) -- tells the others which gesture this is
		end
	end)
	prompt.PromptButtonHoldEnded:Connect(function(player)
		task.defer(function()
			began[player] = nil
		end)
	end)
	prompt.Triggered:Connect(function(player)
		local speed = if job.profession then Roster.duty(player, job.profession) else 1
		if speed and job.profession then
			speed *= Hunger.work(player)
		end
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local place = prompt.Parent
		if not speed or not character or not humanoid or humanoid.Health <= 0 or not place then
			return
		end
		local start = began[player]
		if
			distance(character:GetPivot().Position, place) < REACH + 6
			and (job.hold == 0 or (start ~= nil and os.clock() - start > job.hold / speed * 0.85))
			and Carrying.get(player) == job.carrying
			and possible(job, player)
		then
			finish(player, job)
		end
	end)
	jobs[prompt] = job
	prompt.Destroying:Once(function()
		jobs[prompt] = nil
	end)
	prompt.Parent = parent
	return prompt
end

local function spot(part: BasePart, position: Vector3): Attachment
	local attachment = Instance.new("Attachment")
	attachment.Name = "WorkSpot"
	attachment.Parent = part
	attachment.WorldPosition = position
	return attachment
end

local function parts(building: string, name: string): { BasePart }
	local found = {}
	for _, part in glade:WaitForChild(building):GetChildren() do
		if part.Name == name and part:IsA("BasePart") then
			table.insert(found, part)
		end
	end
	if #found == 0 then
		warn(`No {building}.{name} in the map: its work is missing`)
	end
	return found
end

-- above the middle of something, where a hand would go
local function onTop(part: BasePart): Attachment
	return spot(part, part.Position + Vector3.new(0, part.ExtentsSize.Y / 2, 0))
end

-- for long things: the client keeps the spot beside its player
local function along(part: BasePart): Attachment
	local attachment = onTop(part)
	attachment:AddTag("WorkAlong")
	return attachment
end

-- on a shelf, at the height of the chest
local function atHand(shelf: BasePart): Attachment
	local attachment = along(shelf)
	attachment.WorldPosition = shelf.Position - Vector3.new(0, shelf.ExtentsSize.Y / 2 - 3.6, 0)
	return attachment
end

---------------------------------------------------------------- Farmer

local function garden()
	local crops = parts("Gardens", "Crop")
	local kills: { () -> () } = {}
	for _, row in parts("Gardens", "Row") do
		local crop: BasePart? = nil
		for _, candidate in crops do
			if ((candidate.Position - row.Position) * Vector3.new(1, 0, 1)).Magnitude < 1.5 then
				crop = candidate
			end
		end
		if not crop then
			continue
		end
		local plants = crop
		local size, base = plants.Size, plants.CFrame * CFrame.new(0, -plants.Size.Y / 2, 0)
		local bare, green = row.Color, plants.Color
		local state = "Ripe"
		local function grow(share: number)
			plants.Transparency = if share > 0 then 0 else 1
			plants.Size = Vector3.new(size.X, math.max(0.1, size.Y * share), size.Z)
			plants.CFrame = base * CFrame.new(0, plants.Size.Y / 2, 0)
		end
		local sown = 0 -- a row that was reset does not go on growing
		table.insert(resets, function()
			sown += 1
			state = "Ripe"
			row.Color = bare
			plants.Color = green
			grow(1)
		end)
		table.insert(kills, function()
			sown += 1
			if state ~= "Bare" then
				grow(0.45)
			end
			state = "Dead"
			row.Color = bare
			plants.Color = FROSTED:Lerp(Color3.new(), math.random() * 0.25)
		end)
		local place = along(row)
		offer(place, {
			profession = "Farmer", action = "Harvest", work = "Harvest", object = "Ripe row", hold = 3, gives = "Vegetables",
			ready = function()
				return state == "Ripe"
			end,
			done = function()
				state = "Bare"
				grow(0)
			end,
		})
		offer(place, {
			profession = "Farmer", action = "Water", work = "Pour", object = "Bare row", hold = 2, carrying = "Water", counts = "Water",
			ready = function()
				return state == "Bare"
			end,
			done = function()
				state = "Growing"
				row.Color = bare:Lerp(Color3.new(), 0.35)
				sown += 1
				local this = sown
				task.spawn(function()
					for step = 1, GROW_STEPS do
						task.wait(GROW / GROW_STEPS)
						if sown ~= this then
							return
						end
						grow(step / GROW_STEPS)
					end
					row.Color = bare
					state = "Ripe"
					refresh()
				end)
			end,
		})
	end
	-- one half the first night, the rest the second
	Random.new():Shuffle(kills)
	local killed = 0
	table.insert(resets, function()
		killed = 0
	end)
	workspace:GetAttributeChangedSignal("Frost"):Connect(function()
		local frost = (workspace:GetAttribute("Frost") or 0) :: number
		while killed < #kills * math.min(1, frost / 2) do
			killed += 1
			kills[killed]()
		end
		refresh()
	end)
	for _, trough in parts("WaterTank", "Trough") do
		offer(along(trough), { profession = "Farmer", action = "Fill a bucket", work = "Fill", object = "Water tank", hold = 2, gives = "Water" })
	end
end

---------------------------------------------------------------- Cook

local function frozen(): boolean
	return ((workspace:GetAttribute("Frost") or 0) :: number) >= 2
end

-- something to pick on a bush, which then needs time to grow back
local function pickable(bush: BasePart, job: Job, tender: boolean?)
	local bareUntil = 0
	job.ready = function()
		return os.clock() >= bareUntil and not (tender and frozen())
	end
	job.done = function()
		bareUntil = os.clock() + REGROW
		task.delay(REGROW + 0.1, refresh)
	end
	offer(bush, job)
end

local function mayEat(what: string): (Player?) -> boolean
	return function(player)
		return not player or Hunger.may(player, what)
	end
end

local function kitchen()
	for _, sacks in parts("Kitchen", "Sacks") do
		local place = along(sacks)
		offer(place, {
			profession = "Farmer", action = "Store the vegetables", work = "Place", object = "Kitchen", hold = 1, carrying = "Vegetables",
			makes = { Ingredients = 1 }, counts = "Harvest",
		})
		offer(place, {
			profession = "Cook", action = "Store the berries", work = "Place", object = "Kitchen", hold = 1, carrying = "Berries",
			makes = { Ingredients = 1 }, counts = "Forage",
		})
	end
	for _, bush in parts("Bushes", "Bush_Leaves") do
		pickable(bush, { profession = "Cook", action = "Pick berries", work = "Pick", object = "Bush", hold = 3, gives = "Berries" }, true)
	end
	workspace:GetAttributeChangedSignal("Frost"):Connect(function()
		for _, bush in parts("Bushes", "Bush_Leaves") do
			local leaves = bush:FindFirstChildOfClass("SurfaceAppearance")
			if leaves then
				leaves.Color = if frozen() then WITHERED else Color3.new(1, 1, 1)
			end
		end
		refresh()
	end)
	local fire, chimney = parts("Kitchen", "Firewood")[1], parts("Kitchen", "Chimney")[1]
	if fire and chimney then
		-- facing the open side of the hearth; Client/Stores hangs the pot there
		local open = chimney.CFrame.LookVector
		local pot = spot(fire, fire.Position + open * 0.2 + Vector3.new(0, 1.9, 0))
		pot.WorldCFrame = CFrame.lookAlong(pot.WorldPosition, open)
		pot:AddTag("Hearth")
		pot:SetAttribute("Side", open)
		offer(pot, {
			profession = "Cook", action = "Cook stew", work = "Stir", object = "Hearth", hold = 5, gives = "Stew",
			uses = { Ingredients = 2, Firewood = 1 },
		})
	end
	for _, table_ in parts("Kitchen", "Table") do
		local place = along(table_)
		offer(place, {
			profession = "Cook", action = "Serve the stew", work = "Place", object = "Table", hold = 1.5, carrying = "Stew",
			makes = { Meals = 4 }, counts = "Cook",
		})
		offer(place, {
			action = "Eat", work = "Eat", object = "Stew", hold = 2.5, uses = { Meals = 1 },
			counts = "Eat", ready = mayEat("Eat"), done = Meals.eat,
		}):SetAttribute("Meal", "Eat")
		local ration = offer(place, {
			profession = "Runner", action = "Take a ration", work = "Place", object = "For the maze", hold = 1, uses = { Meals = 1 },
			ready = mayEat("Take"), done = Meals.takeRation,
		})
		ration:SetAttribute("Meal", "Take")
		-- its own key, beside the one that eats here
		ration.KeyboardKeyCode = Enum.KeyCode.F
		ration.GamepadKeyCode = Enum.KeyCode.ButtonY
		ration.UIOffset = Vector2.new(0, -62)
	end
end

---------------------------------------------------------------- the night fire

-- in the ring of stones of the council. Its wood is stacked by day, somebody lights it at nightfall, and it burns as much as
-- the living need: with less than that, it goes out before morning
local function nightFire()
	local pit = parts("Council", "FirePit")[1]
	if not pit then
		return
	end
	local place = spot(pit, pit.Position + Vector3.new(0, 1, 0)) -- the disc lies on its side: its top is not its Y
	local function lit(): boolean
		return work:GetAttribute("FireLit") == true
	end
	offer(place, {
		profession = "Maintainer", action = "Build up the fire", work = "Place", object = "Night fire", hold = 1, carrying = "Firewood",
		makes = { Fuel = 2 }, counts = "Fire",
	})
	offer(place, {
		action = "Light the fire", work = "Light", object = "Night fire", hold = 2.5, counts = "Light",
		ready = function()
			return not lit() and stock("Fuel") > 0 and Daylight.isDark(Daylight.hour())
		end,
		done = function()
			work:SetAttribute("FireLit", true)
		end,
	})
	local burnt = 0 -- of the piece that is burning
	table.insert(resets, function()
		burnt = 0
		work:SetAttribute("FireLit", false)
	end)
	task.spawn(function()
		local before, wasDark = Daylight.hour(), false
		while true do
			task.wait(0.5)
			local hour = Daylight.hour()
			local dark = Daylight.isDark(hour)
			if lit() then
				if Cold.isNight(hour) and Cold.isNight(before) then
					local need = math.ceil(PlayerCondition.count() / WARMED) * (if workspace:GetAttribute("BoxStopped") then 2 else 1)
					burnt += need * Cold.share((hour - before) % 24)
				end
				while burnt >= 1 and stock("Fuel") > 0 do
					burnt -= 1
					add("Stock_Fuel", -1)
				end
				if stock("Fuel") == 0 or not dark then
					if burnt > 0.5 and stock("Fuel") > 0 then
						add("Stock_Fuel", -1) -- what is left of it is no use another night
					end
					burnt = 0
					work:SetAttribute("FireLit", false)
					refresh()
				end
			end
			before = hour
			if dark ~= wasDark then
				wasDark = dark
				refresh()
			end
		end
	end)
end

---------------------------------------------------------------- Maintainer

-- where a tree lies at the edge of the wood, and how it is turned
local FELLED = { CFrame.new(-130, 0, 78) * CFrame.Angles(0, 0.2, 0), CFrame.new(-151, 0, 70) * CFrame.Angles(0, 0.85, 0) }

-- one of the standing trees, copied and laid down; returns the part along its trunk
local function fell(place: CFrame): BasePart?
	local tree: BasePart?, trunk: BasePart? = nil, nil
	for _, wood in glade:WaitForChild("Deadheads"):GetChildren() do
		if wood:IsA("BasePart") and wood.Name == "TreeB_Wood" and (not tree or wood.Size.Y < tree.Size.Y) then
			tree = wood
		end
	end
	if not tree then
		return nil
	end
	local foot, nearest = tree.Position - Vector3.new(0, tree.Size.Y / 2, 0), math.huge
	for _, candidate in parts("Deadheads", "Trunk") do
		local away = (candidate.Position - foot).Magnitude
		if away < nearest then
			trunk, nearest = candidate, away
		end
	end
	local ground = workspace:Raycast(Vector3.new(place.X, 12, place.Z), Vector3.new(0, -30, 0))
	if not trunk or not ground then
		return nil
	end
	local lying, wood = trunk:Clone(), tree:Clone()
	lying.CFrame = place.Rotation * CFrame.Angles(0, math.pi / 2, 0) + Vector3.new(place.X, ground.Position.Y + trunk.Size.Y * 0.42, place.Z)
	wood.CFrame = lying.CFrame * trunk.CFrame:ToObjectSpace(tree.CFrame)
	lying.Name, wood.Name = "FelledTrunk", "FelledTree"
	wood.Parent = workspace
	lying.Parent = workspace
	return lying
end

local function hauling()
	for _, place in FELLED do
		local trunk = fell(place)
		if trunk then
			offer(along(trunk), {
				profession = "Maintainer", action = "Gather firewood", work = "Chop", object = "Fallen tree", hold = 4, gives = "Firewood",
			})
		end
	end
	local pile = parts("Kitchen", "Firewood")[1]
	if pile then
		offer(pile, {
			profession = "Maintainer", action = "Stack the firewood", work = "Place", object = "Kitchen", hold = 1, carrying = "Firewood",
			makes = { Firewood = 2 }, counts = "Firewood",
		})
	end
	local logs = parts("TimberYard", "Log")
	table.sort(logs, function(a, b)
		return a.Position.Y < b.Position.Y
	end)
	if logs[1] then
		-- at the end of the pile, where a log is pulled out
		local log = logs[1]
		offer(spot(log, log.CFrame * Vector3.new(-log.Size.X / 2, 1.5, 0)), {
			profession = "Maintainer", action = "Lift a log", work = "Lift", object = "Timber Yard", hold = 3, gives = "Log",
		})
	end
	for _, shelf in parts("Storage", "Shelf") do
		offer(atHand(shelf), {
			profession = "Maintainer", action = "Store the log", work = "Place", object = "Storage", hold = 1.5, carrying = "Log",
			makes = { Wood = 2 }, counts = "Timber",
		})
	end
end

---------------------------------------------------------------- Builder

local BOARD = Color3.fromRGB(126, 98, 66)

-- the gates are 40 wide; the south one, by the Map Room, is left free for the Runners
local function barricade(gate: Model)
	local rail = gate:WaitForChild("Rail") :: BasePart
	local inward = (Vector3.new(0, rail.Position.Y, 0) - rail.Position).Unit
	local middle = CFrame.lookAlong(rail.Position + inward * 9, inward)
	local boards = Instance.new("Model")
	boards.Name = "Barricade"
	boards.Parent = workspace
	local function plank(size: Vector3, frame: CFrame)
		local part = Instance.new("Part")
		part.Size = size
		part.CFrame = frame
		part.Anchored = true
		part.Material = Enum.Material.WoodPlanks
		part.Color = BOARD:Lerp(Color3.fromRGB(70, 56, 42), math.random() * 0.5)
		part.Parent = boards
	end
	local nailed = 0
	table.insert(resets, function()
		boards:ClearAllChildren()
		nailed = 0
	end)
	local place = spot(rail, rail.Position + inward * 9 + Vector3.new(0, 3, 0))
	place:SetAttribute("Side", inward)
	offer(place, {
		profession = "Builder", action = "Nail the planks", work = "Hammer", object = "Gate", hold = 4, carrying = "Planks", counts = "Barricade",
		ready = function()
			return nailed < BOARDS
		end,
		done = function()
			if nailed == 0 then
				for _, x in { -16, -5.5, 6, 16.5 } do
					plank(Vector3.new(1, 12.5, 1), middle * CFrame.new(x, 6.2, -0.9) * CFrame.Angles(math.rad(-3), 0, math.rad(math.random(-2, 2))))
				end
			end
			-- two lengths to a row, never quite level
			local y = 1.4 + nailed * 2.35
			for _, side in { -1, 1 } do
				plank(
					Vector3.new(20.5 + math.random(), 1.7, 0.4),
					middle * CFrame.new(side * 9.9, y + math.random() * 0.3, side * 0.12) * CFrame.Angles(0, 0, math.rad(math.random(-15, 15) / 10))
				)
			end
			nailed += 1
		end,
	})
end

local function fences()
	local rails = {}
	for _, rail in parts("AnimalPens", "Rail") do
		if rail.Position.Y > 3 then -- only the top rails: one end comes off its post
			table.insert(rails, rail)
		end
	end
	local broken = 0
	local states: { [BasePart]: boolean } = {}
	for _, rail in rails do
		local whole = rail.CFrame
		offer(along(rail), {
			profession = "Builder", action = "Mend the rail", work = "Hammer", object = "Broken fence", hold = 3, carrying = "Planks", counts = "Fence",
			ready = function()
				return states[rail] == true
			end,
			done = function()
				states[rail] = nil
				broken -= 1
				rail.CFrame = whole
			end,
		})
	end
	local function breakOne()
		local rail = rails[math.random(#rails)]
		if broken >= MAX_BROKEN or states[rail] then
			return
		end
		states[rail] = true
		broken += 1
		local along = if rail.Size.Z > rail.Size.X then Vector3.zAxis else Vector3.xAxis
		local length = math.max(rail.Size.X, rail.Size.Z)
		local fallen = rail.CFrame:PointToWorldSpace(along * length / 2) - Vector3.new(0, rail.Position.Y - 0.4, 0)
		local fixed = rail.CFrame:PointToWorldSpace(-along * length / 2)
		local middle = (fallen + fixed) / 2
		rail.CFrame = if along == Vector3.zAxis then CFrame.lookAt(middle, fixed) else CFrame.lookAt(middle, fixed) * CFrame.Angles(0, math.pi / 2, 0)
		refresh()
	end
	if #rails > 0 then
		breakOne()
		task.spawn(function()
			while true do
				task.wait(BREAK_EVERY)
				breakOne()
			end
		end)
	end
end

local function building()
	for _, sawhorse in parts("Workshop", "Sawhorse") do
		offer(onTop(sawhorse), {
			profession = "Builder", action = "Saw planks", work = "Saw", object = "Sawhorse", hold = 4, gives = "Planks", uses = { Wood = 1 },
		})
	end
	local doors = workspace.Map:WaitForChild("Doors")
	for _, name in { "WestDoor", "NorthDoor", "EastDoor" } do
		barricade(doors:WaitForChild(name) :: Model)
	end
	fences()
end

---------------------------------------------------------------- Medic

local function infirmary()
	local chosen: { BasePart } = {}
	for _, bush in parts("Deadheads", "Bush_Leaves") do
		local clear = bush.Position.Y > -1 and #chosen < HERB_BUSHES
		for _, other in chosen do
			clear = clear and (other.Position - bush.Position).Magnitude > HERB_SPACING
		end
		if clear then
			table.insert(chosen, bush)
			pickable(bush, { profession = "Medic", action = "Pick herbs", work = "Pick", object = "Undergrowth", hold = 3, gives = "Herbs" })
		end
	end
	for _, shelf in parts("Infirmary", "Shelf") do
		offer(atHand(shelf), {
			profession = "Medic", action = "Store the herbs", work = "Place", object = "Infirmary", hold = 1, carrying = "Herbs",
			makes = { Herbs = 1 }, counts = "Herbs",
		})
	end
	for _, bench in parts("Infirmary", "Bench") do
		-- at the front edge, where the arms reach; Client/Stores puts the mortar there
		local place = spot(bench, bench.CFrame * Vector3.new(0, bench.Size.Y / 2, 0.75))
		place:SetAttribute("Side", -bench.CFrame.LookVector) -- the wall is behind it
		offer(place, {
			profession = "Medic", action = "Prepare medicine", work = "Grind", object = "Bench", hold = 5, uses = { Herbs = 2 },
			makes = { Medicine = 1 }, counts = "Medicine",
		})
	end
end

-- a Medic treats the injured wherever they are; an infection needs the antidote, not this
local function patient(player: Player, character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not root then
		return
	end
	offer(root, {
		profession = "Medic", action = "Treat the wounds", work = "Treat", object = player.DisplayName, hold = 4, uses = { Medicine = 1 },
		ready = function(medic)
			return medic ~= player and PlayerCondition.get(player) == "Injured"
		end,
		done = function()
			PlayerCondition.recover(player)
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				humanoid.Health = humanoid.MaxHealth
			end
		end,
	})
end

-- what a player took from the table, to eat anywhere
local function pocket(player: Player, character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10) :: BasePart?
	if not root then
		return
	end
	local prompt = offer(spot(root, root.CFrame * Vector3.new(0, 1, -3)), { -- in front, or it is not seen in first person
		action = "Eat your ration", work = "Eat", object = "Wherever you are", hold = 2.5, counts = "Eat",
		ready = function(eater)
			return not eater or (eater == player and Hunger.may(player, "EatRation"))
		end,
		done = Meals.eatRation,
	})
	prompt:SetAttribute("Meal", "EatRation")
	prompt:SetAttribute("Own", true)
	prompt.KeyboardKeyCode = Enum.KeyCode.R
	prompt.GamepadKeyCode = Enum.KeyCode.DPadUp
end

---------------------------------------------------------------- Runner

type Line = { axis: string, i: number, j: number }
-- a square as a Runner saw it, and after how many nights: the maze may have moved since
type Sketch = { x: number, z: number, night: number, walls: { Line } }
type Square = { sketch: Sketch, frame: Frame, mark: TextLabel }

local DARK_INK, RED_INK = Color3.fromRGB(52, 38, 26), Color3.fromRGB(150, 52, 34)
local CLUE_INK = Color3.fromRGB(28, 58, 92) -- blue: red is for what the night moved
local CLUE_WORDS = { Prints = "tracks", Claws = "claws", Body = "drawing", Metal = "metal" }
-- how each kind of square looks. What is not explored yet stays blank
local KINDS = {
	Current = { line = DARK_INK, faint = 0, wash = Color3.fromRGB(226, 208, 168), veil = 0.35, mark = "" }, -- seen since the last shift
	Discovered = { line = DARK_INK, faint = 0.6, wash = Color3.fromRGB(150, 132, 100), veil = 0.8, mark = "" }, -- seen before it: may be out of date
	Changed = { line = RED_INK, faint = 0.55, wash = RED_INK, veil = 0.78, mark = "?" }, -- the sector moved since
}

local function kind(sketch: Sketch): string
	local sector = Maze.sectorOf((sketch.x + SECTIONS) * ACROSS, (sketch.z + SECTIONS) * ACROSS)
	if sector and Maze.changedOn(sector) > sketch.night then
		return "Changed"
	end
	return if Maze.night() > sketch.night then "Discovered" else "Current"
end

local function observe(x: number, z: number): Sketch
	local i0, j0 = (x + SECTIONS) * ACROSS, (z + SECTIONS) * ACROSS
	local walls: { Line } = {}
	for a = 0, ACROSS do
		for b = 0, ACROSS - 1 do
			if Maze.wall("X", i0 + a, j0 + b) then
				table.insert(walls, { axis = "X", i = a, j = b })
			end
			if Maze.wall("Z", i0 + b, j0 + a) then
				table.insert(walls, { axis = "Z", i = b, j = a })
			end
		end
	end
	return { x = x, z = z, night = Maze.night(), walls = walls }
end

local function mapping()
	local drawn: { [string]: Square } = {}
	local sketches: { [Player]: { [string]: Sketch } } = {}

	local desk = parts("MapRoom", "Table")[1]
	if not desk then
		return
	end
	local paper = Instance.new("Part")
	paper.Name = "MazeMap"
	paper.Size = Vector3.new(6.6, 0.05, 6.6)
	paper.CFrame = CFrame.new(desk.Position + Vector3.new(0, desk.ExtentsSize.Y / 2 + 0.04, 0)) * CFrame.Angles(0, -math.pi / 2, 0) -- north is north
	paper.Anchored = true
	paper.CanCollide = false
	paper.Color = Color3.fromRGB(186, 168, 132)
	paper.Material = Enum.Material.Fabric
	local face = Instance.new("SurfaceGui")
	face.Face = Enum.NormalId.Top
	face.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	face.PixelsPerStud = 120
	face.LightInfluence = 1
	face.Parent = paper
	paper.Parent = workspace

	local across = SECTIONS * 2 + 1
	local sheet = paper.Size.X * face.PixelsPerStud -- pixels
	local function box(parent: Instance, position: UDim2, size: UDim2, color: Color3, transparency: number): Frame
		local frame = Instance.new("Frame")
		frame.Position, frame.Size = position, size
		frame.BackgroundColor3 = color
		frame.BackgroundTransparency = transparency
		frame.BorderSizePixel = 0
		frame.Parent = parent
		return frame
	end
	local function write(parent: Instance, text: string, position: UDim2, size: UDim2, height: number, color: Color3): TextLabel
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.FontFace = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold)
		label.Text, label.TextSize, label.TextColor3 = text, height, color
		label.Position, label.Size = position, size
		label.Parent = parent
		return label
	end
	local function ink(line: Line, parent: Instance, look: any)
		local cell = 1 / ACROSS
		box(
			parent,
			UDim2.new(line.i * cell, if line.axis == "X" then -2 else 0, line.j * cell, if line.axis == "Z" then -2 else 0),
			if line.axis == "X" then UDim2.new(0, 4, cell, 0) else UDim2.new(cell, 0, 0, 4),
			look.line,
			look.faint
		)
	end
	local function paint(square: Square)
		local look = KINDS[kind(square.sketch)]
		square.frame.BackgroundColor3, square.frame.BackgroundTransparency = look.wash, look.veil
		square.mark.Text = look.mark
		for _, line in square.frame:GetChildren() do
			if line:IsA("Frame") then
				line.BackgroundColor3, line.BackgroundTransparency = look.line, look.faint
			end
		end
	end
	local function draw(key: string, sketch: Sketch)
		if drawn[key] then
			drawn[key].frame:Destroy()
		end
		local size = 0.94 / across
		local frame = box(face, UDim2.fromScale(0.03 + size * (sketch.x + SECTIONS), 0.03 + size * (sketch.z + SECTIONS)), UDim2.fromScale(size, size), DARK_INK, 1)
		local look = KINDS[kind(sketch)]
		for _, line in sketch.walls do
			ink(line, frame, look)
		end
		local mark = write(frame, "", UDim2.new(), UDim2.fromScale(1, 1), 44, RED_INK)
		drawn[key] = { sketch = sketch, frame = frame, mark = mark }
		paint(drawn[key])
	end

	local function onSheet(position: Vector3): Vector2
		local wide = Maze.CELLS * Maze.CELL
		return Vector2.new(0.5 + 0.94 * position.X / wide, 0.5 + 0.94 * position.Z / wide) * sheet
	end
	-- from where a clue was, by hand, to the edge of the sheet: what the others have to cross
	local traced: { Instance } = {}
	local function trace(clue: Clues.Clue)
		local from = onSheet(clue.position)
		local way = Vector2.new(clue.toward.X, clue.toward.Z)
		local long = math.huge
		for _, axis in { "X", "Y" } do
			local speed = (way :: any)[axis]
			if speed ~= 0 then
				long = math.min(long, ((if speed > 0 then 0.97 else 0.03) * sheet - (from :: any)[axis]) / speed)
			end
		end
		local last = from
		local pieces = math.ceil(long / 90)
		for piece = 1, pieces do
			local shaky = if piece == pieces then 0 else 2.5
			local to = from + way * long * piece / pieces + Vector2.new(-way.Y, way.X) * (math.random() * 2 - 1) * shaky
			local step = to - last
			local line = box(face, UDim2.fromOffset((last.X + to.X) / 2, (last.Y + to.Y) / 2), UDim2.fromOffset(step.Magnitude + 2, 4), CLUE_INK, 0.12)
			line.AnchorPoint = Vector2.new(0.5, 0.5)
			line.Rotation = math.deg(math.atan2(step.Y, step.X))
			line.ZIndex = 4
			table.insert(traced, line)
			last = to
		end
		local dot = box(face, UDim2.fromOffset(from.X, from.Y), UDim2.fromOffset(13, 13), CLUE_INK, 0)
		dot.AnchorPoint = Vector2.new(0.5, 0.5)
		dot.ZIndex = 4
		Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
		local below = if way.Y < 0 and from.Y < 0.92 * sheet then 6 else -26 -- on the side the line does not go
		local word = write(face, CLUE_WORDS[clue.kind], UDim2.fromOffset(from.X - 50, from.Y + below), UDim2.fromOffset(100, 20), 18, CLUE_INK)
		word.ZIndex = 4
		table.insert(traced, dot)
		table.insert(traced, word)
		if clue.kind == "Body" then -- the drawing also says where its walls are
			local arena = Maze.ARENA
			local at = onSheet(Vector3.new(Maze.center((arena.x0 + arena.x1) / 2), 0, Maze.center((arena.z0 + arena.z1) / 2)))
			for _, side in { -1, 1 } do
				local wall = box(face, UDim2.fromOffset(at.X + side * 13, at.Y), UDim2.fromOffset(8, 46), CLUE_INK, 0.1)
				wall.AnchorPoint = Vector2.new(0.5, 0.5)
				wall.Rotation = side * 2
				wall.ZIndex = 4
				table.insert(traced, wall)
			end
			local name = write(face, "two walls", UDim2.fromOffset(at.X - 50, at.Y + 24), UDim2.fromOffset(100, 20), 18, CLUE_INK)
			name.ZIndex = 4
			table.insert(traced, name)
		end
	end

	-- the Glade in the middle of the sheet, and in it what the marks mean
	local middle = 0.94 * (GLADE * 2 + 1) / across
	local glade = box(face, UDim2.fromScale(0.5 - middle / 2, 0.5 - middle / 2), UDim2.fromScale(middle, middle), Color3.fromRGB(112, 120, 74), 0.6)
	write(glade, "The Glade", UDim2.fromScale(0, 0.08), UDim2.fromScale(1, 0.16), 34, DARK_INK)
	-- the number painted on the walls of each sector
	for sector = 1, Maze.SECTORS do
		local at = onSheet(Maze.middleOf(sector))
		local number = write(face, tostring(sector), UDim2.fromOffset(at.X - 60, at.Y - 60), UDim2.fromOffset(120, 120), 92, DARK_INK)
		number.TextTransparency = 0.72
		number.ZIndex = 2
	end
	local arrow = box(glade, UDim2.new(0.07, 0, 0.84, 11), UDim2.fromOffset(26, 4), CLUE_INK, 0)
	arrow.Name = "ClueKey"
	write(glade, "Where the clues point", UDim2.new(0.07, 36, 0.84, 0), UDim2.new(0.9, -36, 0, 26), 17, DARK_INK).TextXAlignment = Enum.TextXAlignment.Left
	for row, entry in { { "Current", "As it stands now" }, { "Discovered", "Seen before, not checked" }, { "Changed", "Moved in the night" } } do
		local look = KINDS[entry[1]]
		local y = 0.18 + row * 0.16
		local swatch = box(glade, UDim2.new(0.07, 0, y, 0), UDim2.fromOffset(26, 26), look.wash, look.veil)
		box(swatch, UDim2.fromOffset(0, 11), UDim2.new(1, 0, 0, 4), look.line, look.faint)
		local label = write(glade, entry[2], UDim2.new(0.07, 36, y, 0), UDim2.new(0.9, -36, 0, 26), 17, DARK_INK)
		label.TextXAlignment = Enum.TextXAlignment.Left
	end

	local function count(player: Player)
		local total = 0
		for _ in sketches[player] or {} do
			total += 1
		end
		player:SetAttribute("Sketches", total)
	end

	offer(onTop(desk), {
		profession = "Runner", action = "Draw your sketches", work = "Draw", object = "Map of the maze", hold = 4,
		ready = function(player)
			return not player or next(sketches[player] or {}) ~= nil or ((player:GetAttribute("Clues") or 0) :: number) > 0
		end,
		done = function(player)
			for key, sketch in sketches[player] do
				local old = drawn[key]
				if not old or old.sketch.night < sketch.night then -- another Runner may have brought the same one
					draw(key, sketch)
					add("Done_Draw", 1)
				end
			end
			sketches[player] = {}
			count(player)
			for _, clue in Clues.hand(player) do
				trace(clue)
			end
		end,
	}):SetAttribute("NeedsSketches", true)

	-- unsaved sketches are lost with the Runner
	local function forget(player: Player)
		sketches[player] = {}
		count(player)
	end
	local function onPlayer(player: Player)
		forget(player)
		player:GetAttributeChangedSignal("Condition"):Connect(function()
			if PlayerCondition.get(player) == "Dead" then
				forget(player)
			end
		end)
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		sketches[player] = nil
	end)

	local explored: { [string]: number } = {} -- the night after which somebody last sketched it
	table.insert(resets, function() -- nobody knows this maze
		for _, square in drawn do
			square.frame:Destroy()
		end
		drawn, explored = {}, {}
		for _, mark in traced do
			mark:Destroy()
		end
		table.clear(traced)
		for player in sketches do
			forget(player)
		end
	end)
	local night = 0
	while true do
		task.wait(1)
		if Maze.night() > night then
			for _, square in drawn do
				paint(square)
			end
		end
		night = Maze.night()
		for player, own in sketches do
			local character = player.Character
			if not character or PlayerCondition.get(player) == "Dead" or not Roster.duty(player, "Runner") then
				continue
			end
			local position = character:GetPivot().Position
			local x, z = math.round(position.X / SECTION), math.round(position.Z / SECTION)
			local key = `{x},{z}`
			local ring = math.max(math.abs(x), math.abs(z))
			local known = own[key] or (drawn[key] and drawn[key].sketch)
			if ring > GLADE and ring <= SECTIONS and (not known or known.night < night) then
				own[key] = observe(x, z)
				count(player)
				if (explored[key] or -1) < night then
					explored[key] = night
					add("Done_Explore", 1)
				end
			end
		end
	end
end

---------------------------------------------------------------- putting things down

local function drop(player: Player)
	local model = Carrying.putDown(player)
	local core = model and model.PrimaryPart
	if model and core then
		local prompt = offer(core, {
			action = "Pick up", object = model.Name, hold = 0,
			done = function(taker)
				Carrying.pickUp(taker, model)
			end,
		})
		-- its own key, so that it shows beside whatever work is near
		prompt.KeyboardKeyCode = Enum.KeyCode.F
		prompt.GamepadKeyCode = Enum.KeyCode.ButtonY
		prompt.UIOffset = Vector2.new(0, -80)
	end
end

putDown.OnServerEvent:Connect(function(player)
	if Carrying.get(player) then
		drop(player)
	end
end)

local function onPlayer(player: Player)
	local function onCharacter(character: Model)
		task.spawn(patient, player, character)
		task.spawn(pocket, player, character)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid and humanoid:IsA("Humanoid") then
			humanoid.Died:Once(function()
				drop(player)
			end)
		end
	end
	player.CharacterAdded:Connect(onCharacter)
	player:GetAttributeChangedSignal("Condition"):Connect(refresh)
	if player.Character then
		onCharacter(player.Character)
	end
end

garden()
kitchen()
nightFire()
hauling()
building()
infirmary()
Clues.start(offer, refresh)
Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayer, player)
end
-- every morning the day's tasks start again
workspace:GetAttributeChangedSignal("Day"):Connect(function()
	for attribute in work:GetAttributes() do
		if attribute:match("^Done_") then
			work:SetAttribute(attribute, 0)
		end
	end
end)
workspace:GetAttributeChangedSignal("MazeSeed"):Connect(function()
	for thing, amount in AT_FIRST do
		work:SetAttribute("Stock_" .. thing, amount)
	end
	for _, reset in resets do
		reset()
	end
	refresh()
end)
mapping() -- last: it keeps watching the maze
