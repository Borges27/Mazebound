--!strict
-- The plan of the maze: where its corridors run, and how it changes. Art/Map/studio/blockout.luau builds the map from the same
-- plan. Each wall that can move is one part in workspace.Map.Maze, named after the passage it closes: WallX_i_j stands on the
-- west side of cell (i, j), WallZ_i_j on its north side. Every plan has as many walls as the one before, so a change only
-- moves them. Every cell can always be reached.
local Players = game:GetService("Players")

local Maze = {}

Maze.CELL, Maze.WALL, Maze.HEIGHT = 56, 16, 90 -- corridors are CELL - WALL = 40 wide; the creature is 28 wide
Maze.CELLS = 27 -- cells per side of the whole map
Maze.GLADE_FIRST, Maze.GLADE_LAST = 9, 17 -- cells the Glade takes on each axis
Maze.MIDDLE = 13
Maze.ARENA = { x0 = 22, x1 = 24, z0 = 2, z1 = 4 } -- the Alpha's arena, north-east
Maze.EXIT_CELL = 4 -- the way out, on the south edge

local LOOPS = 0.12 -- passages opened beyond the ones needed to reach every cell, per cell: a chase has more than one way out
local KEEP = 0.6 -- share of the passages that a change tries to leave open
local CLEAR = 90 -- studs; nothing changes this close to a player or the creature

type Passage = { name: string, axis: string, i: number, j: number, a: number, b: number }
export type Plan = { [string]: boolean } -- the passages that are open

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

local passages: { Passage } = {}
local sides: { [number]: { Passage } } = {} -- of each cell
for i = 0, Maze.CELLS - 1 do
	for j = 0, Maze.CELLS - 1 do
		for axis, other in { X = { i - 1, j }, Z = { i, j - 1 } } do
			if Maze.inMaze(i, j) and Maze.inMaze(other[1], other[2]) then
				local passage = { name = `{axis}_{i}_{j}`, axis = axis, i = i, j = j, a = cell(i, j), b = cell(other[1], other[2]) }
				if passage.a ~= passage.b then
					table.insert(passages, passage)
				end
			end
		end
	end
end
table.sort(passages, function(p, q) -- the same seed always gives the same plan
	return p.name < q.name
end)
local cells = 0
for _, passage in passages do
	for _, at in { passage.a, passage.b } do
		if not sides[at] then
			sides[at] = {}
			cells += 1
		end
		table.insert(sides[at], passage)
	end
end
local OPEN = cells - 1 + math.floor(cells * LOOPS)

-- a new plan. With the plan before it, keeps that share of its passages, and everything that held says must stay as it is
function Maze.plan(rng: Random, before: Plan?, keep: number?, held: ((passage: Passage) -> boolean)?): Plan
	local plan: Plan = {}
	local open = 0
	local joined: { [number]: number } = {}
	local function root(at: number): number
		while joined[at] do
			at = joined[at]
		end
		return at
	end
	local function pass(passage: Passage)
		plan[passage.name] = true
		open += 1
		local a, b = root(passage.a), root(passage.b)
		if a ~= b then
			joined[a] = b
		end
	end

	-- joins all the cells. Passages that should stay open go first; held walls only open if a cell could not be reached without
	local order: { { passage: Passage, rank: number } } = {}
	local free: { [string]: boolean } = {}
	for _, passage in passages do
		local was = before ~= nil and before[passage.name] == true
		local isHeld = before ~= nil and held ~= nil and held(passage)
		local rank = rng:NextNumber()
		if was and isHeld then
			pass(passage)
			continue
		elseif isHeld then
			rank += 2
		elseif not (was and rng:NextNumber() < (keep or 0)) then
			rank += 1
		end
		free[passage.name] = not isHeld
		table.insert(order, { passage = passage, rank = rank })
	end
	table.sort(order, function(p, q)
		return p.rank < q.rank
	end)
	for _, entry in order do
		if root(entry.passage.a) ~= root(entry.passage.b) then
			pass(entry.passage)
		end
	end

	-- then the loops: first out of dead ends, and anywhere once there are none left
	for deadEnds = 1, 2 do
		for _, entry in order do
			local passage = entry.passage
			if open >= OPEN then
				break
			elseif plan[passage.name] or not free[passage.name] then
				continue
			end
			local dead = deadEnds == 2
			for _, at in { passage.a, passage.b } do
				local ways = 0
				for _, side in sides[at] do
					ways += if plan[side.name] then 1 else 0
				end
				dead = dead or ways == 1
			end
			if dead then
				pass(passage)
			end
		end
	end
	return plan
end

-- moves the walls into a new plan. keep: share of the passages left as they are; 0 makes another maze.
-- Safe at any time: nothing moves next to a player or the creature. Returns how many walls moved
function Maze.change(keep: number?): number
	local folder = workspace.Map.Maze
	local before: Plan = {}
	for _, passage in passages do
		before[passage.name] = folder:FindFirstChild("Wall" .. passage.name) == nil
	end

	local near: { Vector3 } = {}
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(near, player.Character:GetPivot().Position)
		end
	end
	local creature = workspace:FindFirstChild("Creature")
	if creature and creature:IsA("PVInstance") then
		table.insert(near, creature:GetPivot().Position)
	end
	local plan = Maze.plan(Random.new(), before, keep or KEEP, function(passage)
		local at = Maze.place(passage.axis, passage.i, passage.j).Position
		for _, position in near do
			if ((position - at) * Vector3.new(1, 0, 1)).Magnitude < CLEAR then
				return true
			end
		end
		return false
	end)

	local spare, gaps = {}, {}
	for _, passage in passages do
		if plan[passage.name] and not before[passage.name] then
			table.insert(spare, folder:FindFirstChild("Wall" .. passage.name) :: BasePart)
		elseif before[passage.name] and not plan[passage.name] then
			table.insert(gaps, passage)
		end
	end
	for index, passage in gaps do
		local wall = spare[index]
		wall.Name = "Wall" .. passage.name
		wall:PivotTo(Maze.place(passage.axis, passage.i, passage.j))
	end
	return #gaps
end

return Maze
