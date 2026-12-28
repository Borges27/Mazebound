-- Builds the blockout of the whole map: the Glade, its four doors and the maze around it in workspace.Map, and the ground
-- of the Glade in Terrain. Run in Studio, in edit mode. Running it again replaces both, so do not edit them by hand.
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

-- WALL AND DOOR FINISH. Images made by ../src and uploaded to the group that owns the game. Without its id an image is left out
local IMAGES = {
	concrete_color = "94774991636857",
	concrete_normal = "97800786327093",
	concrete_roughness = "96979499424797",
	steel_color = "116392367936079",
	steel_normal = "134600549587487",
	steel_roughness = "84617813597897",
	steel_metalness = "98342502952023",
	face_a = "89782866112593",
	face_b = "128307908937217",
	face_c = "123514314821688",
	post_a = "97700734474499",
	ivy_hang = "95053440961427",
	ivy_climb = "96473349781972",
	ivy_clump = "113688670317940",
	bark_color = "92335666279521",
	bark_normal = "100083933927496",
	boards_color = "99759686675690",
	boards_normal = "80584794168503",
	roof_color = "121624507627758",
	leaves = "78700465324611",
}
local ageing = Random.new(SEED + 1) -- its own numbers, so the finish never moves the layout
local MaterialService = game:GetService("MaterialService")
local function image(name: string): string
	return if IMAGES[name] == "" then "" else `rbxassetid://{IMAGES[name]}`
end
local function variant(name: string, base: Enum.Material, source: string, studs: number)
	if IMAGES[source .. "_color"] == "" then
		return
	end
	local v = MaterialService:FindFirstChild(name) or Instance.new("MaterialVariant")
	v.Name = name
	v.BaseMaterial = base
	v.StudsPerTile = studs
	v.MaterialPattern = Enum.MaterialPattern.Organic
	v.ColorMap = image(source .. "_color")
	v.NormalMap = image(source .. "_normal")
	v.RoughnessMap = image(source .. "_roughness")
	if source == "steel" then
		v.MetalnessMap = image("steel_metalness")
	end
	v.Parent = MaterialService
end
variant("MazeConcrete", CONCRETE, "concrete", 24)
variant("MazeSteel", Enum.Material.CorrodedMetal, "steel", 14)

local function finish(p: BasePart, name: string): BasePart
	if MaterialService:FindFirstChild(name) then
		p.MaterialVariant = name
		local light = ageing:NextNumber(0.86, 1) -- the texture has the colour; this only sets one cast slab off from the next
		p.Color = Color3.new(light, light, light * ageing:NextNumber(0.96, 1))
	end
	return p
end
local function decal(p: BasePart, face: Enum.NormalId, name: string, tint: Color3?)
	if IMAGES[name] ~= "" then
		local d = Instance.new("Decal")
		d.Face = face
		d.Texture = image(name)
		d.Color3 = tint or Color3.new(1, 1, 1)
		d.Parent = p
	end
end
-- joints, holes, water runs and moss over a whole face
local FACES = { "face_a", "face_b", "face_c" }
local function age(p: BasePart, face: Enum.NormalId)
	decal(p, face, FACES[ageing:NextInteger(1, 3)])
end

-- one card of leaves. frame is on the wall and looks out of it. Cards are children of the wall, so PivotTo on the wall takes them along
local CARDS = { ivy_hang = Vector3.new(20, 32, 0.05), ivy_climb = Vector3.new(20, 32, 0.05), ivy_clump = Vector3.new(14, 14, 0.05) }
local function card(wall: BasePart, frame: CFrame, name: string, scale: number, off: number)
	local size = CARDS[name] * Vector3.new(scale, scale, 1)
	local lean = CFrame.Angles(math.rad(ageing:NextNumber(0, 1.2)), 0, if name == "ivy_clump" then ageing:NextNumber(-0.5, 0.5) else 0)
	local at = frame * CFrame.new(0, 0, -off)
	if name == "ivy_hang" then -- held at the top, loose at the bottom
		at *= CFrame.new(0, 0.6, 0) * lean * CFrame.new(0, -size.Y / 2, 0)
	elseif name == "ivy_climb" then
		at *= CFrame.new(0, size.Y / 2 - 0.6, 0)
	else
		at *= lean
	end
	local leaves = part(wall, "Ivy", size, at, Enum.Material.Fabric, Color3.new(1, 1, 1)) -- a smooth material mirrors the sky at a low angle
	leaves.Transparency = 1
	leaves.CanCollide, leaves.CanTouch, leaves.CanQuery, leaves.CastShadow = false, false, false, false
	local dark = ageing:NextNumber(0.5, 0.72)
	decal(leaves, Enum.NormalId.Front, name, Color3.new(dark * ageing:NextNumber(0.9, 1.05), dark, dark * 0.8))
end
-- frame: the foot of the face, in its middle, looking out. lush 0-1: how much of it the ivy has taken
local function ivy(wall: BasePart, frame: CFrame, width: number, height: number, lush: number)
	if IMAGES.ivy_hang == "" then
		return
	end
	local function across(size: number): number -- keeps the card on its wall
		local room = math.max(0, (width - size) / 2)
		return ageing:NextNumber(-room, room)
	end
	local widest = width / 20
	local place = frame.Position
	local wild = lush + math.noise(place.X / 130, place.Z / 130, SEED + 9) * 0.7 -- whole stretches overgrown, others bare
	if ageing:NextNumber() < wild then
		local scale = math.min(widest, ageing:NextNumber(0.9, 1.7))
		local x = across(20 * scale)
		card(wall, frame * CFrame.new(x, height, 0), "ivy_hang", scale, 0.5)
		card(wall, frame * CFrame.new(x + ageing:NextNumber(-3, 3), height, 0), "ivy_hang", scale * ageing:NextNumber(0.5, 0.75), 1.1)
		card(wall, frame * CFrame.new(x + ageing:NextNumber(-4, 4), height - 1, 0), "ivy_clump", ageing:NextNumber(0.7, 1), 0.85) -- breaks the straight top
	end
	if ageing:NextNumber() < wild * 0.8 then
		local scale = math.min(widest, ageing:NextNumber(0.7, 1.6))
		local x = across(20 * scale)
		card(wall, frame * CFrame.new(x, 0, 0), "ivy_climb", scale, 0.45)
		card(wall, frame * CFrame.new(x + ageing:NextNumber(-3, 3), 0, 0), "ivy_climb", scale * ageing:NextNumber(0.45, 0.7), 1)
	end
	if ageing:NextNumber() < wild * 0.5 then -- seeds that took in a joint
		card(wall, frame * CFrame.new(across(12), ageing:NextInteger(1, 4) * 15, 0), "ivy_clump", ageing:NextNumber(0.4, 0.9), 0.4)
	end
end

-- GROUND
local ground = group("Ground", map)
local edge = CELL * CELLS / 2 + 60
local strip = edge - half
for _, s in { -1, 1 } do
	for _, floor in {
		part(ground, "Maze", V(edge * 2, 4, strip), CFrame.new(0, -2, s * (half + strip / 2)), CONCRETE, Color3.fromRGB(92, 92, 86)),
		part(ground, "Maze", V(strip, 4, half * 2), CFrame.new(s * (half + strip / 2), -2, 0), CONCRETE, Color3.fromRGB(92, 92, 86)),
	} do
		if finish(floor, "MazeConcrete").MaterialVariant ~= "" then
			floor.Color = Color3.fromRGB(178, 174, 160) -- darker than the walls: dust and earth stay on it
		end
	end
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
-- ages the face of a wall that looks into cell (x, z). The Glade side is behind the wall blocks, the outside is never seen
local function dress(wall: BasePart, x: number, z: number, out: Vector3, face: Enum.NormalId)
	if inMaze(x, z) then
		age(wall, face)
		local foot = wall.Position + out * WALL / 2 - V(0, HEIGHT / 2, 0)
		ivy(wall, CFrame.lookAlong(foot, out), span, HEIGHT, 0.5)
	end
