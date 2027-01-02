--!strict
-- The maze: its plan, and how it changes at night. Art/Map/studio/blockout.luau builds the map from the same plan.
-- Eight sectors stand around the Glade. Each has a few configurations, always the same ones, and all of them reach every cell
-- of the sector. Two sectors side by side meet at fixed connection points, and all but one of those are open, so sectors can
-- change on their own and the maze still hangs together. A session has a seed, and everything that changes follows from it.
-- Each wall that can move is one part in workspace.Map.Maze, named after the passage it closes: WallX_i_j stands on the west
-- side of cell (i, j), WallZ_i_j on its north side. Every configuration has as many walls as the others, so a shift only moves them.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sliding = require(ReplicatedStorage.Shared.Sliding)

local Maze = {}

Maze.CELL, Maze.WALL, Maze.HEIGHT = 56, 16, 90 -- corridors are CELL - WALL = 40 wide; the creature is 28 wide
Maze.SECTOR = 9 -- cells per side of a sector. The Glade is as big as one
Maze.CELLS = Maze.SECTOR * 3 -- per side of the whole map
Maze.GLADE_FIRST, Maze.GLADE_LAST = 9, 17 -- cells the Glade takes on each axis
Maze.MIDDLE = 13
Maze.ARENA = { x0 = 22, x1 = 24, z0 = 2, z1 = 4 } -- the Alpha's arena, north-east
Maze.EXIT_CELL = 4 -- the way out, on the south edge
Maze.GATES = { -- passages with a door
	[`Z_{Maze.MIDDLE}_{Maze.GLADE_FIRST}`] = "NorthDoor",
	[`Z_{Maze.MIDDLE}_{Maze.GLADE_LAST + 1}`] = "SouthDoor",
	[`X_{Maze.GLADE_FIRST}_{Maze.MIDDLE}`] = "WestDoor",
	[`X_{Maze.GLADE_LAST + 1}_{Maze.MIDDLE}`] = "EastDoor",
	[`Z_{Maze.EXIT_CELL}_{Maze.CELLS}`] = "ExitDoor",
} :: { [string]: string }

local SHIFTS = { 2, 4, 6 } -- sectors that change on the first night, the second...; the last number holds for the nights after
local CONFIGURATIONS = 8 -- of each sector, from the most direct to the most roundabout
local DRAWN_WITH = 7 -- the seed of the configurations. Another one makes another maze: build the map again
local LOOPS = 0.12 -- passages opened beyond the ones needed to reach every cell, per cell: a chase has more than one way out
local POINTS = { 1, 4, 7 } -- connection points along the side of a sector, in cells
local BORDER_CHANGES = 0.6 -- chance that the connections of a changing sector change too
local ROOM = 24 -- studs around a wall that must be empty before it comes up
local SWEEP = 30 -- seconds from the first sector to start to the last

type Passage = { name: string, axis: string, i: number, j: number, a: number, b: number }
type Plan = { [string]: boolean } -- the passages that are open
type Sector = { x: number, z: number, passages: { Passage }, configurations: { Plan } }
type Border = { a: number, b: number, passages: { Passage }, points: { Passage } }
type State = { configuration: { number }, closed: { number } } -- of each sector; and, of each border, the point that is shut

function Maze.corner(i: number): number
	return (i - Maze.CELLS / 2) * Maze.CELL
end
function Maze.center(i: number): number
	return Maze.corner(i) + Maze.CELL / 2
end
function Maze.inGlade(x: number, z: number): boolean
	return x >= Maze.GLADE_FIRST and x <= Maze.GLADE_LAST and z >= Maze.GLADE_FIRST and z <= Maze.GLADE_LAST
end
function Maze.inArena(x: number, z: number): boolean
	local arena = Maze.ARENA
	return x >= arena.x0 and x <= arena.x1 and z >= arena.z0 and z <= arena.z1
end
function Maze.inMaze(x: number, z: number): boolean
	return x >= 0 and x < Maze.CELLS and z >= 0 and z < Maze.CELLS and not Maze.inGlade(x, z)
end

-- where the wall of a passage stands. X walls and Z walls are the same slab, a quarter turn apart
function Maze.place(axis: string, i: number, j: number): CFrame
	if axis == "X" then
		return CFrame.new(Maze.corner(i), Maze.HEIGHT / 2, Maze.center(j)) * CFrame.Angles(0, math.pi / 2, 0)
	end
	return CFrame.new(Maze.center(i), Maze.HEIGHT / 2, Maze.corner(j))
end

-- the arena is one place, whatever cell of it you stand in
local function cell(x: number, z: number): number
	if Maze.inArena(x, z) then
		x, z = Maze.ARENA.x0, Maze.ARENA.z0
	end
	return x * Maze.CELLS + z
end

