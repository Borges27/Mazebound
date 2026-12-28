-- Builds the blockout of the whole map in workspace.Map: the Glade, its four doors and the maze around it.
-- Run in Studio, in edit mode. Running it again replaces workspace.Map, so do not edit that model by hand.
-- North is -Z, east is +X, the ground is at Y = 0 and the Box is at the origin.
local SEED = 7
local CELL, WALL, HEIGHT = 56, 16, 90 -- corridors are CELL - WALL = 40 wide; the creature is 28 wide
local CELLS = 19 -- cells per side of the whole map
local GLADE_FIRST, GLADE_LAST = 5, 13 -- cells the Glade takes on each axis
local MIDDLE = 9
local ARENA = { x0 = 15, x1 = 17, z0 = 1, z1 = 3 } -- the Alpha's arena, north-east
local EXIT_CELL = 3 -- the way out, on the south edge
local LOOPS = 0.6 -- share of dead ends opened, so a chase has a way out

local rng = Random.new(SEED)
local V = Vector3.new
local half = CELL * (GLADE_LAST - GLADE_FIRST + 1) / 2 - WALL / 2 -- inner half size of the Glade

local old = workspace:FindFirstChild("Map")
if old then
	old:Destroy()
end
local map = Instance.new("Model")
map.Name = "Map"
local function group(name: string, parent: Instance): Model
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = parent
	return model
end

local CONCRETE, WOOD, GRASS, DIRT = Enum.Material.Concrete, Enum.Material.WoodPlanks, Enum.Material.Grass, Enum.Material.Ground
local GREY, BROWN = Color3.fromRGB(122, 122, 116), Color3.fromRGB(104, 80, 56)

local function shade(color: Color3, amount: number): Color3
	return color:Lerp(Color3.new(0, 0, 0), rng:NextNumber(0, amount))
end

local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, material: Enum.Material, color: Color3, class: string?): BasePart
	local p = Instance.new(class or "Part") :: BasePart
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Material = material
	p.Color = color
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- GROUND
local ground = group("Ground", map)
part(ground, "Glade", V(half * 2, 4, half * 2), CFrame.new(0, -2, 0), GRASS, Color3.fromRGB(96, 118, 62))
local edge = CELL * CELLS / 2 + 60
local strip = edge - half
for _, s in { -1, 1 } do
	part(ground, "Maze", V(edge * 2, 4, strip), CFrame.new(0, -2, s * (half + strip / 2)), CONCRETE, Color3.fromRGB(92, 92, 86))
	part(ground, "Maze", V(strip, 4, half * 2), CFrame.new(s * (half + strip / 2), -2, 0), CONCRETE, Color3.fromRGB(92, 92, 86))
end

-- MAZE. Every wall is its own part, named after its place in the grid, so any of them can move later.
-- walls.X[i][j] stands on the west side of cell (i, j); walls.Z[i][j] on its north side
local function inGlade(x: number, z: number): boolean
	return x >= GLADE_FIRST and x <= GLADE_LAST and z >= GLADE_FIRST and z <= GLADE_LAST
end
local function inArena(x: number, z: number): boolean
	return x >= ARENA.x0 and x <= ARENA.x1 and z >= ARENA.z0 and z <= ARENA.z1
end
local function inMaze(x: number, z: number): boolean
	return x >= 0 and x < CELLS and z >= 0 and z < CELLS and not inGlade(x, z)
end

local walls = { X = {}, Z = {} }
for i = 0, CELLS do
	walls.X[i], walls.Z[i] = {}, {}
	for j = 0, CELLS do
		walls.X[i][j] = j < CELLS and not (inGlade(i, j) and inGlade(i - 1, j)) and not (inArena(i, j) and inArena(i - 1, j))
		walls.Z[i][j] = i < CELLS and not (inGlade(i, j) and inGlade(i, j - 1)) and not (inArena(i, j) and inArena(i, j - 1))
	end