end
local function wallAt(axis: { { boolean } }, i: number, j: number): boolean
	return axis[i] ~= nil and axis[i][j] == true
end
for i = 0, CELLS do
	for j = 0, CELLS do
		if walls.X[i][j] then
			local wall = finish(part(maze, `WallX_{i}_{j}`, V(WALL, HEIGHT, span), CFrame.new(corner(i), HEIGHT / 2, center(j)), CONCRETE, shade(GREY, 0.12)), "MazeConcrete")
			dress(wall, i - 1, j, V(-1, 0, 0), Enum.NormalId.Left)
			dress(wall, i, j, V(1, 0, 0), Enum.NormalId.Right)
		end
		if walls.Z[i][j] then
			local wall = finish(part(maze, `WallZ_{i}_{j}`, V(span, HEIGHT, WALL), CFrame.new(center(i), HEIGHT / 2, corner(j)), CONCRETE, shade(GREY, 0.12)), "MazeConcrete")
			dress(wall, i, j - 1, V(0, 0, -1), Enum.NormalId.Front)
			dress(wall, i, j, V(0, 0, 1), Enum.NormalId.Back)
		end
		local insideGlade = i > GLADE_FIRST and i <= GLADE_LAST and j > GLADE_FIRST and j <= GLADE_LAST
		local insideArena = i > ARENA.x0 and i <= ARENA.x1 and j > ARENA.z0 and j <= ARENA.z1
		if not insideGlade and not insideArena then
			local post = finish(part(maze, `Post_{i}_{j}`, V(WALL, HEIGHT, WALL), CFrame.new(corner(i), HEIGHT / 2, corner(j)), CONCRETE, shade(GREY, 0.12)), "MazeConcrete")
			if i < CELLS and not wallAt(walls.Z, i, j) then
				decal(post, Enum.NormalId.Right, "post_a")
			end
			if i > 0 and not wallAt(walls.Z, i - 1, j) then
				decal(post, Enum.NormalId.Left, "post_a")
			end
			if j < CELLS and not wallAt(walls.X, i, j) then
				decal(post, Enum.NormalId.Back, "post_a")
			end
			if j > 0 and not wallAt(walls.X, i, j - 1) then
				decal(post, Enum.NormalId.Front, "post_a")
			end
		end
	end
end

-- DOORS. Two concrete leaves in steel frames that slide into the wall. The steel is a child of its leaf: move a leaf with
-- PivotTo and it all goes along. Each leaf keeps where it stands when open and when closed.
local doors = group("Doors", map)
local STEEL, IRON = Enum.Material.CorrodedMetal, Color3.fromRGB(88, 80, 72)
local LEAF = V(span / 2, HEIGHT - 2, WALL - 4)
local function door(name: string, frame: CFrame, open: boolean)
	local model = group(name, doors)
	for _, s in { -1, 1 } do
		local closedAt = frame * CFrame.new(s * span / 4, HEIGHT / 2 - 1, 0)
		local openAt = frame * CFrame.new(s * span * 0.75, HEIGHT / 2 - 1, 0) -- its edge ends level with the wall: the creature needs the whole width
		local at = if open then openAt else closedAt
		local leaf = finish(part(model, if s < 0 then "Left" else "Right", LEAF, at, CONCRETE, GREY), "MazeConcrete")
		leaf:SetAttribute("Open", openAt)
		leaf:SetAttribute("Closed", closedAt)
		local function steel(kind: string, size: Vector3, offset: CFrame): BasePart
			local p = finish(part(leaf, kind, size, at * offset, STEEL, IRON), "MazeSteel")
			p.CanCollide = false -- the leaf behind it is solid. Solid steel would leave the creature no way through the gateway
			return p
		end
		-- the edge that meets the other leaf, and the bolts that go into it, at other heights on each leaf
		steel("Edge", V(1.2, LEAF.Y, LEAF.Z + 1), CFrame.new(-s * (LEAF.X / 2 - 0.5), 0, 0))
		for k = -2, 2 do
			local bolt = steel("Bolt", V(6, 3, 3), CFrame.new(-s * (LEAF.X / 2 - 2.5), k * 16 + s * 3, 0))
			bolt.Shape = Enum.PartType.Cylinder
		end
		for _, side in { -1, 1 } do
			for k = -3, 3 do
				steel("Rib", V(LEAF.X - 1.2, if math.abs(k) == 3 then 3 else 1.8, 1), CFrame.new(s * 0.6, k * (LEAF.Y / 2 - 1.5) / 3, side * (LEAF.Z / 2 + 0.4)))
			end
		end
	end
	-- the rail the leaves run on
	finish(part(model, "Rail", V(span, 0.3, 3), frame * CFrame.new(0, -0.1, 0), STEEL, IRON), "MazeSteel").CanCollide = false
end
local gateway = half + WALL / 2
local quarter = CFrame.Angles(0, math.pi / 2, 0)
door("NorthDoor", CFrame.new(0, 0, -gateway), true)
door("SouthDoor", CFrame.new(0, 0, gateway), true)
door("WestDoor", CFrame.new(-gateway, 0, 0) * quarter, true)
door("EastDoor", CFrame.new(gateway, 0, 0) * quarter, true)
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
			local block = finish(part(blocks, "Block", V(width, tall, depth + 3), frame * CFrame.new(s * (at + width / 2), tall / 2, (depth - 3) / 2), CONCRETE, shade(GREY, 0.18)), "MazeConcrete")
			age(block, Enum.NormalId.Back)
			local gate = at < span / 2 + 4 -- the ivy is thickest on both sides of the doors
			ivy(block, frame * CFrame.new(s * (at + width / 2), 0, depth) * CFrame.Angles(0, math.pi, 0), width, tall, if gate then 1.4 else 0.8)
			at += width
		end
	end
end

-- PATHS, worn between the doors, the Box and the buildings: from, to, width. Painted on the terrain
local PATHS = {
	{ V(0, 0, -half), V(0, 0, half), 14 },
	{ V(-half, 0, 0), V(half, 0, 0), 14 },
	{ V(-8, 0, -8), V(-141, 0, -127), 10 },
	{ V(8, 0, 8), V(118, 0, 100), 9 },
	{ V(8, 0, -8), V(84, 0, -90), 9 },
	{ V(-120, 0, 8), V(-150, 0, 150), 8 },
}
local function pathDistance(x: number, z: number): number -- to the edge of the nearest path; negative on it
	local nearest = math.huge
	for _, p in PATHS do
		local along = p[2] - p[1]
		local from = V(x, 0, z) - p[1]
		local t = math.clamp(from:Dot(along) / along:Dot(along), 0, 1)
		nearest = math.min(nearest, (from - along * t).Magnitude - p[3] / 2)
	end
	return nearest
end