-- the sectors, clockwise from the north-west
local sectors: { Sector } = {}
for _, at in { { 0, 0 }, { 1, 0 }, { 2, 0 }, { 2, 1 }, { 2, 2 }, { 1, 2 }, { 0, 2 }, { 0, 1 } } do
	table.insert(sectors, { x = at[1], z = at[2], passages = {}, configurations = {} })
end
Maze.SECTORS = #sectors
-- the sector a cell belongs to; nil in the Glade
function Maze.sectorOf(x: number, z: number): number?
	for index, sector in sectors do
		if x // Maze.SECTOR == sector.x and z // Maze.SECTOR == sector.z then
			return index
		end
	end
	return nil
end

-- the middle of a sector, on the ground
function Maze.middleOf(sector: number): Vector3
	local function middle(i: number): number
		return Maze.corner(i * Maze.SECTOR) + Maze.SECTOR * Maze.CELL / 2
	end
	return Vector3.new(middle(sectors[sector].x), 0, middle(sectors[sector].z))
end

local passages: { Passage } = {}
local sides: { [number]: { Passage } } = {} -- of each cell
local borders: { Border } = {}
for i = 0, Maze.CELLS - 1 do
	for j = 0, Maze.CELLS - 1 do
		for _, axis in { "X", "Z" } do
			local x, z = if axis == "X" then i - 1 else i, if axis == "Z" then j - 1 else j
			if not (Maze.inMaze(i, j) and Maze.inMaze(x, z)) then
				continue
			end
			local passage = { name = `{axis}_{i}_{j}`, axis = axis, i = i, j = j, a = cell(i, j), b = cell(x, z) }
			if passage.a == passage.b then
				continue
			end
			table.insert(passages, passage)
			for _, at in { passage.a, passage.b } do
				sides[at] = sides[at] or {}
				table.insert(sides[at], passage)
			end
			local here, there = Maze.sectorOf(i, j) :: number, Maze.sectorOf(x, z) :: number
			if here == there then
				table.insert(sectors[here].passages, passage)
				continue
			end
			local border: Border? = nil
			for _, known in borders do
				if known.a == there and known.b == here then
					border = known
				end
			end
			if not border then
				border = { a = there, b = here, passages = {}, points = {} }
				table.insert(borders, border :: Border)
			end
			local found = border :: Border
			table.insert(found.passages, passage)
			if table.find(POINTS, (if axis == "X" then j else i) % Maze.SECTOR) then
				table.insert(found.points, passage)
			end
		end
	end
end

-- how many steps away every cell is that can be reached
local function flood(plan: Plan, from: number): { [number]: number }
	local steps = { [from] = 0 }
	local queue, first = { from }, 1
	while queue[first] do
		local at = queue[first]
		first += 1
		for _, side in sides[at] do
			local other = if side.a == at then side.b else side.a
			if plan[side.name] and not steps[other] then
				steps[other] = steps[at] + 1
				table.insert(queue, other)
			end
		end
	end
	return steps
end

-- one way to lay out a sector: joins all its cells at random, then opens loops, first out of the dead ends
local function configure(sector: Sector, rng: Random): Plan
	local plan: Plan = {}
	local joined: { [number]: number } = {}
	local function root(at: number): number
		while joined[at] do
			at = joined[at]
		end
		return at
	end
	local order = table.clone(sector.passages)
	rng:Shuffle(order)
	local open = 0
	for _, passage in order do
		local a, b = root(passage.a), root(passage.b)
		if a ~= b then
			joined[a] = b
			plan[passage.name] = true
			open += 1
		end
	end
	local target = open + math.floor((open + 1) * LOOPS)
	for pass = 1, 2 do
		for _, passage in order do
			if open >= target then
				break
			elseif plan[passage.name] then
				continue
			end
			local wanted = pass == 2
			for _, at in { passage.a, passage.b } do
				local ways = 0
				for _, side in sides[at] do
					ways += if plan[side.name] then 1 else 0
				end
				wanted = wanted or ways == 1
			end
			if wanted then
				plan[passage.name] = true
				open += 1
			end
		end
	end
	return plan
end

for index, sector in sectors do
	local ends: { number } = {} -- where its corridors are entered from
	for _, border in borders do
		for _, point in if border.a == index or border.b == index then border.points else {} do
			table.insert(ends, if border.a == index then point.b else point.a)
		end
	end
	local measured: { { plan: Plan, length: number } } = {}
	for number = 1, CONFIGURATIONS do
		local plan = configure(sector, Random.new(DRAWN_WITH * 1000 + index * 50 + number))
		local length = 0
		for _, from in ends do
			local steps = flood(plan, from)
			for _, to in ends do
				length += steps[to]
			end
		end
		table.insert(measured, { plan = plan, length = length })
	end
	table.sort(measured, function(p, q)
		return p.length < q.length
	end)
	for _, entry in measured do
		table.insert(sector.configurations, entry.plan)
	end
