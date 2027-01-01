-- Builds the Box in workspace.Map.Glade.Box: the cage, the shaft under the Glade and the hatch over it. Run in Studio, in edit mode,
-- after blockout.luau. Running it again replaces it. The models come from ../src/box.py, and Client/Box moves them.
-- It is left as it is between two arrivals: the cage at the bottom and the hatch shut.
local AssetService = game:GetService("AssetService")
local Ride = require(game:GetService("ReplicatedStorage").Shared.Ride:Clone())
local V = Vector3.new

local glade = workspace.Map.Glade
local old = glade:FindFirstChild("Box")
if old then
	old:Destroy()
end
local box = Instance.new("Model")
box.Name = "Box"
box.ModelStreamingMode = Enum.ModelStreamingMode.Persistent -- whoever comes up is under the Glade, out of reach of streaming

local function group(name: string): Model
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = box
	return model
end
local cage, shaft, hatch = group("Cage"), group("Shaft"), group("Hatch")

local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, material: Enum.Material, color: Color3): Part
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Material, p.Color, p.Anchored = name, size, cf, material, color, true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
local function wall(parent: Instance, name: string, size: Vector3, cf: CFrame): Part -- what you bump into, where the model has no collisions
	local p = part(parent, name, size, cf, Enum.Material.Metal, Color3.new(1, 1, 1))
	p.Transparency, p.CastShadow, p.CanQuery = 1, false, false
	return p
end

