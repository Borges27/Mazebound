-- Paints the number of its sector on some walls of the maze, and builds the Glader from before in ServerStorage.Clues.
-- Run in Studio, in edit mode, after blockout.luau. Running it again replaces both. The images are made by ../src/clues.py.
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local Maze = require(game:GetService("ServerScriptService").Server.Maze:Clone())
local V, rgb = Vector3.new, Color3.fromRGB

---------------------------------------------------------------- numbers

local NUMBERS = { 129925019523223, 121501686962395, 101057692777344, 112002998888527, 105197255087126, 111233142886363, 72500030771736, 125118031359721 }
local SIZE = V(21, 21, 0.05) -- the figure is four fifths of it
local HEIGHT = 17 -- of its middle: over the heads, and still in view between two walls
local EACH = 9 -- per sector
local rng = Random.new(12)

local function clear(wall: BasePart, side: number): boolean
	for _, leaves in wall:GetChildren() do
		if leaves.Name == "Ivy" then
			local at = wall.CFrame:PointToObjectSpace(leaves.Position)
			local up = at.Y + wall.Size.Y / 2
			if at.Z * side > 0 and math.abs(at.X) < (leaves.Size.X + 15) / 2 - 1 and math.abs(up - HEIGHT) < (leaves.Size.Y + 18) / 2 - 1 then
				return false
			end
		end
	end
	return true
end

local faces = {} -- of each sector
for _, wall in workspace.Map.Maze:GetChildren() do
	for _, old in wall:GetChildren() do
		if old.Name == "Number" then
			old:Destroy()
		end
	end
	-- only walls inside a sector: a shift moves them about, but never out of it
	local axis, i, j = wall.Name:match("^Wall([XZ])_(%d+)_(%d+)$")
	if axis then
		local x, z = tonumber(i), tonumber(j)
		local x2, z2 = if axis == "X" then x - 1 else x, if axis == "Z" then z - 1 else z
		local sector = Maze.inMaze(x, z) and Maze.inMaze(x2, z2) and Maze.sectorOf(x, z)
		if sector and sector == Maze.sectorOf(x2, z2) then
			for _, side in { -1, 1 } do
				if clear(wall, side) then
					faces[sector] = faces[sector] or {}
					table.insert(faces[sector], { wall = wall, side = side })
				end
			end
		end
	end
end
local painted = {}
for sector, all in faces do
	rng:Shuffle(all)
	local chosen = {}
	while #chosen < math.min(EACH, #all) do -- always the one farthest from the others
		local best, widest = nil, -1
		for _, face in all do
			local near = math.huge
			for _, other in chosen do
				near = math.min(near, (other.wall.Position - face.wall.Position).Magnitude)
			end
			if near > widest then
				best, widest = face, near
			end
		end
		table.insert(chosen, best)
		local wall, side = best.wall, best.side
		local card = Instance.new("Part")
		card.Name = "Number"
		card.Anchored = true
		card.CanCollide, card.CanTouch, card.CanQuery, card.CastShadow = false, false, false, false
		card.Transparency = 1
		card.Material = Enum.Material.Concrete
		card.Size = SIZE
		card.CFrame = wall.CFrame * CFrame.Angles(0, if side > 0 then math.pi else 0, 0)
			* CFrame.new(rng:NextNumber(-6, 6), HEIGHT - wall.Size.Y / 2 + rng:NextNumber(-1, 1), -wall.Size.Z / 2 - 0.12) * CFrame.Angles(0, 0, math.rad(rng:NextNumber(-1.2, 1.2)))
		local decal = Instance.new("Decal")
		decal.Face = Enum.NormalId.Front
		decal.Texture = `rbxassetid://{NUMBERS[sector]}`
		decal.Color3 = rgb(214, 204, 184)
		decal.Parent = card
		card.Parent = wall
	end
	table.insert(painted, `{sector}: {#chosen} of {#all}`)
end

---------------------------------------------------------------- the Glader

local old = ServerStorage:FindFirstChild("Clues")
if old then
	old:Destroy()
end
local folder = Instance.new("Folder")
folder.Name = "Clues"

local look = Instance.new("HumanoidDescription")
look.WidthScale, look.DepthScale, look.HeadScale, look.BodyTypeScale, look.ProportionScale = 0.7, 0.85, 0.95, 0, 0
look.HairAccessory = "63690008"
local rig = Players:CreateHumanoidModelFromDescriptionAsync(look, Enum.HumanoidRigType.R15)
rig.Parent = workspace
rig:ScaleTo(1.0725) -- BODY_SCALE in Server/CharacterSpawner