-- MODELS made in Blender by ../src. Each mesh: its id, its image, its size and where its centre is
type Shape = { id: string, look: string, size: Vector3, centre: Vector3 }
local SHAPES: { [string]: Shape } = {
	TreeA_Wood = { id = "136679100496676", look = "bark", size = V(16.345, 33.4343, 17.9682), centre = V(-2.8697, 15.2172, 0.9647) },
	TreeA_Leaves = { id = "140664924717955", look = "leaves", size = V(27.4665, 27.4646, 27.7179), centre = V(-3.1152, 25.6637, -0.2601) },
	TreeB_Wood = { id = "133270944588944", look = "bark", size = V(14.9751, 36.7771, 15.3969), centre = V(-2.7646, 16.8886, 2.1451) },
	TreeB_Leaves = { id = "76175714289853", look = "leaves", size = V(27.8649, 29.9543, 29.585), centre = V(-3.1407, 25.4829, 2.2854) },
	TreeC_Wood = { id = "102222617170018", look = "bark", size = V(19.0721, 33.5342, 16.5937), centre = V(4.9909, 15.2671, -3.894) },
	TreeC_Leaves = { id = "119309456042967", look = "leaves", size = V(31.6623, 29.7185, 29.4015), centre = V(5.5662, 24.4059, -2.8412) },
	Fruit_Wood = { id = "140515648130260", look = "bark", size = V(7.7721, 16.0951, 9.014), centre = V(0.1889, 6.5476, 1.0212) },
	Fruit_Leaves = { id = "131724576619434", look = "leaves", size = V(14.5612, 14.4525, 16.0798), centre = V(0.6325, 10.6305, 1.0937) },
	Old_Wood = { id = "105199583460629", look = "bark", size = V(37.0475, 68.6258, 41.0008), centre = V(1.4383, 32.8129, -5.1145) },
	Old_Leaves = { id = "91931759837422", look = "leaves", size = V(54.3365, 61.2753, 58.3219), centre = V(0.7869, 44.4968, -6.5829) },
	Bush_Leaves = { id = "140374615479604", look = "leaves", size = V(7.2687, 3.9271, 7.193), centre = V(0.1273, 0.5455, 0.4323) },
	Home_Logs = { id = "88639038558517", look = "bark", size = V(73.7839, 45.7889, 59.5964), centre = V(2.1062, 21.8462, -5.0035) },
	Home_Walls = { id = "111672737532366", look = "boards", size = V(74.0686, 55.7158, 51.6598), centre = V(-0.019, 27.6556, 0.0642) },
	Home_Floors = { id = "140393648344752", look = "boards", size = V(73.4502, 15.1176, 58.2316), centre = V(2.7487, 7.5328, -5.4608) },
	Home_Roofs = { id = "119679402408467", look = "roof", size = V(56.1425, 47.4189, 59.9637), centre = V(-5.9789, 33.212, -6.7077) },
	Home_Poles = { id = "75594055855323", look = "boards", size = V(75.6517, 56.0406, 60.4476), centre = V(1.3219, 27.6177, -4.8477) },
	Home_Inside = { id = "71016815214338", look = "boards", size = V(63.8393, 22.8412, 39.4314), centre = V(0.0001, 11.5823, 1.1991) },
}
local LOOKS = {
	bark = { color = "bark_color", normal = "bark_normal" },
	boards = { color = "boards_color", normal = "boards_normal" },
	roof = { color = "roof_color", normal = "boards_normal", tints = { Color3.fromRGB(178, 172, 160) } },
	leaves = { color = "leaves", leafy = true, tints = { Color3.fromRGB(168, 174, 150), Color3.fromRGB(144, 160, 128), Color3.fromRGB(176, 166, 126) } },
}
local AssetService = game:GetService("AssetService")
local templates: { [string]: MeshPart } = {}
local function mesh(parent: Instance, name: string, cf: CFrame, scale: Vector3, tint: number?): MeshPart
	local shape = SHAPES[name]
	local key = name .. (tint or 1)
	if not templates[key] then
		local look = LOOKS[shape.look]
		local new = AssetService:CreateMeshPartAsync(Content.fromUri(`rbxassetid://{shape.id}`), {
			CollisionFidelity = Enum.CollisionFidelity.Box,
			RenderFidelity = if look.leafy then Enum.RenderFidelity.Precise else Enum.RenderFidelity.Automatic, -- simplified leaf cards leave holes
		})
		new.Name = name
		new.Anchored, new.CanCollide, new.CanQuery, new.CanTouch = true, false, false, false
		new.Material = if look.leafy then Enum.Material.Fabric else Enum.Material.Wood
		local skin = Instance.new("SurfaceAppearance")
		skin.ColorMap = image(look.color)
		skin.RoughnessMap = image("concrete_roughness") -- matt all over; without a map leaves and wood mirror the sky
		if look.normal then
			skin.NormalMap = image(look.normal)
		end
		if look.leafy then
			skin.AlphaMode = Enum.AlphaMode.Transparency
		end
		if look.tints then
			skin.Color = look.tints[tint or 1]
		end
		skin.Parent = new
		templates[key] = new
	end
	local p = templates[key]:Clone()
	p.Size = shape.size * scale
	p.CFrame = cf * CFrame.new(shape.centre * scale) * CFrame.Angles(0, math.pi, 0) -- Roblox turns a glTF mesh to face the other way
	p.Parent = parent
	return p
end

-- BUILDINGS. frame is the middle of the floor; the doorway looks along its LookVector
local function shell(parent: Instance, frame: CFrame, size: Vector3, doorWidth: number, material: Enum.Material, color: Color3, windows: boolean?)
	local w, h, d = size.X, size.Y, size.Z
	local doorHeight = math.min(h - 2, 9)
	local jamb = (w - doorWidth) / 2
	part(parent, "Floor", V(w, 0.5, d), frame * CFrame.new(0, 0.05, 0), material, shade(color, 0.3))
	part(parent, "Wall", V(w, h, 1), frame * CFrame.new(0, h / 2, d / 2 - 0.5), material, shade(color, 0.15))
	for _, s in { -1, 1 } do
		local side = frame * CFrame.new(s * (w / 2 - 0.5), 0, 0)
		if windows then -- one opening in the middle of each side wall
			local sill, head, open = 3.5, 7.5, 6
			local length = (d - 2 - open) / 2
			part(parent, "Wall", V(1, sill, open), side * CFrame.new(0, sill / 2, 0), material, shade(color, 0.15))
			part(parent, "Wall", V(1, h - head, open), side * CFrame.new(0, (h + head) / 2, 0), material, shade(color, 0.15))
			for _, e in { -1, 1 } do
				part(parent, "Wall", V(1, h, length), side * CFrame.new(0, h / 2, e * (open + length) / 2), material, shade(color, 0.15))
			end
		else
			part(parent, "Wall", V(1, h, d - 2), side * CFrame.new(0, h / 2, 0), material, shade(color, 0.15))
		end
		part(parent, "Wall", V(jamb, h, 1), frame * CFrame.new(s * (w / 2 - jamb / 2), h / 2, -d / 2 + 0.5), material, shade(color, 0.15))
	end
	part(parent, "Lintel", V(doorWidth, h - doorHeight, 1), frame * CFrame.new(0, (h + doorHeight) / 2, -d / 2 + 0.5), material, color)
end
local function gable(parent: Instance, frame: CFrame, w: number, h: number, d: number, color: Color3)
	for s = 0, 1 do
		part(parent, "Roof", V(w, h, d / 2), frame * CFrame.Angles(0, s * math.pi, 0) * CFrame.new(0, h / 2, -d / 4), WOOD, shade(color, 0.2), "WedgePart")
	end
end
-- LIGHTS for the night. Client/Daylight lights and dims whatever has the tag NightLight; Glow is the full brightness
local FLAME = Color3.fromRGB(255, 160, 84)
local function glow(parent: BasePart, range: number, brightness: number, shadows: boolean)
	local light = Instance.new("PointLight")
	light.Range, light.Brightness, light.Color, light.Shadows = range, brightness, FLAME, shadows
	light:SetAttribute("Glow", brightness)
	light.Enabled = false
	light.Parent = parent
	parent:AddTag("NightLight")
