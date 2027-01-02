--!strict
-- The signs of something larger that lives in the maze. Every morning there are three more, until there are enough lines on the
-- map: one never far from the south gate, and each where its line makes a wide angle with the others, or they would not cross.
-- Every clue points to the sector where the Alpha sleeps, and nobody is ever told which one that is.
-- Whoever takes a clue has it until it is on the map; if they die or leave first, it is back where it was.
-- Player attribute "Clues": how many the player still has to show.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Maze = require(script.Parent.Maze)
local PlayerCondition = require(script.Parent.PlayerCondition)
local Props = require(ReplicatedStorage.Shared.Props)

local Clues = {}

Clues.ENOUGH = 3 -- lines that settle where it is
local EACH_DAY = 3
local DENS = { 2, 3, 4 } -- sectors around the arena where it can sleep
local BY_THE_GATE = { 5, 6, 7 } -- sectors where the first clue of each day is
-- cells to walk from the south gate; a whole day is about 120, there and back
local NEAR, FAR = NumberRange.new(4, 13), NumberRange.new(6, 32)
local APART = 3 -- cells between two clues, at least
local OFF_THE_DEN = 7 -- cells: closer than this a line says nothing
local SPREAD = 1.5 -- cells around the middle of the sector where the lines lead
local TRIES = 24 -- places looked at for each clue

local IMAGES = { print = 136048561495219, claws = 135738826615192, oil = 100234187915209 }
local ROOM = Maze.CELL / 2 - Maze.WALL / 2 - 2 -- from the middle of a cell to where a wall can come up
local CLAWS = Vector3.new(19, 25, 0.05)
local CLAWS_AT = 23 -- studs above the ground: no other one reaches there

export type Clue = {
	kind: string,
	position: Vector3,
	toward: Vector3, -- level, one stud long
	model: Model,
	taker: Player?,
	shown: boolean,
}
type Spot = { x: number, z: number, wall: CFrame? }

local KINDS = {
	Prints = { action = "Sketch the tracks", object = "Deep tracks", work = "Draw", hold = 4 },
	Claws = { action = "Sketch the marks", object = "Marks high on the wall", work = "Draw", hold = 4 },
	Body = { action = "Take the drawing", object = "A Glader, from before", work = "Pick", hold = 2.5 },
	Metal = { action = "Take the metal", object = "Torn metal", work = "Pick", hold = 2.5 },
}

local clues: { Clue } = {}
local rng = Random.new()
local den = Vector3.zero
local deck: { string } = {}
local lines = 0 -- already on the map
local folder = Instance.new("Folder")
folder.Name = "Clues"
local told = Instance.new("RemoteEvent")
told.Name = "ClueFound"

---------------------------------------------------------------- what they look like

local function card(parent: Instance, size: Vector3, at: CFrame, face: Enum.NormalId, image: number): Part
	local part = Instance.new("Part")
	part.Name = "Mark"
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Transparency = 1
	part.Material = Enum.Material.Concrete
	part.Size = size
	part.CFrame = at
	local decal = Instance.new("Decal")
	decal.Face = face
	decal.Texture = `rbxassetid://{image}`
	decal.Parent = part
	part.Parent = parent
	return part
end

-- two rows of stabs, the blades out of step, as it walked through. The top of the image is at +z, behind
local function tracks(model: Model, at: CFrame, middle: Vector3)
	for _, side in { -1, 1 } do
		for step = -2, 2 do
			for pair = 0, 1 do -- the legs behind tread beside the ones in front
				local place = at * CFrame.new(side * (6.5 + pair * 2.6) + rng:NextNumber(-0.7, 0.7), 0, -(step * 9 + side * 2.2 + pair * 2.5) + rng:NextNumber(-0.8, 0.8))
				local off = place.Position - middle
				if math.max(math.abs(off.X), math.abs(off.Z)) < ROOM then
					local size = rng:NextNumber(4.6, 5.8) * (1 - pair * 0.2)
					card(model, Vector3.new(size, 0.05, size), place * CFrame.Angles(0, math.pi + rng:NextNumber(-0.22, 0.22), 0) + Vector3.yAxis * (0.04 + rng:NextNumber() * 0.02), Enum.NormalId.Top, IMAGES.print)
				end
			end
		end
	end
end