end
local DIRECTIONS = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
local function wallBetween(x: number, z: number, d: { number })
	if d[1] ~= 0 then
		return walls.X[math.max(x, x + d[1])], z
	end
	return walls.Z[x], math.max(z, z + d[2])
end

local visited = {}
local stack = { { 0, 0 } }
visited["0,0"] = true
while #stack > 0 do
	local cell = stack[#stack]
	local options = {}
	for _, d in DIRECTIONS do
		local x, z = cell[1] + d[1], cell[2] + d[2]
		if inMaze(x, z) and not visited[x .. "," .. z] then
			table.insert(options, d)
		end
	end
	if #options == 0 then
		table.remove(stack)
	else
		local d = options[rng:NextInteger(1, #options)]
		local row, index = wallBetween(cell[1], cell[2], d)
		row[index] = false
		local x, z = cell[1] + d[1], cell[2] + d[2]
		visited[x .. "," .. z] = true
		table.insert(stack, { x, z })
	end
end
for x = 0, CELLS - 1 do
	for z = 0, CELLS - 1 do
		if inMaze(x, z) then
			local closed = {}
			local count = 0
			for _, d in DIRECTIONS do
				local row, index = wallBetween(x, z, d)
				if row[index] then
					count += 1
					if inMaze(x + d[1], z + d[2]) then
						table.insert(closed, d)
					end
				end
			end
			if count == 3 and #closed > 0 and rng:NextNumber() < LOOPS then
				local row, index = wallBetween(x, z, closed[rng:NextInteger(1, #closed)])
				row[index] = false
			end
		end
	end
end
-- openings of the four doors and the exit
walls.Z[MIDDLE][GLADE_FIRST], walls.Z[MIDDLE][GLADE_LAST + 1] = false, false
walls.X[GLADE_FIRST][MIDDLE], walls.X[GLADE_LAST + 1][MIDDLE] = false, false
walls.Z[EXIT_CELL][CELLS] = false

local function corner(i: number): number
	return (i - CELLS / 2) * CELL
end
local function center(i: number): number
	return corner(i) + CELL / 2
end
local maze = group("Maze", map)
local span = CELL - WALL
for i = 0, CELLS do
	for j = 0, CELLS do
		if walls.X[i][j] then
			part(maze, `WallX_{i}_{j}`, V(WALL, HEIGHT, span), CFrame.new(corner(i), HEIGHT / 2, center(j)), CONCRETE, shade(GREY, 0.12))
		end
		if walls.Z[i][j] then
			part(maze, `WallZ_{i}_{j}`, V(span, HEIGHT, WALL), CFrame.new(center(i), HEIGHT / 2, corner(j)), CONCRETE, shade(GREY, 0.12))
		end
		local insideGlade = i > GLADE_FIRST and i <= GLADE_LAST and j > GLADE_FIRST and j <= GLADE_LAST
		local insideArena = i > ARENA.x0 and i <= ARENA.x1 and j > ARENA.z0 and j <= ARENA.z1
		if not insideGlade and not insideArena then
			part(maze, `Post_{i}_{j}`, V(WALL, HEIGHT, WALL), CFrame.new(corner(i), HEIGHT / 2, corner(j)), CONCRETE, shade(GREY, 0.12))
		end
	end
end

-- DOORS. Two leaves that slide into the wall. Each one keeps where it stands when open and when closed.
local doors = group("Doors", map)
local function door(name: string, frame: CFrame, open: boolean)
	local model = group(name, doors)
	for _, s in { -1, 1 } do
		local closedAt = frame * CFrame.new(s * span / 4, HEIGHT / 2 - 1, 0)
		local openAt = frame * CFrame.new(s * (span * 0.75 + 0.5), HEIGHT / 2 - 1, 0)
		local leaf = part(model, if s < 0 then "Left" else "Right", V(span / 2, HEIGHT - 2, WALL - 4), if open then openAt else closedAt, Enum.Material.CorrodedMetal, Color3.fromRGB(88, 80, 72))
		leaf:SetAttribute("Open", openAt)
		leaf:SetAttribute("Closed", closedAt)
	end
end
local wallAt = half + WALL / 2
local quarter = CFrame.Angles(0, math.pi / 2, 0)
door("NorthDoor", CFrame.new(0, 0, -wallAt), true)
door("SouthDoor", CFrame.new(0, 0, wallAt), true)
door("WestDoor", CFrame.new(-wallAt, 0, 0) * quarter, true)
door("EastDoor", CFrame.new(wallAt, 0, 0) * quarter, true)
door("ExitDoor", CFrame.new(center(EXIT_CELL), 0, corner(CELLS)), false)

-- the Glade side of its wall: tall blocks of uneven depth, width and height
local glade = group("Glade", map)
local blocks = group("WallBlocks", glade)
for side = 0, 3 do
	local frame = CFrame.Angles(0, side * math.pi / 2, 0) * CFrame.new(0, 0, -half)
	for _, s in { -1, 1 } do
		local at = span / 2 + 3
		while at < half - 6 do
			local width = math.min(rng:NextNumber(18, 34), half - at)
			local depth, tall = rng:NextNumber(1.5, 8), HEIGHT + rng:NextNumber(-9, 8)
			-- reaches into the wall behind it, so no two faces share a plane
			part(blocks, "Block", V(width, tall, depth + 3), frame * CFrame.new(s * (at + width / 2), tall / 2, (depth - 3) / 2), CONCRETE, shade(GREY, 0.18))
			at += width
		end
	end
end

-- PATHS, worn between the doors, the Box and the buildings
local paths = group("Paths", glade)
local function path(a: Vector3, b: Vector3, width: number, lift: number)
	part(paths, "Path", V(width, 0.4, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b) + V(0, lift - 0.2, 0), DIRT, Color3.fromRGB(112, 94, 68)).CanCollide = false
end
path(V(0, 0, -half), V(0, 0, half), 14, 0.08)
path(V(-half, 0, 0), V(half, 0, 0), 14, 0.1)
path(V(-8, 0, -8), V(-130, 0, -118), 9, 0.06)
path(V(8, 0, 8), V(118, 0, 100), 8, 0.05)
path(V(8, 0, -8), V(84, 0, -90), 8, 0.04)
path(V(-120, 0, 8), V(-150, 0, 150), 6, 0.07)

-- BUILDINGS. frame is the middle of the floor; the doorway looks along its LookVector
local function shell(parent: Instance, frame: CFrame, size: Vector3, doorWidth: number, material: Enum.Material, color: Color3)
	local w, h, d = size.X, size.Y, size.Z
	local doorHeight = math.min(h - 2, 9)
	local jamb = (w - doorWidth) / 2
	part(parent, "Floor", V(w, 0.5, d), frame * CFrame.new(0, 0.05, 0), material, shade(color, 0.3))
	part(parent, "Wall", V(w, h, 1), frame * CFrame.new(0, h / 2, d / 2 - 0.5), material, shade(color, 0.15))
	for _, s in { -1, 1 } do
		part(parent, "Wall", V(1, h, d - 2), frame * CFrame.new(s * (w / 2 - 0.5), h / 2, 0), material, shade(color, 0.15))
		part(parent, "Wall", V(jamb, h, 1), frame * CFrame.new(s * (w / 2 - jamb / 2), h / 2, -d / 2 + 0.5), material, shade(color, 0.15))
	end
	part(parent, "Lintel", V(doorWidth, h - doorHeight, 1), frame * CFrame.new(0, (h + doorHeight) / 2, -d / 2 + 0.5), material, color)
end
local function gable(parent: Instance, frame: CFrame, w: number, h: number, d: number, color: Color3)
	for s = 0, 1 do
		part(parent, "Roof", V(w, h, d / 2), frame * CFrame.Angles(0, s * math.pi, 0) * CFrame.new(0, h / 2, -d / 4), WOOD, shade(color, 0.2), "WedgePart")
	end
end
local function building(name: string, x: number, z: number, turn: number, size: Vector3, roof: number, doorWidth: number): (Model, CFrame)
	local model = group(name, glade)
	local frame = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(turn), 0)
	shell(model, frame, size, doorWidth, WOOD, BROWN)
	gable(model, frame * CFrame.new(0, size.Y, 0), size.X + 4, roof, size.Z + 5, Color3.fromRGB(82, 66, 48))
	return model, frame
end

-- the Box, where everyone arrives
local box = group("Box", glade)
part(box, "Platform", V(26, 0.6, 26), CFrame.new(0, 0.3, 0), Enum.Material.DiamondPlate, Color3.fromRGB(110, 110, 108))
for side = 0, 3 do
	part(box, "Rim", V(30, 1, 2), CFrame.Angles(0, side * math.pi / 2, 0) * CFrame.new(-1, 0.5, -14), Enum.Material.Metal, Color3.fromRGB(84, 80, 74))
end

-- Homestead: grew one room at a time, so its floors do not line up
local home, homeFrame = building("Homestead", -150, -152, -160, V(66, 15, 44), 0.5, 10)
part(home, "UpperFloor", V(54, 13, 38), homeFrame * CFrame.new(-4, 22, 1) * CFrame.Angles(0, math.rad(2), 0), WOOD, shade(BROWN, 0.2))
part(home, "TopFloor", V(30, 11, 32), homeFrame * CFrame.new(-11, 34, 2) * CFrame.Angles(0, math.rad(-4), 0), WOOD, shade(BROWN, 0.2))
gable(home, homeFrame * CFrame.new(-11, 39.5, 2) * CFrame.Angles(0, math.rad(-4), 0), 34, 14, 36, Color3.fromRGB(82, 66, 48))
gable(home, homeFrame * CFrame.new(14, 28.5, 1) * CFrame.Angles(0, math.rad(2), 0), 20, 9, 40, Color3.fromRGB(82, 66, 48))

-- the Slammer: a small cell with a barred front
local slammer = group("Slammer", glade)
local cell = CFrame.new(-84, 0, -168) * CFrame.Angles(0, math.rad(190), 0)
shell(slammer, cell, V(18, 11, 14), 8, CONCRETE, GREY)
part(slammer, "Roof", V(20, 1, 16), cell * CFrame.new(0, 11.5, 0), WOOD, BROWN)
for i = -3, 3 do
	part(slammer, "Bar", V(0.5, 9, 0.5), cell * CFrame.new(i * 1.15, 4.5, -6.5), Enum.Material.Metal, Color3.fromRGB(60, 58, 56))
end

local infirmary, ward = building("Infirmary", -198, -78, -95, V(46, 12, 28), 9, 8)
local quarantine = group("Quarantine", infirmary)
shell(quarantine, ward * CFrame.new(34, 0, 3), V(20, 11, 20), 6, WOOD, BROWN)
part(quarantine, "Roof", V(22, 1, 23), ward * CFrame.new(34, 11.5, 3) * CFrame.Angles(0, 0, math.rad(-4)), WOOD, Color3.fromRGB(82, 66, 48))

local kitchen, stove = building("Kitchen", -112, -64, -172, V(40, 12, 24), 8, 12)
part(kitchen, "Chimney", V(5, 24, 5), stove * CFrame.new(15, 12, 9), Enum.Material.Cobblestone, Color3.fromRGB(104, 100, 94))
for i = -1, 1 do
	local at = stove * CFrame.new(i * 15, 0, -25 + math.abs(i) * 2) * CFrame.Angles(0, math.rad(i * 7), 0)
	part(kitchen, "Table", V(5, 0.6, 14), at * CFrame.new(0, 3, 0), WOOD, BROWN)
	for _, s in { -1, 1 } do
		part(kitchen, "Bench", V(1.8, 1.8, 13), at * CFrame.new(s * 4.2, 0.9, 0), WOOD, BROWN)
	end
end

building("Workshop", 142, -46, 184, V(42, 13, 26), 8, 14)
building("Storage", 128, 42, 3, V(38, 13, 24), 8, 10)
building("Barn", 204, 128, 92, V(54, 15, 32), 13, 14)

-- Map Room: concrete, no windows, one heavy door
local mapRoom = group("MapRoom", glade)
local mapFrame = CFrame.new(48, 0, 158) * CFrame.Angles(0, math.rad(8), 0)
shell(mapRoom, mapFrame, V(40, 13, 28), 7, CONCRETE, GREY)
part(mapRoom, "Roof", V(42, 2, 30), mapFrame * CFrame.new(0, 14, 0), CONCRETE, shade(GREY, 0.2))

-- Lookout: the only place that sees over the buildings
local lookout = group("Lookout", glade)
local tower = CFrame.new(-44, 0, -34) * CFrame.Angles(0, math.rad(12), 0)
for _, x in { -1, 1 } do
	for _, z in { -1, 1 } do
		local foot, top = tower * V(x * 8, 0, z * 8), tower * V(x * 5.5, 46, z * 5.5)
		part(lookout, "Leg", V(1.4, 1.4, (top - foot).Magnitude), CFrame.lookAt((foot + top) / 2, top), Enum.Material.Wood, BROWN)
	end
end
part(lookout, "Deck", V(16, 1, 16), tower * CFrame.new(0, 46.5, 0), WOOD, BROWN)
for side = 1, 3 do -- the north side stays open for the ladder
	part(lookout, "Rail", V(16, 0.6, 0.6), tower * CFrame.Angles(0, side * math.pi / 2, 0) * CFrame.new(0, 50, -7.7), Enum.Material.Wood, BROWN)
end
part(lookout, "Ladder", V(2, 48, 2), tower * CFrame.new(0, 24, -9), Enum.Material.Wood, BROWN, "TrussPart")

-- Gardens: beds that run different ways
local gardens = group("Gardens", glade)
for _, bed in { { 112, -196, 0 }, { 176, -190, 90 }, { 108, -128, 90 }, { 178, -122, 0 } } do
	local frame = CFrame.new(bed[1], 0, bed[2]) * CFrame.Angles(0, math.rad(bed[3]), 0)
	for row = -4, 4 do
		if rng:NextNumber() > 0.08 then
			local length = rng:NextNumber(40, 50)
			part(gardens, "Row", V(3.4, 0.9, length), frame * CFrame.new(row * 5.6, 0.45, 0), DIRT, Color3.fromRGB(84, 62, 42))
			part(gardens, "Crop", V(1.8, rng:NextNumber(1, 3.6), length - 3), frame * CFrame.new(row * 5.6, 1.6, 0), GRASS, shade(Color3.fromRGB(104, 124, 52), 0.3)).CanCollide = false
		end
	end
end

local pens = group("AnimalPens", glade)
local function pen(x: number, z: number, w: number, d: number)
	local gap = 9 -- opening on the west side, towards the Box
	local corners = { V(x - w / 2, 0, z - gap / 2), V(x - w / 2, 0, z - d / 2), V(x + w / 2, 0, z - d / 2), V(x + w / 2, 0, z + d / 2), V(x - w / 2, 0, z + d / 2), V(x - w / 2, 0, z + gap / 2) }
	part(pens, "Mud", V(w, 0.4, d), CFrame.new(x, -0.12, z), Enum.Material.Mud, Color3.fromRGB(98, 80, 58))
	for i = 1, #corners - 1 do
		local a, b = corners[i], corners[i + 1]
		for _, y in { 1.8, 3.8 } do
			part(pens, "Rail", V(0.5, 0.6, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b) + V(0, y, 0), Enum.Material.Wood, BROWN)
		end
		local count = math.ceil((b - a).Magnitude / 9)
		for k = 0, count do
			part(pens, "Post", V(0.9, 5, 0.9), CFrame.new(a:Lerp(b, k / count) + V(0, 2.5, 0)), Enum.Material.Wood, BROWN)
		end
	end
end
pen(146, 98, 66, 48)
pen(146, 160, 66, 58)

local council = group("Council", glade)
part(council, "FirePit", V(1, 9, 9), CFrame.new(-62, 0.5, 40) * CFrame.Angles(0, 0, math.pi / 2), Enum.Material.Cobblestone, Color3.fromRGB(80, 76, 72)).Shape = Enum.PartType.Cylinder
for i = 0, 6 do
	local at = CFrame.new(-62, 0, 40) * CFrame.Angles(0, math.rad(i * 45 + rng:NextNumber(-6, 6)), 0) * CFrame.new(0, 1, -15)
	part(council, "Log", V(rng:NextNumber(7, 10), 2, 2), at, Enum.Material.Wood, shade(BROWN, 0.3)).Shape = Enum.PartType.Cylinder
end

-- Deadheads: the wood in the south-west corner, with the graves in a clearing
local wood = group("Deadheads", glade)
local GRAVES = V(-168, 0, 172)
for i = 1, 11 do
	local at = GRAVES + V((i % 4) * 9 - 14 + rng:NextNumber(-1, 1), 0, math.floor(i / 4) * 12 - 12 + rng:NextNumber(-1, 1))
	part(wood, "Grave", V(3, 0.8, 7), CFrame.new(at + V(0, 0.4, 0)) * CFrame.Angles(0, math.rad(rng:NextNumber(-8, 8)), 0), DIRT, Color3.fromRGB(88, 70, 50))
	part(wood, "Marker", V(1.8, 3.4, 0.4), CFrame.new(at + V(0, 1.7, -3.6)) * CFrame.Angles(math.rad(rng:NextNumber(-9, 9)), 0, math.rad(rng:NextNumber(-9, 9))), Enum.Material.Wood, BROWN)
end
local trees = {}
for _ = 1, 4000 do
	if #trees >= 110 then
		break
	end
	local at = V(rng:NextNumber(-half + 14, -30), 0, rng:NextNumber(26, half - 14))
	local clear = (at - GRAVES).Magnitude > 32
		and (at - V(-62, 0, 40)).Magnitude > 34 -- the Council
		and at.Z - at.X > 150 -- the wood's edge runs diagonally towards the middle
		and math.abs(at.X + 120 + (at.Z - 8) * 30 / 142) > 7 -- the path to the graves
	for _, other in trees do
		clear = clear and (at - other).Magnitude > 11
	end
	if clear then
		table.insert(trees, at)
		local tall = rng:NextNumber(20, 40)
		part(wood, "Trunk", V(tall, tall / 14, tall / 14), CFrame.new(at + V(0, tall / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2 + math.rad(rng:NextNumber(-4, 4))), Enum.Material.Wood, shade(BROWN, 0.35)).Shape = Enum.PartType.Cylinder
		for k = 0, 1 do
			local crown = part(wood, "Crown", Vector3.one * tall * rng:NextNumber(0.38, 0.52), CFrame.new(at + V(rng:NextNumber(-3, 3), tall * (0.8 + k * 0.22), rng:NextNumber(-3, 3))), GRASS, shade(Color3.fromRGB(70, 92, 44), 0.35))
			crown.Shape = Enum.PartType.Ball
			crown.CanCollide = false
		end
	end
end

map.Parent = workspace
return `{#map:GetDescendants()} instances, {#trees} trees, Glade {half * 2} studs, map {CELL * CELLS} studs`