end
local function lantern(parent: Instance, hook: CFrame, drop: number) -- an oil lamp on a rope, hung from hook
	local at = hook * CFrame.new(0, -drop, 0)
	local iron = Color3.fromRGB(52, 48, 44)
	local glass = part(parent, "LanternGlass", V(0.75, 1, 0.75), at, Enum.Material.Glass, Color3.fromRGB(176, 122, 62))
	glass:SetAttribute("Glass", true)
	glow(glass, 34, 1.5, true)
	local pieces = {
		glass,
		part(parent, "LanternCap", V(1.05, 0.3, 1.05), at * CFrame.new(0, 0.65, 0), Enum.Material.Metal, iron),
		part(parent, "LanternBase", V(1.05, 0.25, 1.05), at * CFrame.new(0, -0.62, 0), Enum.Material.Metal, iron),
		part(parent, "LanternRope", V(0.12, drop - 0.7, 0.12), at * CFrame.new(0, 0.7 + (drop - 0.7) / 2, 0), Enum.Material.Fabric, Color3.fromRGB(120, 102, 74)),
	}
	for _, p in pieces do
		p.CanCollide, p.CastShadow = false, false
	end
end

local function building(name: string, x: number, z: number, turn: number, size: Vector3, roof: number, doorWidth: number): (Model, CFrame)
	local model = group(name, glade)
	local frame = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(turn), 0)
	shell(model, frame, size, doorWidth, WOOD, BROWN, true)
	gable(model, frame * CFrame.new(0, size.Y, 0), size.X + 4, roof, size.Z + 5, Color3.fromRGB(82, 66, 48))
	lantern(model, frame * CFrame.new(0, size.Y, 0), 2.6)
	return model, frame
end

-- the Box, where everyone arrives
local box = group("Box", glade)
part(box, "Platform", V(26, 0.6, 26), CFrame.new(0, 0.3, 0), Enum.Material.DiamondPlate, Color3.fromRGB(110, 110, 108))
for _, s in { -1, 1 } do
	part(box, "Rim", V(30, 1, 2), CFrame.new(0, 0.5, s * 14), Enum.Material.Metal, Color3.fromRGB(84, 80, 74))
	part(box, "Rim", V(2, 1, 26), CFrame.new(s * 14, 0.5, 0), Enum.Material.Metal, Color3.fromRGB(84, 80, 74))
end