local RUST, GREY = Color3.fromRGB(236, 232, 226), Color3.fromRGB(190, 190, 188)
local MESHES = {
	Box_Frame = { id = 79072072519562, size = V(26.8379, 10.25, 25.1), centre = V(-0.001, 4.125, 0), color = RUST },
	Box_Net = { id = 127349971141576, size = V(25.072, 8.3742, 25.072), centre = V(0, 4.85, 0), color = GREY },
	Box_Roof = { id = 85815145124305, size = V(24.8636, 0.51, 24.8849), centre = V(0.0106, 9.045, 0), color = GREY },
	Box_Gate = { id = 109686368054707, size = V(3.7889, 7.2571, 0.5289), centre = V(1.6756, 3.5914, 0.0956), color = RUST },
	Shaft_Iron = { id = 132595370345486, size = V(28, 24, 28), centre = V(0, 12, 0), color = GREY },
	Shaft_Lamp = { id = 121386798873983, size = V(9.45, 0.9, 0.65), centre = V(0, 0, 0.325), color = GREY },
	Hatch_Leaf = { id = 117122415013480, size = V(14, 1.3296, 28), centre = V(7, -0.5352, 0), color = RUST },
	Hatch_Rim = { id = 138247010001240, size = V(32, 1.09, 32), centre = V(0, -0.305, 0), color = RUST },
	Box_Drum = { id = 102211137227346, size = V(2.2456, 3.76, 2.2456), centre = V(0, 1.88, 0), paint = Color3.fromRGB(64, 84, 92) },
	Box_Crate = { id = 110163763400882, size = V(3.46, 3.2, 3.46), centre = V(0, 1.6, 0), boards = true },
}
local templates: { [string]: MeshPart } = {}
local function mesh(parent: Instance, name: string, cf: CFrame, called: string?): MeshPart
	local shape: any = MESHES[name]
	if not templates[name] then
		local new = AssetService:CreateMeshPartAsync(Content.fromUri(`rbxassetid://{shape.id}`), { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
		new.Anchored, new.CanCollide, new.CanQuery, new.CanTouch = true, false, false, false
		if shape.boards then
			local skin = Instance.new("SurfaceAppearance")
			skin.ColorMap, skin.NormalMap, skin.RoughnessMap = "rbxassetid://99759686675690", "rbxassetid://80584794168503", "rbxassetid://96979499424797"
			skin.Parent = new
		elseif shape.paint then
			new.Material, new.Color = Enum.Material.CorrodedMetal, shape.paint
		else
			new.Material, new.MaterialVariant, new.Color = Enum.Material.CorrodedMetal, "MazeSteel", shape.color
		end
		templates[name] = new
	end
	local p = templates[name]:Clone()
	p.Name, p.Size = called or name, shape.size
	p.CFrame = cf * CFrame.new(shape.centre) * CFrame.Angles(0, math.pi, 0) -- Roblox turns a glTF mesh to face the other way
	p.Parent = parent
	return p
end

---------------------------------------------------------------- the cage, standing with its floor at FLOOR
local HALF, HIGH, GATE = 12.4, 9, 3.7
local base = CFrame.new(0, Ride.FLOOR, 0)
local origin = wall(cage, "Origin", V(1, 1, 1), base)
origin.CanCollide = false
cage.PrimaryPart = origin
mesh(cage, "Box_Frame", base)
mesh(cage, "Box_Net", base)
mesh(cage, "Box_Roof", base)
part(cage, "Floor", V(2 * HALF - 0.1, 0.3, 2 * HALF - 0.1), base * CFrame.new(0, -0.15, 0), Enum.Material.DiamondPlate, Color3.fromRGB(104, 102, 98))
for _, s in { -1, 1 } do
	wall(cage, "Wall", V(0.5, HIGH, 2 * HALF), base * CFrame.new(s * HALF, HIGH / 2, 0))
	for _, x in { -1, 1 } do
		wall(cage, "Wall", V(HALF - GATE, HIGH, 0.5), base * CFrame.new(x * (HALF + GATE) / 2, HIGH / 2, s * HALF))
		-- the gates: their hinges, and the leaf that turns with each
		local hinge = base * CFrame.Angles(0, if s == 1 then math.pi else 0, 0) * CFrame.new(x * (GATE - 0.12), 0.3, -HALF)
		local leaf = mesh(cage, "Box_Gate", hinge * CFrame.Angles(0, if x == 1 then math.pi else 0, 0), "Gate")
		leaf:SetAttribute("Hinge", base:ToObjectSpace(hinge))
		leaf:SetAttribute("Side", x)
	end
	wall(cage, "Shut", V(2 * GATE, HIGH, 0.5), base * CFrame.new(0, HIGH / 2, s * HALF))
end
for _, x in { -1, 1 } do -- the lights of the alarm, in the corners under the roof
	for _, z in { -1, 1 } do
		local beacon = part(cage, "Beacon", V(0.7, 0.45, 0.45), base * CFrame.new(x * (HALF - 1.1), HIGH - 0.75, z * (HALF - 0.6)), Enum.Material.Glass, Color3.fromRGB(96, 22, 16))
		beacon.CanCollide, beacon.CastShadow = false, false
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows, light.Enabled = Color3.fromRGB(255, 46, 28), 26, 0, false, false
		light.Parent = beacon
	end
end
-- what it brings, kept to the corners and clear of both gates
for _, c in { { "Box_Crate", -9.6, 0, 9.6, 3 }, { "Box_Crate", -5.9, 0, 9.9, -6 }, { "Box_Crate", -9.2, 3.2, 9.5, 14 }, { "Box_Crate", 9.7, 0, -9.3, 8 },
	{ "Box_Drum", 10.4, 0, 9.9, 20 }, { "Box_Drum", 8, 0, 10.4, 150 }, { "Box_Drum", 5.5, 0, 10.7, 75 }, { "Box_Drum", -10.4, 0, -10.2, 40 } } do
	local at = base * CFrame.new(c[2], c[3], c[4]) * CFrame.Angles(0, math.rad(c[5]), 0)
	local thing = mesh(cage, c[1], at, "Cargo")
	local size = MESHES[c[1]].size
	wall(cage, "Cargo", V(size.X * 0.95, size.Y, size.Z * 0.95), at * CFrame.new(0, size.Y / 2, 0))
	thing:SetAttribute("Brought", true)
end
cage:PivotTo(CFrame.new(0, Ride.FLOOR + Ride.BOTTOM, 0))

---------------------------------------------------------------- the shaft
local DEEP = -Ride.BOTTOM + 30
local TOP = -2.3 -- the leaves of the hatch slide over the lining
for side = 0, 3 do
	local p = part(shaft, "Lining", V(30, DEEP, 1), CFrame.Angles(0, side * math.pi / 2, 0) * CFrame.new(0, TOP - DEEP / 2, 14.5), Enum.Material.Concrete, Color3.fromRGB(150, 152, 150))
	p.MaterialVariant = "MazeConcrete"
	part(shaft, "Lintel", V(38, 2, 1), CFrame.Angles(0, side * math.pi / 2, 0) * CFrame.new(0, TOP - 1, 15.5), Enum.Material.Concrete, Color3.fromRGB(70, 68, 64))
end
part(shaft, "Bottom", V(30, 1, 30), CFrame.new(0, TOP - DEEP, 0), Enum.Material.Concrete, Color3.fromRGB(60, 60, 58))
local y = TOP - 24
while y > TOP - DEEP do
	mesh(shaft, "Shaft_Iron", CFrame.new(0, y, 0))
	y -= 24
end
local odd = Random.new(11)
local row = 0
y = TOP - 24 - 6.5 -- none near the hatch: the cage stops there in the dark
while y > TOP - DEEP + 8 do
	row += 1
	for _, s in { -1, 1 } do
		local at = CFrame.new(0, y, s * 13.3) * CFrame.Angles(0, if s == 1 then math.pi else 0, 0)
		mesh(shaft, "Shaft_Lamp", at)
		local tube = part(shaft, "Lamp", V(8.9, 0.34, 0.2), at * CFrame.new(0, 0, 0.36), Enum.Material.Neon, Color3.fromRGB(214, 232, 236))
		tube.CanCollide, tube.CanQuery, tube.CastShadow = false, false, false
		local light = Instance.new("SurfaceLight")
		light.Face, light.Angle, light.Range, light.Brightness, light.Color, light.Enabled = Enum.NormalId.Back, 140, 30, 0.55, Color3.fromRGB(196, 222, 232), false
		light.Parent = tube
		if row > 2 and odd:NextNumber() < 0.14 then -- some gave out long ago
			tube.Material, tube.Color = Enum.Material.Glass, Color3.fromRGB(70, 74, 72)
			light:Destroy()
		end
	end
	y -= 12
end

---------------------------------------------------------------- the hatch
mesh(hatch, "Hatch_Rim", CFrame.new(0, 0.45, 0))
mesh(hatch, "Hatch_Leaf", CFrame.new(0, 0.55, 0), "East")
mesh(hatch, "Hatch_Leaf", CFrame.new(0, 0.55, 0) * CFrame.Angles(0, math.pi, 0), "West")
for _, s in { -1, 1 } do
	wall(hatch, "Rim", V(32, 1, 2), CFrame.new(0, 0.1, s * 15))
	wall(hatch, "Rim", V(2, 1, 28), CFrame.new(s * 15, 0.1, 0))
end
-- always there, whatever is over the shaft: nobody ever falls in
wall(hatch, "Ground", V(28, 0.6, 28), CFrame.new(0, 0.3, 0))

-- poured round the frame long ago, and not level any more. It closes the gap to the ground, whose cells are 4 studs
for side = 0, 3 do
	for i = 0, 3 do
		local length = if i == 3 then 37.2 - 3 * 9.6 else 9.6
		local slab = part(hatch, "Apron", V(length - 0.1, 3, 2.7), CFrame.Angles(0, side * math.pi / 2, 0) * CFrame.new(-18.6 + i * 9.6 + length / 2, -1.28 + odd:NextNumber(-0.06, 0.08), 17.3)
			* CFrame.Angles(math.rad(odd:NextNumber(0.4, 2.2)), 0, math.rad(odd:NextNumber(-0.5, 0.5))), Enum.Material.Concrete, Color3.fromRGB(196, 190, 178))
		slab.MaterialVariant = "MazeConcrete"
	end
end

workspace.Terrain:FillBlock(CFrame.new(0, -8, 0), V(32, 24, 32), Enum.Material.Air)
box.Parent = glade
return `{#box:GetDescendants()} instances, shaft {math.round(DEEP)} studs`