end

---------------------------------------------------------------- the plan of now

local function planOf(state: State): Plan
	local plan: Plan = {}
	for index, sector in sectors do
		for name in sector.configurations[state.configuration[index]] do
			plan[name] = true
		end
	end
	for index, border in borders do
		for number, point in border.points do
			if number ~= state.closed[index] then
				plan[point.name] = true
			end
		end
	end
	return plan
end

-- whether every cell can be reached, and so every gate, the arena and the exit
local function whole(plan: Plan): boolean
	local steps = flood(plan, passages[1].a)
	for at in sides do
		if not steps[at] then
			return false
		end
	end
	return true
end

-- the state the map is built in
local state: State = { configuration = table.create(#sectors, 1), closed = table.create(#borders, 1) }
local plan = planOf(state)
local seed = 0
local night = 0 -- shifts so far
local changedOn: { number } = table.create(#sectors, 0) -- night of the last shift of each sector

-- shifts since the session began, and the one in which a sector last changed
function Maze.night(): number
	return night
end
function Maze.changedOn(sector: number): number
	return changedOn[sector]
end

-- how many cells have to be walked today from the south gate to each one
function Maze.fromGate(): (x: number, z: number) -> number?
	local steps = flood(plan, cell(Maze.MIDDLE, Maze.GLADE_LAST + 1))
	return function(x, z)
		return steps[cell(x, z)]
	end
end

-- whether a wall stands there; nil where there is never anything: in the open and outside the map
function Maze.wall(axis: string, i: number, j: number): boolean?
	local x, z = if axis == "X" then i - 1 else i, if axis == "Z" then j - 1 else j
	local here, there = Maze.inMaze(i, j), Maze.inMaze(x, z)
	if here and there then
		return if cell(i, j) == cell(x, z) then nil else not plan[`{axis}_{i}_{j}`]
	elseif here or there then
		return Maze.GATES[`{axis}_{i}_{j}`] == nil
	end
	return nil
end

-- a configuration for a sector: on the first night one of the direct ones, later one of the roundabout ones
local function pick(rng: Random, nights: number, now: number?): number
	local half = CONFIGURATIONS // 2
	local level = math.clamp((nights - 1) / (#SHIFTS - 1), 0, 1)
	local first = 1 + math.round(level * half)
	local number
	repeat
		number = rng:NextInteger(first, first + half - 1)
	until number ~= now
	return number
end

---------------------------------------------------------------- moving the walls

type Move = { wall: BasePart, from: CFrame, to: CFrame }

local function creatureAt(): Vector3?
	local creature = workspace:FindFirstChild("Creature")
	return if creature and creature:IsA("PVInstance") then creature:GetPivot().Position else nil
end
local function playersAt(): { Vector3 }
	local found = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(found, player.Character:GetPivot().Position)
		end
	end
	return found
end

-- the creature may be hanging on a wall: its sector stays as it is
local function held(index: number): boolean
	local at = creatureAt()
	if not at then
		return false
	end
	local x, z = math.floor(at.X / Maze.CELL + Maze.CELLS / 2), math.floor(at.Z / Maze.CELL + Maze.CELLS / 2)
	for dx = -1, 1 do
		for dz = -1, 1 do
			if Maze.inMaze(x, z) and Maze.sectorOf(x + dx, z + dz) == index then
				return true
			end
		end
	end
	return false
end

-- pairs the walls of some passages with the places they go to, and names them after those
local function pairUp(group: { Passage }, new: Plan, moves: { Move })
	local folder = workspace.Map.Maze
	local spare: { BasePart }, from: { CFrame }, gaps: { Passage } = {}, {}, {}
	for _, passage in group do
		local wall = folder:FindFirstChild("Wall" .. passage.name) :: BasePart?
		if wall and new[passage.name] then
			table.insert(spare, wall)
			table.insert(from, Maze.place(passage.axis, passage.i, passage.j))
		elseif not wall and not new[passage.name] then
			table.insert(gaps, passage)
		end
	end
	assert(#spare == #gaps, "the map was built from another plan: run Art/Map/studio/blockout.luau again")
	for index, passage in gaps do
		spare[index].Name = "Wall" .. passage.name
		table.insert(moves, { wall = spare[index], from = from[index], to = Maze.place(passage.axis, passage.i, passage.j) })
	end
end

local function occupied(place: CFrame): boolean
	local all = playersAt()
	table.insert(all, creatureAt())
	for _, position in all do
		local from = place:PointToObjectSpace(position)
		if math.abs(from.X) < (Maze.CELL - Maze.WALL) / 2 + ROOM and math.abs(from.Z) < Maze.WALL / 2 + ROOM then
			return true
		end
	end
	return false
end

local pending: { [BasePart]: boolean } = {} -- walls on their way
local session = 0 -- a new one leaves the walls that are still on their way where they are

-- whether a sector still has walls on their way from an earlier night
local function busy(index: number): boolean
	local function any(group: { Passage }): boolean
		for _, passage in group do
			local wall = workspace.Map.Maze:FindFirstChild("Wall" .. passage.name) :: BasePart?
			if wall and pending[wall] then
				return true
			end
		end
		return false
	end
	for _, border in borders do
		if (border.a == index or border.b == index) and any(border.points) then
			return true
		end
	end
	return any(sectors[index].passages)
end

-- here on the server a wall is either up or gone: gone once it is down, and up from the moment it starts to rise
local function slide(move: Move, after: number)
	local wall = move.wall
	local down = Vector3.yAxis * Sliding.DEPTH
	local mine = session
	pending[wall] = true
	task.wait(after)
	if session ~= mine then
		return
	end
	Sliding.start(wall, move.from, move.from - down, "Sink")
	task.wait(Sliding.TIME.Sink)
	if session ~= mine then
		return
	end
	CollectionService:RemoveTag(wall, Sliding.TAG)
	wall:PivotTo(move.to - down)
	task.wait(1 + math.random() * 2)
	while session == mine and occupied(move.to) do
		task.wait(0.5)
	end
	if session ~= mine then
		return
	end
	Sliding.start(wall, move.to - down, move.to, "Rise")
	wall:PivotTo(move.to)
	task.wait(Sliding.TIME.Rise)
	if session == mine then
		CollectionService:RemoveTag(wall, Sliding.TAG)
		pending[wall] = nil
	end
end

-- puts some sectors, and the connections around them, in a new state
local function enter(new: State, changed: { number }): { { Move } }
	local all: { { Move } } = {}
	local newPlan = planOf(new)
	for place, index in changed do
		all[place] = {}
		pairUp(sectors[index].passages, newPlan, all[place])
	end
	for index, border in borders do
		local place = table.find(changed, border.a) or table.find(changed, border.b)
		if place then
			pairUp(border.points, newPlan, all[place])
		end
	end
	state, plan = new, newPlan
	return all
end

-- a maze for a new session, at once. The same seed always gives the same maze and the same nights
function Maze.begin(sessionSeed: number)
	seed, night = sessionSeed, 0
	session += 1
	local rng = Random.new(seed)
	local new = table.clone(state)
	new.configuration, new.closed = table.clone(state.configuration), table.clone(state.closed)
	local changed = {}
	for index in sectors do
		changedOn[index] = 0
		local number = pick(rng, 1)
		if not held(index) then
			new.configuration[index] = number
			table.insert(changed, index)
		end
	end
	for index, border in borders do
		local closed = rng:NextInteger(1, #POINTS)
		if not held(border.a) and not held(border.b) then
			new.closed[index] = closed
		end
	end
	assert(whole(planOf(new)), "part of the maze cannot be reached")
	enter(new, changed)
	table.clear(pending)
	for _, passage in passages do
		local wall = workspace.Map.Maze:FindFirstChild("Wall" .. passage.name) :: BasePart?
		if wall then
			CollectionService:RemoveTag(wall, Sliding.TAG)
			wall:PivotTo(Maze.place(passage.axis, passage.i, passage.j))
		end
	end
end

-- the shift of a night: some sectors change, one after the other, with everybody there to hear it. It goes on by itself, and a
-- wall waits for whoever stands where it has to come up. Returns the sectors that change
function Maze.shift(): { number }
	night += 1
	local still: { boolean } = {} -- sectors that cannot change tonight
	for index in sectors do
		still[index] = held(index) or busy(index)
	end
	local rng = Random.new(seed + night * 7919)
	local order = {}
	for index in sectors do
		table.insert(order, index)
	end
	rng:Shuffle(order)
	local changed: { number } = {}
	for _, index in order do
		if #changed < SHIFTS[math.min(night, #SHIFTS)] and not still[index] then
			table.insert(changed, index)
		end
	end

	local new: State = { configuration = table.clone(state.configuration), closed = table.clone(state.closed) }
	for _, index in changed do
		new.configuration[index] = pick(rng, night, state.configuration[index])
		changedOn[index] = night
	end
	for index, border in borders do
		if (table.find(changed, border.a) or table.find(changed, border.b)) and not still[border.a] and not still[border.b] and rng:NextNumber() < BORDER_CHANGES then
			new.closed[index] = (state.closed[index] + rng:NextInteger(0, #POINTS - 2)) % #POINTS + 1
		end
	end
	assert(whole(planOf(new)), "part of the maze cannot be reached")

	for place, moves in enter(new, changed) do
		for _, move in moves do
			task.spawn(slide, move, (place - 1) / math.max(#changed - 1, 1) * SWEEP + math.random() * 6)
		end
	end
	return changed
end

return Maze