-- Homestead: grew one floor at a time, so its floors do not line up. Two floors to live in, under a crooked loft.
-- The boxes are what you bump into; they cannot be seen, the model is laid over them
-- HOMESTEAD BOXES, written by ../src/homestead.py: name, position, size, orientation
local HOME_BOXES = {
	{ "Wall", 29.75, 7, -21.25, 6.5, 14, 1.5, -0, 180, 0 },
	{ "Wall", 24, 1.8, -21.25, 5, 3.6, 1.5, -0, 180, 0 },
	{ "Wall", 24, 11.1, -21.25, 5, 5.8, 1.5, -0, 180, 0 },
	{ "Wall", 19.25, 7, -21.25, 4.5, 14, 1.5, -0, 180, 0 },
	{ "Wall", 14.5, 1.8, -21.25, 5, 3.6, 1.5, -0, 180, 0 },
	{ "Wall", 14.5, 11.1, -21.25, 5, 5.8, 1.5, -0, 180, 0 },
	{ "Wall", 8.5, 7, -21.25, 7, 14, 1.5, -0, 180, 0 },
	{ "Wall", 0, 11.5, -21.25, 10, 5, 1.5, -0, 180, 0 },
	{ "Wall", -9.25, 7, -21.25, 8.5, 14, 1.5, -0, 180, 0 },
	{ "Wall", -17, 1.8, -21.25, 7, 3.6, 1.5, -0, 180, 0 },
	{ "Wall", -17, 11.1, -21.25, 7, 5.8, 1.5, -0, 180, 0 },
	{ "Wall", -26.75, 7, -21.25, 12.5, 14, 1.5, -0, 180, 0 },
	{ "Wall", -27.25, 7, 21.25, 11.5, 14, 1.5, -0, 0, 0 },
	{ "Wall", -19, 1.8, 21.25, 5, 3.6, 1.5, -0, 0, 0 },
	{ "Wall", -19, 11.1, 21.25, 5, 5.8, 1.5, -0, 0, 0 },
	{ "Wall", -8.5, 7, 21.25, 16, 14, 1.5, -0, 0, 0 },
	{ "Wall", 3, 1.8, 21.25, 7, 3.6, 1.5, -0, 0, 0 },
	{ "Wall", 3, 11.1, 21.25, 7, 5.8, 1.5, -0, 0, 0 },
	{ "Wall", 13, 7, 21.25, 13, 14, 1.5, -0, 0, 0 },
	{ "Wall", 22, 1.8, 21.25, 5, 3.6, 1.5, -0, 0, 0 },
	{ "Wall", 22, 11.1, 21.25, 5, 5.8, 1.5, -0, 0, 0 },
	{ "Wall", 28.75, 7, 21.25, 8.5, 14, 1.5, -0, 0, 0 },
	{ "Wall", 32.25, 7, 4.5, 35, 14, 1.5, -0, 90, 0 },
	{ "Wall", 32.25, 1.8, -15.5, 5, 3.6, 1.5, -0, 90, 0 },
	{ "Wall", 32.25, 11.1, -15.5, 5, 5.8, 1.5, -0, 90, 0 },
	{ "Wall", 32.25, 7, -20, 4, 14, 1.5, -0, 90, 0 },
	{ "Wall", -32.25, 7, -11.5, 21, 14, 1.5, -0, -90, 0 },
	{ "Wall", -32.25, 1.8, 2, 6, 3.6, 1.5, -0, -90, 0 },
	{ "Wall", -32.25, 11.1, 2, 6, 5.8, 1.5, -0, -90, 0 },
	{ "Wall", -32.25, 7, 13.5, 17, 14, 1.5, -0, -90, 0 },
	{ "Floor", 0, 0.05, 0, 66, 0.6, 44, -0, 0, 0 },
	{ "Deck", 0, 14.5, 0, 68, 1, 46, -0, 0, 0 },
	{ "Post", -16, 6.8, 0, 1.4, 13, 1.4, -0, 0, 0 },
	{ "Post", 16, 6.8, 0, 1.4, 13, 1.4, -0, 0, 0 },
	{ "Wall", 16.786, 21, 10.631, 15.5, 12, 1, -0, 91.5, 0 },
	{ "Wall", 16.492, 25.3, -0.615, 7, 3.4, 1, -0, 91.5, 0 },
	{ "Wall", 16.335, 21, -6.613, 5, 12, 1, -0, 91.5, 0 },
	{ "Wall", 16.204, 16.8, -11.611, 5, 3.6, 1, -0, 91.5, 0 },
	{ "Wall", 16.204, 25.1, -11.611, 5, 3.8, 1, -0, 91.5, 0 },
	{ "Wall", 16.067, 21, -16.86, 5.5, 12, 1, -0, 91.5, 0 },
	{ "Wall", -30.888, 21, -14.505, 7.75, 12, 1, -0, -88.5, 0 },
	{ "Wall", -30.728, 16.8, -8.382, 4.5, 3.6, 1, -0, -88.5, 0 },
	{ "Wall", -30.728, 25.1, -8.382, 4.5, 3.8, 1, -0, -88.5, 0 },
	{ "Wall", -30.515, 21, -0.26, 11.75, 12, 1, -0, -88.5, 0 },
	{ "Wall", -30.283, 16.8, 8.612, 6, 3.6, 1, -0, -88.5, 0 },
	{ "Wall", -30.283, 25.1, 8.612, 6, 3.8, 1, -0, -88.5, 0 },
	{ "Wall", -30.099, 21, 15.61, 8, 12, 1, -0, -88.5, 0 },
	{ "Wall", -26.259, 21, 19.011, 8.5, 12, 1, -0, 1.5, 0 },
	{ "Wall", -19.511, 16.8, 18.834, 5, 3.6, 1, -0, 1.5, 0 },
	{ "Wall", -19.511, 25.1, 18.834, 5, 3.8, 1, -0, 1.5, 0 },
	{ "Wall", -8.515, 21, 18.546, 17, 12, 1, -0, 1.5, 0 },
	{ "Wall", 2.481, 16.8, 18.258, 5, 3.6, 1, -0, 1.5, 0 },
	{ "Wall", 2.481, 25.1, 18.258, 5, 3.8, 1, -0, 1.5, 0 },
	{ "Wall", 11.228, 21, 18.029, 12.5, 12, 1, -0, 1.5, 0 },
	{ "Wall", 10.759, 21, -18.971, 11.5, 12, 1, -0, -178.5, 0 },
	{ "Wall", 2.512, 16.8, -18.755, 5, 3.6, 1, -0, -178.5, 0 },
	{ "Wall", 2.512, 25.1, -18.755, 5, 3.8, 1, -0, -178.5, 0 },
	{ "Wall", -8.984, 21, -18.454, 18, 12, 1, -0, -178.5, 0 },
	{ "Wall", -20.48, 16.8, -18.153, 5, 3.6, 1, -0, -178.5, 0 },
	{ "Wall", -20.48, 25.1, -18.153, 5, 3.8, 1, -0, -178.5, 0 },
	{ "Wall", -27.228, 21, -17.977, 8.5, 12, 1, -0, -178.5, 0 },
	{ "Roof", -7.281, 33.5, -10.746, 52, 13, 21.5, -0, 1.5, 0 },
	{ "Roof", -6.719, 33.5, 10.746, 52, 13, 21.5, -0, -178.5, 0 },
	{ "Loft", -15.369, 35.492, -1.968, 20, 17, 26, -0, 5, 2.5 },
	{ "Roof", -22.22, 49.705, -1.368, 30, 12, 12.5, -2.5, 95, 0 },
	{ "Roof", -9.779, 50.251, -2.457, 30, 12, 12.5, 2.5, -85, -0 },
	{ "Rail", 33.4, 16.8, -5.5, 0.6, 3.6, 34.4, -0, 0, 0 },
	{ "Rail", 25.8, 16.8, -22.4, 15.8, 3.6, 0.6, -0, 0, 0 },
	{ "Rail", 25.8, 16.8, 22.4, 15.8, 3.6, 0.6, -0, 0, 0 },
	{ "Step", 36.6, 0.5, -7.5, 5, 1, 2, -0, 0, 0 },
	{ "Step", 36.6, 1.5, -6, 5, 1, 2, -0, 0, 0 },
	{ "Step", 36.6, 2.5, -4.5, 5, 1, 2, -0, 0, 0 },
	{ "Step", 36.6, 3.5, -3, 5, 1, 2, -0, 0, 0 },
	{ "Step", 36.6, 4.5, -1.5, 5, 1, 2, -0, 0, 0 },
	{ "Step", 36.6, 5.5, 0, 5, 1, 2, -0, 0, 0 },
	{ "Step", 36.6, 6.5, 1.5, 5, 1, 2, -0, 0, 0 },
	{ "Step", 36.6, 7.5, 3, 5, 1, 2, -0, 0, 0 },
	{ "Step", 36.6, 8.5, 4.5, 5, 1, 2, -0, 0, 0 },
	{ "Step", 36.6, 9.5, 6, 5, 1, 2, -0, 0, 0 },
	{ "Step", 36.6, 10.5, 7.5, 5, 1, 2, -0, 0, 0 },
	{ "Step", 36.6, 11.5, 9, 5, 1, 2, -0, 0, 0 },
	{ "Step", 36.6, 12.5, 10.5, 5, 1, 2, -0, 0, 0 },
	{ "Step", 36.6, 13.5, 12, 5, 1, 2, -0, 0, 0 },
	{ "Landing", 36.6, 14.5, 17, 5, 1, 8, -0, 0, 0 },
	{ "Post", 38.5, 7, 20.4, 1, 14, 1, -0, 0, 0 },
	{ "Rail", 38.8, 16.8, 17, 0.5, 3.6, 8, -0, 0, 0 },
	{ "Rail", 36.6, 16.8, 20.9, 5, 3.6, 0.5, -0, 0, 0 },
	{ "Floor", -4, 0.05, -28.6, 43, 0.6, 12, -0, 0, 0 },
	{ "PorchRoof", -4, 11.2, -28.6, 44, 0.6, 14, -10, 0, 1 },
	{ "PorchPost", -24, 5, -34, 1.1, 10, 1.1, -0, 0, 0 },
	{ "PorchPost", -10.5, 5, -34, 1.1, 10, 1.1, -0, 0, 0 },
	{ "PorchPost", 6.8, 5, -34, 1.1, 10, 1.1, -0, 0, 0 },
	{ "PorchPost", 16.5, 5, -34, 1.1, 10, 1.1, -0, 0, 0 },
	{ "Bunk", -28, 1.85, 19, 7.2, 0.6, 3.6, -0, 0, 0 },
	{ "Bunk", -28, 5.75, 19, 7.2, 0.6, 3.6, -0, 0, 0 },
	{ "Bunk", -12, 1.85, 19, 7.2, 0.6, 3.6, -0, 0, 0 },
	{ "Bunk", -12, 5.75, 19, 7.2, 0.6, 3.6, -0, 0, 0 },
	{ "Bunk", 12, 1.85, 19, 7.2, 0.6, 3.6, -0, 0, 0 },
	{ "Bunk", 12, 5.75, 19, 7.2, 0.6, 3.6, -0, 0, 0 },
	{ "Bunk", -30, 1.85, -9, 7.2, 0.6, 3.6, -0, 90, 0 },
	{ "Bunk", -30, 5.75, -9, 7.2, 0.6, 3.6, -0, 90, 0 },
	{ "Bunk", -30, 1.85, 11, 7.2, 0.6, 3.6, -0, 90, 0 },
	{ "Bunk", -30, 5.75, 11, 7.2, 0.6, 3.6, -0, 90, 0 },
	{ "Bunk", 30, 1.85, 10, 7.2, 0.6, 3.6, -0, 90, 0 },
	{ "Bunk", 30, 5.75, 10, 7.2, 0.6, 3.6, -0, 90, 0 },
	{ "Bunk", -15, 16.5, 10.5, 7.2, 0.6, 3.6, -0, 0, 0 },
	{ "Bunk", -15, 20.4, 10.5, 7.2, 0.6, 3.6, -0, 0, 0 },
	{ "Bunk", -24, 16.5, 15.8, 7.2, 0.6, 3.6, -0, 0, 0 },
	{ "Bunk", -24, 20.4, 15.8, 7.2, 0.6, 3.6, -0, 0, 0 },
	{ "Bunk", -28.6, 16.5, -4, 7.2, 0.6, 3.6, -0, 91.5, 0 },
	{ "Bunk", -28.6, 20.4, -4, 7.2, 0.6, 3.6, -0, 91.5, 0 },
	{ "Bunk", 4, 16.5, -16.6, 7.2, 0.6, 3.6, -0, 0, 0 },
	{ "Bunk", 4, 20.4, -16.6, 7.2, 0.6, 3.6, -0, 0, 0 },
	{ "Table", 18, 1.95, -8, 11, 3.2, 5.2, -0, 4, 0 },
	{ "Bench", 17.693, 1.25, -12.389, 10, 1.8, 1.5, -0, 4, 0 },
	{ "Bench", 18.307, 1.25, -3.611, 10, 1.8, 1.5, -0, 4, 0 },
}
-- END OF HOMESTEAD BOXES
local ROOF = Color3.fromRGB(82, 66, 48)
local home = group("Homestead", glade)
local homeFrame = CFrame.new(-150, 0, -152) * CFrame.Angles(0, math.rad(-160), 0)
for _, b in HOME_BOXES do
	local cf = homeFrame * CFrame.new(b[2], b[3], b[4]) * CFrame.fromOrientation(math.rad(b[8]), math.rad(b[9]), math.rad(b[10]))
	local solid = part(home, b[1], V(b[5], b[6], b[7]), cf, WOOD, BROWN, if b[1] == "Roof" then "WedgePart" else nil)
	solid.Transparency = 1
	solid.CastShadow = false