-- puts the thing in the maze, and returns what the work is done at
local function build(kind: string, spot: Spot, middle: Vector3, toward: Vector3): (Model, BasePart)
	local model = Instance.new("Model")
	model.Name = kind
	local ahead = CFrame.lookAlong(middle, toward)
	local core = Instance.new("Part")
	core.Name = "Core"
	core.Anchored = true
	core.CanCollide, core.CanTouch, core.CanQuery = false, false, false
	core.Transparency = 1
	core.Size = Vector3.one
	core.CFrame = ahead + Vector3.yAxis
	core.Parent = model
	if kind == "Prints" then
		core.Size = Vector3.new(12, 0.5, 20)
		tracks(model, ahead, middle)
	elseif kind == "Claws" then
		local wall = spot.wall :: CFrame
		-- seen from the front, the climb leans to the side it went
		local right = -wall.RightVector
		local roll = if toward:Dot(right) > 0 then 0 else math.rad(38)
		card(model, CLAWS, wall * CFrame.new(0, CLAWS_AT, -0.2) * CFrame.Angles(0, 0, -roll), Enum.NormalId.Front, IMAGES.claws)
		core.CFrame = wall * CFrame.new(0, 3.2, -0.3)
		core.Size = Vector3.new(14, 1, 0.5)
	elseif kind == "Body" then
		local body = (ServerStorage :: any).Clues.Glader:Clone() :: Model -- lies with its arm towards -z
		body:PivotTo(ahead)
		body.Parent = model
		core.CFrame = ahead * CFrame.new(0.5, 0.6, -3.2)
	else
		card(model, Vector3.new(19, 0.05, 9.5), ahead * CFrame.new(0, 0.05, 0) * CFrame.Angles(0, -math.pi / 2, 0), Enum.NormalId.Top, IMAGES.oil)
		local metal = Props.build("Scrap")
		metal.Name = "Taken"
		for _, part in metal:GetDescendants() do
			if part:IsA("BasePart") then
				part.Anchored = true
			end
		end
		metal:PivotTo(ahead * CFrame.new(0, 0, 6.3) * CFrame.Angles(0, rng:NextNumber(-3, 3), 0))
		metal.Parent = model
		core.CFrame = ahead * CFrame.new(0, 0.6, 6.3)
	end
	model.Parent = folder
	return model, core
end

-- what went into a pocket is not there for the next one to see
local function show(clue: Clue)
	local gone = clue.taker ~= nil or clue.shown
	local thing = clue.model:FindFirstChild("Taken", true)
	if not thing then
		return
	end
	for _, part in { thing, table.unpack(thing:GetDescendants()) } do
		if part:IsA("BasePart") and part.Name ~= "Core" then
			part.Transparency = if gone then 1 else 0
		elseif part:IsA("Decal") then
			part.Transparency = if gone then 1 else 0
		end
	end
end

---------------------------------------------------------------- where they are

-- a side of a cell with a wall that never moves and no ivy where the marks go: its foot, looking out of it
local function bareWall(x: number, z: number): CFrame?
	for _, side in { { "X", x, z, x - 1, z }, { "X", x + 1, z, x + 1, z }, { "Z", x, z, x, z - 1 }, { "Z", x, z + 1, x, z + 1 } } do
		local axis, i, j, x2, z2 = table.unpack(side :: { any })
		local wall = not Maze.inMaze(x2, z2) and Maze.wall(axis, i, j) and workspace.Map.Maze:FindFirstChild(`Wall{axis}_{i}_{j}`)
		if not wall then
			continue
		end
		local here = Vector3.new(Maze.center(x), 0, Maze.center(z))
		local foot = Vector3.new(wall.Position.X, 0, wall.Position.Z)
		local out = (here - foot).Unit
		local frame = CFrame.lookAlong(foot + out * Maze.WALL / 2, out)
		local bare = true
		for _, leaves in wall:GetChildren() do
			if leaves.Name == "Ivy" or leaves.Name == "Number" then
				local at = frame:PointToObjectSpace(leaves.Position)
				if at.Z < 2 and math.abs(at.X) < (leaves.Size.X + CLAWS.X) / 2 - 2 and math.abs(at.Y - CLAWS_AT) < (leaves.Size.Y + CLAWS.Y) / 2 - 2 then
					bare = false
				end
			end
		end
		if bare then
			return frame
		end
	end
	return nil
end

-- the angle between two lines, whichever way each one goes
local function between(a: Vector3, b: Vector3): number
	return math.acos(math.clamp(math.abs(a:Dot(b)), 0, 1))
end

local function find(kind: string, walk: NumberRange, among: { number }?): (Spot?, Vector3, Vector3)
	local away = Maze.fromGate()
	local all: { Spot } = {}
	for x = 0, Maze.CELLS - 1 do
		for z = 0, Maze.CELLS - 1 do
			if not Maze.inMaze(x, z) or Maze.inArena(x, z) then
				continue
			end
			local steps = away(x, z)
			local middle = Vector3.new(Maze.center(x), 0, Maze.center(z))
			local free = steps ~= nil and steps >= walk.Min and steps <= walk.Max
				and (not among or table.find(among, Maze.sectorOf(x, z) :: number) ~= nil)
				and (middle - den).Magnitude > OFF_THE_DEN * Maze.CELL
			for _, other in clues do
				free = free and (other.position - middle).Magnitude > APART * Maze.CELL
			end
			if free then
				table.insert(all, { x = x, z = z })
			end
		end
	end
	rng:Shuffle(all)
	local best: Spot?, place, heading, widest = nil, Vector3.zero, Vector3.zero, -1
	local looked = 0
	for _, spot in all do
		if kind == "Claws" then
			spot.wall = bareWall(spot.x, spot.z)
			if not spot.wall then
				continue
			end
		end
		looked += 1
		if looked > TRIES then
			break
		end
		local middle = Vector3.new(Maze.center(spot.x), 0, Maze.center(spot.z))
		local around = Vector3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)) * SPREAD * Maze.CELL
		local toward = (den + around - middle).Unit
		local angle = math.huge
		for _, other in clues do
			angle = math.min(angle, between(toward, other.toward))
		end
		if angle > widest then
			best, place, heading, widest = spot, middle, toward, angle
		end
	end
	return best, place, heading