local SKIN, SHIRT, TROUSERS, BOOTS = rgb(150, 136, 118), rgb(92, 84, 66), rgb(66, 58, 48), rgb(46, 38, 31) -- dust on all of it
local COLORS = {
	Head = SKIN, RightHand = SKIN, LeftHand = SKIN, RightLowerArm = SKIN, LeftLowerArm = SKIN,
	UpperTorso = SHIRT, LowerTorso = TROUSERS, RightUpperArm = SHIRT, LeftUpperArm = SHIRT, RightFoot = BOOTS, LeftFoot = BOOTS,
}
local function a(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end
-- face down, one arm stretched out with the sheet under its hand, a knee drawn up to the side
local POSE = {
	{ "LowerTorso", "UpperTorso", "Waist", a(0, 4, 3) },
	{ "UpperTorso", "Head", "Neck", a(-6, 62, 0) },
	{ "UpperTorso", "RightUpperArm", "RightShoulder", a(176, 0, -6) },
	{ "RightUpperArm", "RightLowerArm", "RightElbow", a(0, 0, 9) },
	{ "RightLowerArm", "RightHand", "RightWrist", a(0, 0, 6) },
	{ "UpperTorso", "LeftUpperArm", "LeftShoulder", a(0, 0, -62) },
	{ "LeftUpperArm", "LeftLowerArm", "LeftElbow", a(0, 0, -74) },
	{ "LeftLowerArm", "LeftHand", "LeftWrist", a(0, 0, -10) },
	{ "LowerTorso", "RightUpperLeg", "RightHip", a(0, 0, 7) },
	{ "RightUpperLeg", "RightLowerLeg", "RightKnee", a(0, 0, -5) },
	{ "RightLowerLeg", "RightFoot", "RightAnkle", a(-62, 0, 0) },
	{ "LowerTorso", "LeftUpperLeg", "LeftHip", a(0, 0, -44) },
	{ "LeftUpperLeg", "LeftLowerLeg", "LeftKnee", a(0, 0, 66) },
	{ "LeftLowerLeg", "LeftFoot", "LeftAnkle", a(-62, 0, 0) },
}
local glader = Instance.new("Model")
glader.Name = "Glader"
local hips = rig.LowerTorso
local at = { LowerTorso = CFrame.new(0, hips.Size.Z / 2, 0) * a(-90, 0, 0) } -- the joints of the rig would undo it on the parts themselves
for _, joint in POSE do
	local from, to = rig[joint[1]], rig[joint[2]]
	at[to.Name] = at[from.Name] * from[joint[3] .. "RigAttachment"].CFrame * joint[4] * to[joint[3] .. "RigAttachment"].CFrame:Inverse()
end
local function plain(part: BasePart)
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
end
local function add(name: string, size: Vector3, at: CFrame, color: Color3): Part
	local part = Instance.new("Part")
	part.Name, part.Size, part.CFrame, part.Color = name, size, at, color
	part.Material = Enum.Material.Fabric
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	plain(part)
	part.Parent = glader
	return part
end
for _, accessory in rig:GetChildren() do
	if accessory:IsA("Accessory") then
		local handle = accessory:FindFirstChild("Handle") :: BasePart
		for _, mine in handle:GetChildren() do
			local theirs = mine:IsA("Attachment") and rig.Head:FindFirstChild(mine.Name)
			if theirs then
				at.Hair = at.Head * theirs.CFrame * mine.CFrame:Inverse()
			end
		end
		local copy = handle:Clone()
		copy.Name = "Hair"
		copy.CFrame = at.Hair
		copy:ClearAllChildren()
		if copy:IsA("MeshPart") then
			copy.TextureID = "" -- too clean and bright for somebody who has lain here for years
		end
		copy.Material = Enum.Material.Fabric
		copy.Color = rgb(74, 60, 45)
		plain(copy)
		copy.Parent = glader
	end
end
for _, part in rig:GetChildren() do
	if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
		local copy = part:Clone()
		for _, child in copy:GetChildren() do -- keeps the shape; the face is on the ground
			if not child:IsA("SpecialMesh") then
				child:Destroy()
			end
		end
		copy.CFrame = at[part.Name]
		copy.Color = COLORS[part.Name] or TROUSERS
		if copy:IsA("MeshPart") then
			copy.TextureID = ""
		end
		if COLORS[part.Name] ~= SKIN then
			copy.Material = Enum.Material.Fabric
		end
		plain(copy)
		copy.Parent = glader
	end
end
local chest = rig.UpperTorso
add("Strap", V(0.22, chest.Size.Y * 1.2, 0.06), at.UpperTorso * CFrame.new(0, 0, chest.Size.Z / 2 + 0.02) * a(0, 0, 32), rgb(58, 44, 30))
add("Satchel", V(1.25, 0.42, 0.95), CFrame.new(1.45, 0.21, 0.5) * a(0, 24, 0), rgb(84, 64, 42))
add("Flap", V(1.29, 0.1, 0.62), CFrame.new(1.45, 0.45, 0.5) * a(0, 24, 0) * CFrame.new(0, 0, -0.18) * a(3, 0, 0), rgb(70, 52, 34))
local hand = at.RightHand
local sheet = add("Taken", V(1.7, 0.03, 1.7), CFrame.new(hand.Position.X - 0.1, 0.07, hand.Position.Z - 0.75) * a(0, 13, 0), rgb(200, 180, 140))
sheet.Transparency = 0
local drawing = Instance.new("Decal")
drawing.Face = Enum.NormalId.Top
drawing.Texture = "rbxassetid://99382629503126"
drawing.Parent = sheet
rig:Destroy()
glader.WorldPivot = CFrame.identity
glader.Parent = folder
folder.Parent = ServerStorage
return table.concat(painted, ", ")