end
for _, name in { "Home_Logs", "Home_Walls", "Home_Floors", "Home_Roofs", "Home_Poles", "Home_Inside" } do
	mesh(home, name, homeFrame, Vector3.one)
end

for _, hook in { V(-16, 12.6, -3), V(16, 12.6, -3), V(-4, 10.8, -30), V(-19, 26.8, 4), V(5, 26.8, 4) } do
	lantern(home, homeFrame * CFrame.new(hook), 2.2)
end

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
lantern(mapRoom, mapFrame * CFrame.new(0, 13, 0), 3)
local mapLamp = mapRoom:FindFirstChild("LanternGlass") :: BasePart -- no windows: this one never goes out
mapLamp:RemoveTag("NightLight")
mapLamp.Material = Enum.Material.Neon;
(mapLamp:FindFirstChildOfClass("PointLight") :: PointLight).Enabled = true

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
local muddy = {} -- ground the animals keep bare: x, z and half sizes
local function pen(x: number, z: number, w: number, d: number)
	local gap = 9 -- opening on the west side, towards the Box
	local corners = { V(x - w / 2, 0, z - gap / 2), V(x - w / 2, 0, z - d / 2), V(x + w / 2, 0, z - d / 2), V(x + w / 2, 0, z + d / 2), V(x - w / 2, 0, z + d / 2), V(x - w / 2, 0, z + gap / 2) }
	table.insert(muddy, { x, z, w / 2, d / 2 })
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

-- WORK AREAS that fill the ground between the buildings
-- open shelter with hammocks, for those who do not fit in the Homestead
local shelter = group("Shelter", glade)
local tent = CFrame.new(-52, 0, -118) * CFrame.Angles(0, math.rad(-14), 0)
for x = -1, 1 do
	for _, z in { -1, 1 } do
		part(shelter, "Post", V(1.2, 11, 1.2), tent * CFrame.new(x * 17, 5.5, z * 11), Enum.Material.Wood, shade(BROWN, 0.2))
	end
end
gable(shelter, tent * CFrame.new(0, 11, 0), 40, 6, 28, ROOF)
for x = -1, 1, 2 do
	for z = -1, 1 do
		part(shelter, "Hammock", V(9, 0.4, 3), tent * CFrame.new(x * 8.5, 3, z * 6.5), Enum.Material.Fabric, shade(Color3.fromRGB(150, 138, 112), 0.25))
	end
end

-- water for the Gardens and the Kitchen
local water = group("WaterTank", glade)
local tank = CFrame.new(38, 0, -84)
for _, x in { -1, 1 } do
	for _, z in { -1, 1 } do
		part(water, "Leg", V(1.2, 14, 1.2), tank * CFrame.new(x * 4, 7, z * 4), Enum.Material.Wood, BROWN)
	end
end
part(water, "Tank", V(10, 12, 12), tank * CFrame.new(0, 19, 0) * CFrame.Angles(0, 0, math.pi / 2), WOOD, shade(BROWN, 0.2)).Shape = Enum.PartType.Cylinder
part(water, "Trough", V(4, 2, 11), tank * CFrame.new(9, 1, 0), WOOD, BROWN)

-- the Builders' timber beside the Workshop, and goods waiting outside the Storage
local yard = group("TimberYard", glade)
for i = 0, 2 do
	for row = 0, 2 - i do
		part(yard, "Log", V(rng:NextNumber(17, 21), 2.6, 2.6), CFrame.new(196, 1.3 + i * 2.2, -52 + (row + i / 2) * 2.7) * CFrame.Angles(0, math.rad(rng:NextNumber(-2, 2)), 0), Enum.Material.Wood, shade(BROWN, 0.3)).Shape = Enum.PartType.Cylinder
	end
end
for i = 0, 3 do
	part(yard, "Planks", V(14, 0.8, 5), CFrame.new(193, 0.4 + i * 0.8, -32) * CFrame.Angles(0, math.rad(rng:NextNumber(-4, 4)), 0), WOOD, shade(BROWN, 0.2))
end
part(yard, "SawBench", V(4, 3, 9), CFrame.new(112, 1.5, -30) * CFrame.Angles(0, math.rad(20), 0), WOOD, BROWN)
local goods = group("Goods", glade)
for _, crate in { { 100, 34, 4 }, { 104.6, 32, 3 }, { 99, 39, 3 }, { 101, 33.6, 2.6, 4 }, { 156, 36, 4.4 }, { 157, 41, 3 } } do
	part(goods, "Crate", Vector3.one * crate[3], CFrame.new(crate[1], crate[3] / 2 + (crate[4] or 0), crate[2]) * CFrame.Angles(0, rng:NextNumber(0, 1.5), 0), WOOD, shade(BROWN, 0.25))
end

-- TERRAIN of the Glade. It rolls gently, lies flat under everything built above and banks up against the walls
local GRAVES = V(-168, 0, 172)
local POND, POND_RADIUS, WATER = V(52, 0, 98), 21, -1
local blocked, footprints = {}, {}
for _, p in glade:GetDescendants() do
	if p:IsA("BasePart") and not p:IsA("MeshPart") and p.Name ~= "Ivy" then
		table.insert(blocked, p)
		if p.Position.Y - p.Size.Y / 2 < 4 and p.Name:sub(1, 7) ~= "Lantern" and not p:IsDescendantOf(blocks) then
			table.insert(footprints, p)
		end
	end