end

---------------------------------------------------------------- who has them

local function count(player: Player)
	local total = 0
	for _, clue in clues do
		if clue.taker == player and not clue.shown then
			total += 1
		end
	end
	player:SetAttribute("Clues", total)
end

local function giveBack(player: Player)
	for _, clue in clues do
		if clue.taker == player and not clue.shown then
			clue.taker = nil
			show(clue)
		end
	end
	count(player)
end

-- what a player puts on the map. The caller draws it
function Clues.hand(player: Player): { Clue }
	local handed = {}
	for _, clue in clues do
		if clue.taker == player and not clue.shown then
			clue.shown = true
			lines += 1
			table.insert(handed, clue)
		end
	end
	count(player)
	if #handed > 0 then
		told:FireClient(player, "Line", lines)
	end
	return handed
end

local COMPASS = { "east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east" }
local function compass(toward: Vector3): string
	return COMPASS[math.round(math.atan2(toward.Z, toward.X) / (math.pi / 4)) % 8 + 1]
end

-- offer: how the Glade's work makes a prompt
function Clues.start(offer: (parent: Instance, job: any) -> ProximityPrompt, changed: () -> ())
	folder.Parent = workspace
	told.Parent = ReplicatedStorage

	local function place(walk: NumberRange, among: { number }?)
		if #deck == 0 then
			-- one body is enough: the others say where, not how
			deck = if #clues == 0 then { "Prints", "Claws", "Body", "Metal" } else { "Prints", "Claws", "Metal" }
			rng:Shuffle(deck)
			local before = clues[#clues]
			if before and deck[#deck] == before.kind then -- never twice in a row
				deck[1], deck[#deck] = deck[#deck], deck[1]
			end
		end
		local kind = table.remove(deck) :: string
		local found, middle, toward = find(kind, walk, among)
		if not found and kind == "Claws" then -- no bare wall around
			kind = "Prints"
			found, middle, toward = find(kind, walk, among)
		end
		if not found then
			warn("No place left in the maze for a clue")
			return
		end
		local model, core = build(kind, found, middle, toward)
		local clue: Clue = { kind = kind, position = middle, toward = toward, model = model, taker = nil, shown = false }
		table.insert(clues, clue)
		local look = KINDS[kind]
		local spot: Instance = core
		if kind == "Prints" or kind == "Claws" then -- wide: the client keeps the spot beside its player
			local beside = Instance.new("Attachment")
			beside.Name = "WorkSpot"
			beside.Parent = core
			beside:AddTag("WorkAlong")
			spot = beside
		end
		offer(spot, {
			profession = "Runner", action = look.action, work = look.work, object = look.object, hold = look.hold, counts = "Clue",
			ready = function()
				return clue.taker == nil and not clue.shown
			end,
			done = function(player)
				clue.taker = player
				show(clue)
				count(player)
				told:FireClient(player, clue.kind, compass(clue.toward))
			end,
		})
	end

	local function morning()
		local day = workspace:GetAttribute("Day") :: number?
		if not day or day == 0 or lines >= Clues.ENOUGH then
			return
		end
		for number = 1, EACH_DAY do
			if number == 1 then
				place(NEAR, BY_THE_GATE)
			else
				place(FAR)
			end
		end
	end
	local function begin()
		for _, clue in clues do
			clue.model:Destroy()
		end
		clues, deck, lines = {}, {}, 0
		rng = Random.new((workspace:GetAttribute("MazeSeed") or 0) :: number + 31)
		den = Maze.middleOf(DENS[rng:NextInteger(1, #DENS)])
		for _, player in Players:GetPlayers() do
			count(player)
		end
	end
	workspace:GetAttributeChangedSignal("MazeSeed"):Connect(begin)
	workspace:GetAttributeChangedSignal("Day"):Connect(morning)
	begin()
	morning()

	local function onPlayer(player: Player)
		count(player)
		player:GetAttributeChangedSignal("Condition"):Connect(function()
			if PlayerCondition.get(player) == "Dead" then
				giveBack(player)
				changed()
			end
		end)
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
	Players.PlayerRemoving:Connect(function(player)
		giveBack(player)
		changed()
	end)
end

return Clues