end
local function smooth(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end
local FLAT = 20 -- the ground is flat next to a building and has its full relief this far from it
local function builtDistance(x: number, z: number): number
	local nearest = FLAT
	for _, p in footprints do
		local size, at = p.Size / 2, p.Position
		local dx, dz = x - at.X, z - at.Z
		if dx * dx + dz * dz < (size.Magnitude + FLAT) ^ 2 then
			local o = p.CFrame:PointToObjectSpace(V(x, at.Y, z))
			nearest = math.min(nearest, V(math.max(0, math.abs(o.X) - size.X), math.max(0, math.abs(o.Y) - size.Y), math.max(0, math.abs(o.Z) - size.Z)).Magnitude)
		end
	end
	return nearest
end
local function pondDistance(x: number, z: number): number -- to the shore, which wanders; negative in the water
	return (V(x, 0, z) - POND).Magnitude - POND_RADIUS - math.noise(x / 17, z / 17, SEED + 3) * 9
end
local function inWood(at: Vector3): boolean
	local wave = math.noise(at.X / 38, at.Z / 38, SEED) * 26 -- the edge comes and goes
	return at.X < -20 + wave * 0.4 and at.Z > 20 - wave * 0.4 and at.Z - at.X > 118 + wave
		and (at - GRAVES).Magnitude > 27
		and (at - V(-62, 0, 40)).Magnitude > 30 -- the Council
end

local STEP, SIDE = 4, half / 4 + 2 -- terrain cells, and how many there are from the middle to under the walls
local heights, built = {}, {}
for i = -SIDE, SIDE - 1 do
	heights[i], built[i] = {}, {}
	for k = -SIDE, SIDE - 1 do
		local x, z = (i + 0.5) * STEP, (k + 0.5) * STEP
		local rim = half - math.max(math.abs(x), math.abs(z))
		local d = builtDistance(x, z)
		built[i][k] = d
		if rim < 0 then
			heights[i][k] = -0.35 -- hidden under the floor of the maze
			continue
		end
		local free = smooth(1, FLAT, d) * smooth(20, 34, (V(x, 0, z) - GRAVES).Magnitude)
		local worn = math.max(smooth(0, 16, pathDistance(x, z)), 0.35 * smooth(26, 70, math.min(V(x, 0, z).Magnitude, rim))) -- paths follow the ground a little, and are level at the Box and the doors
		local roll = math.noise(x / 62, z / 62, SEED + 1) * 7 + math.noise(x / 24, z / 24, SEED + 2) * 2.2
		local bank = smooth(34, 4, rim) * (2.2 + math.noise(x / 30, z / 30, SEED + 4) * 3)
		local h = roll * smooth(2, 30, rim) * free * worn + math.max(0, bank) * free * worn
		for _, m in muddy do -- the pens are only a little uneven
			if math.abs(x - m[1]) < m[3] and math.abs(z - m[2]) < m[4] then
				h *= 0.3
			end
		end
		local shore = pondDistance(x, z)
		h = h * smooth(2, 20, shore) - 7 * smooth(3, -9, shore)
		heights[i][k] = h
	end
end
local function groundAt(x: number, z: number): number
	local u, v = x / STEP - 0.5, z / STEP - 0.5
	local i, k = math.floor(u), math.floor(v)
	local a, b = u - i, v - k
	return (heights[i][k] * (1 - a) + heights[i + 1][k] * a) * (1 - b) + (heights[i][k + 1] * (1 - a) + heights[i + 1][k + 1] * a) * b
end

local function groundMaterial(x: number, z: number, i: number, k: number): Enum.Material
	local patch, fine = math.noise(x / 26, z / 26, SEED + 6), math.noise(x / 9, z / 9, SEED + 7)
	if pondDistance(x, z) < 3.5 + fine * 4 then
		return Enum.Material.Mud
	end
	for _, m in muddy do
		if math.abs(x - m[1]) < m[3] + 1 and math.abs(z - m[2]) < m[4] + 1 then
			return if patch + fine * 0.6 > 0.42 then Enum.Material.Ground else Enum.Material.Mud
		end
	end
	if built[i][k] < 2.5 + patch * 5 + fine * 3 or built[i][k] < 1.5 then -- bare and trodden round every building
		return Enum.Material.Ground
	end
	if pathDistance(x, z) < fine * 3.5 + patch * 2 or V(x, 0, z).Magnitude < 27 + fine * 12 then
		return Enum.Material.Ground
	end
	local at = V(x, 0, z)
	if inWood(at) or (at - GRAVES).Magnitude < 27 then
		return if patch + fine * 0.5 > 0.4 then Enum.Material.Ground else Enum.Material.LeafyGrass
	end
	return if patch + fine * 0.5 > 0.33 then Enum.Material.LeafyGrass else Enum.Material.Grass
end

local terrain = workspace.Terrain
terrain:SetMaterialColor(Enum.Material.Grass, Color3.fromRGB(78, 88, 50))
terrain:SetMaterialColor(Enum.Material.LeafyGrass, Color3.fromRGB(76, 84, 48))
terrain:SetMaterialColor(Enum.Material.Ground, Color3.fromRGB(122, 102, 74))
terrain:SetMaterialColor(Enum.Material.Mud, Color3.fromRGB(88, 70, 52))
terrain.WaterColor, terrain.WaterTransparency, terrain.WaterReflectance = Color3.fromRGB(50, 62, 46), 0.35, 0.25
terrain.Decoration, terrain.GrassLength = true, 0.35
terrain.WaterWaveSize, terrain.WaterWaveSpeed = 0.05, 4
do
	local LOW, LAYERS = -16, 8
	local DRAWN = 2 -- Studio draws solid ground this much above the fill it is given, but not water
	local material, solid, liquid = {}, {}, {}
	for i = -SIDE, SIDE - 1 do
		local m, s, l = {}, {}, {}
		for j = 1, LAYERS do
			m[j], s[j], l[j] = {}, {}, {}
		end
		for k = -SIDE, SIDE - 1 do
			local x, z = (i + 0.5) * STEP, (k + 0.5) * STEP
			local kind = groundMaterial(x, z, i, k)
			local wet = pondDistance(x, z) < 4
			for j = 1, LAYERS do
				local floor = LOW + (j - 1) * STEP
				local fill = math.clamp((heights[i][k] - DRAWN - floor) / STEP, 0, 1)
				local water = if wet then math.clamp((WATER - floor) / STEP, 0, 1) - fill else 0
				local n = k + SIDE + 1
				s[j][n], l[j][n] = fill, math.max(0, water)
				m[j][n] = if fill > 0 then kind elseif water > 0 then Enum.Material.Water else Enum.Material.Air
			end
		end
		table.insert(material, m)
		table.insert(solid, s)
		table.insert(liquid, l)
	end
	local reach = SIDE * STEP
	terrain:WriteVoxelChannels(Region3.new(V(-reach, LOW, -reach), V(reach, LOW + LAYERS * STEP, reach)), STEP, { SolidMaterial = material, SolidOccupancy = solid, LiquidOccupancy = liquid })
end

-- TREES, BUSHES AND RUBBLE. They keep clear of everything built above
local function free(at: Vector3, radius: number): boolean
	if math.abs(at.X) > half - radius or math.abs(at.Z) > half - radius then
		return false
	end
	if pathDistance(at.X, at.Z) < radius or pondDistance(at.X, at.Z) < radius then
		return false
	end
	for _, p in blocked do
		local offset = p.CFrame:PointToObjectSpace(V(at.X, p.Position.Y, at.Z))
		local reach = p.Size / 2 + Vector3.one * radius
		if math.abs(offset.X) < reach.X and math.abs(offset.Y) < reach.Y and math.abs(offset.Z) < reach.Z then
			return false
		end
	end
	return true
end
-- pieces of the wall that came down long ago, half sunk in the bank
local rubble = group("Rubble", glade)
local fallen = 0
for _ = 1, 400 do
	local side, along = ageing:NextInteger(0, 3), ageing:NextNumber(-half + 20, half - 20)
	local at = CFrame.Angles(0, side * math.pi / 2, 0) * V(along, 0, -half + ageing:NextNumber(12, 20))
	if fallen < 13 and math.abs(along) > 34 and free(at, 5) then
		fallen += 1
		for n = 1, ageing:NextInteger(2, 4) do
			local size = V(ageing:NextNumber(4, 9), ageing:NextNumber(2.5, 4), ageing:NextNumber(3, 7)) / n ^ 0.7
			local spot = at + V(ageing:NextNumber(-4, 4), 0, ageing:NextNumber(-4, 4)) * (1 - 1 / n)
			local piece = finish(part(rubble, "Piece", size, CFrame.new(spot + V(0, groundAt(spot.X, spot.Z) + size.Y * 0.15, 0)) * CFrame.Angles(ageing:NextNumber(-0.4, 0.4), ageing:NextNumber(0, 6), ageing:NextNumber(-0.4, 0.4)), CONCRETE, GREY), "MazeConcrete")
			table.insert(blocked, piece)
		end
	end
end
-- torches by the Box, along the ways to the doors and where the paths end
local torches = group("Torches", glade)
for i, t in { { -19, 19 }, { 19, -19 }, { 17, -118 }, { -30, -214 }, { -17, 112 }, { 30, 214 }, { -116, 18 }, { -214, 30 }, { 112, -18 }, { 214, -30 }, { -96, -106 }, { 106, 76 }, { 70, -92 }, { -140, 148 } } do
	local foot = CFrame.new(t[1], groundAt(t[1], t[2]), t[2]) * CFrame.Angles(math.rad(ageing:NextNumber(-4, 4)), ageing:NextNumber(0, 6), math.rad(ageing:NextNumber(-4, 4)))
	local post = part(torches, "Post", V(9, 0.55, 0.55), foot * CFrame.new(0, 3.2, 0) * CFrame.Angles(0, 0, math.pi / 2), Enum.Material.Wood, BROWN)
	post.Shape = Enum.PartType.Cylinder
	local head = part(torches, "Head", V(1.3, 0.95, 0.95), foot * CFrame.new(0, 7.9, 0) * CFrame.Angles(0, 0, math.pi / 2), Enum.Material.Fabric, Color3.fromRGB(44, 36, 30))
	head.Shape = Enum.PartType.Cylinder
	head.CastShadow = false
	glow(head, 46, 2, i <= 2)
	local flame = Instance.new("Fire")
	flame.Size, flame.Heat, flame.Enabled = 3, 7, false
	flame.Color, flame.SecondaryColor = Color3.fromRGB(255, 142, 58), Color3.fromRGB(120, 40, 20)
	flame.Parent = head
	table.insert(blocked, post)
end
local planted = {}
local KINDS = { TreeA = V(25, 34, 25), TreeB = V(25, 34, 25), TreeC = V(26, 34, 26), Fruit = V(13, 14, 13), Old = V(48, 62, 48) } -- spread and height as modelled
local function tree(parent: Instance, at: Vector3, tall: number, spread: number, kind: string?)
	table.insert(planted, at)
	at += V(0, groundAt(at.X, at.Z) - 0.2, 0)
	local name = kind or ({ "TreeA", "TreeB", "TreeC" })[rng:NextInteger(1, 3)]
	local thick = tall / 15
	local trunk = part(parent, "Trunk", V(tall * 0.5, thick, thick), CFrame.new(at + V(0, tall * 0.25, 0)) * CFrame.Angles(0, 0, math.pi / 2), Enum.Material.Wood, BROWN)
	trunk.Shape = Enum.PartType.Cylinder -- what you bump into; the model has no collisions
	trunk.Transparency = 1
	trunk.CastShadow = false
	local scale = V(spread, tall, spread) / KINDS[name]
	local stand = CFrame.new(at) * CFrame.Angles(0, rng:NextNumber(0, 2 * math.pi), 0)
	mesh(parent, name .. "_Wood", stand, scale)
	mesh(parent, name .. "_Leaves", stand, scale, rng:NextInteger(1, 3))
end
local function spaced(at: Vector3, distance: number): boolean
	for _, other in planted do
		if (at - other).Magnitude < distance then
			return false
		end
	end
	return true
end
local function bush(parent: Instance, at: Vector3)
	local size = rng:NextNumber(0.55, 1.25)
	mesh(parent, "Bush_Leaves", CFrame.new(at + V(0, groundAt(at.X, at.Z), 0)) * CFrame.Angles(0, rng:NextNumber(0, 2 * math.pi), 0), V(size, size * rng:NextNumber(0.8, 1.2), size), rng:NextInteger(1, 3))
end

-- Deadheads: the wood in the south-west corner, dense enough to hide in, with the graves in a clearing
local wood = group("Deadheads", glade)
for i = 1, 11 do
	local at = GRAVES + V((i % 4) * 9 - 14 + rng:NextNumber(-1, 1), 0, math.floor(i / 4) * 12 - 12 + rng:NextNumber(-1, 1))
	part(wood, "Grave", V(3, 0.8, 7), CFrame.new(at + V(0, 0.4, 0)) * CFrame.Angles(0, math.rad(rng:NextNumber(-8, 8)), 0), DIRT, Color3.fromRGB(88, 70, 50))
	part(wood, "Marker", V(1.8, 3.4, 0.4), CFrame.new(at + V(0, 1.7, -3.6)) * CFrame.Angles(math.rad(rng:NextNumber(-9, 9)), 0, math.rad(rng:NextNumber(-9, 9))), Enum.Material.Wood, BROWN)
end
for _ = 1, 9000 do
	local at = V(rng:NextNumber(-half, -20), 0, rng:NextNumber(20, half))
	if inWood(at) and spaced(at, 10.5) and free(at, 3) then
		tree(wood, at, rng:NextNumber(24, 42), rng:NextNumber(17, 25))
	end
end
for _ = 1, 260 do
	local at = V(rng:NextNumber(-half, -20), 0, rng:NextNumber(20, half))
	if inWood(at) and spaced(at, 3) and free(at, 2) then
		bush(wood, at)
	end
end

-- groves against the walls, an old tree over the Homestead and the orchard by the Gardens
local groves = group("Groves", glade)
tree(groves, V(-212, 0, -196), 62, 48, "Old")
for _, g in { { -188, -216, 34, 9 }, { -68, -214, 30, 9 }, { 40, -220, 20, 4 }, { 222, -150, 26, 5 }, { 214, 32, 20, 5 }, { 212, 200, 30, 9 }, { 92, 218, 34, 8 }, { -222, -128, 20, 4 } } do
	local left = g[4]
	for _ = 1, 300 do
		local angle, reach = rng:NextNumber(0, 2 * math.pi), g[3] * math.sqrt(rng:NextNumber())
		local at = V(g[1] + math.cos(angle) * reach, 0, g[2] + math.sin(angle) * reach)
		if left > 0 and spaced(at, 12) and free(at, 6) and math.min(math.abs(at.X), math.abs(at.Z)) > 24 then -- the ways to the doors stay wide
			left -= 1
			tree(groves, at, rng:NextNumber(22, 38), rng:NextNumber(16, 23))
		end
	end
end
for x = 0, 2 do
	for z = 0, 3 do
		local at = V(30 + x * 17 + rng:NextNumber(-2, 2), 0, -190 + z * 19 + rng:NextNumber(-2, 2))
		if free(at, 3) and spaced(at, 11) then
			tree(groves, at, rng:NextNumber(12, 16), rng:NextNumber(10, 13), "Fruit")
		end
	end
end
for i = 0, 15 do -- and round the pond, but not where the path comes near and the animals drink
	local angle = i / 16 * 2 * math.pi + rng:NextNumber(-0.15, 0.15)
	local at = POND + V(math.cos(angle), 0, math.sin(angle)) * (POND_RADIUS + rng:NextNumber(5, 9))
	if math.cos(angle) < 0.5 and free(at, 1) then
		bush(groves, at)
	end
end
-- bushes gather where nobody walks: by the walls and under the trees
local bushes = group("Bushes", glade)
for _ = 1, 900 do
	local at = V(rng:NextNumber(-half, half), 0, rng:NextNumber(-half, half))
	local wild = math.noise(at.X / 30, at.Z / 30, SEED + 5) + math.max(math.abs(at.X), math.abs(at.Z)) / half * 0.9
	if wild > 0.95 and not inWood(at) and spaced(at, 3) and free(at, 2.5) then
		bush(bushes, at)
	end
end

map.Parent = workspace
return `{#map:GetDescendants()} instances, {#planted} trees, Glade {half * 2} studs, map {CELL * CELLS} studs`
