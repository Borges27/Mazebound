--!strict
-- The things players carry, the tools in their hands and what fills the stores.
-- The models are MeshParts in ReplicatedStorage.PropMeshes, made by Art/Props; the pivot of each is its origin.
-- Tools point along -z from the fist, with the edge or the teeth towards -y.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Props = {}

export type Item = {
	mesh: string?, -- when it is not the name of the item
	scale: Vector3?,
	grip: number?, -- how far each hand is from the middle
	uses: number?,
	out: number?, -- how far beyond the fist a tool is held
	roll: number?, -- about its length, for what has an upper side
	tip: Vector3?, -- where it meets the work, from the hand
}

local v3 = Vector3.new

local ITEMS: { [string]: Item } = {
	-- carried
	Vegetables = { grip = 0.9 },
	Berries = { grip = 0.9 },
	Herbs = { grip = 0.9 },
	Stew = { mesh = "Pot", scale = v3(0.76, 0.76, 0.76), grip = 0.8 },
	Water = { grip = 0.8, uses = 3 },
	Firewood = { grip = 0.8 },
	Log = { grip = 1 },
	Planks = { grip = 1 },
	-- tools
	Axe = { tip = v3(0, -0.62, -1.37) },
	Saw = { tip = v3(0, -0.3, -1.5) },
	Hammer = { tip = v3(0, -0.37, -0.98) },
	Ladle = { tip = v3(0, -0.15, -1.6) },
	Pestle = { tip = v3(0, 0, -0.75) },
	-- the hand is a block a stud deep: small things are larger than life and held further out, or it hides them
	Charcoal = { scale = v3(1.5, 1.5, 1.5), out = 0.25, tip = v3(0, 0, -1) },
	Spoon = { scale = v3(1.3, 1.3, 1.3), out = 0.3, roll = math.pi, tip = v3(0, 0, -1.1) },
	Bandage = { scale = v3(1.3, 1.3, 1.3), out = 0.45, tip = v3(0, 0, -0.9) },
	-- in the stores and on the tables
	Bowl = {},
	Mortar = {},
	Pot = {},
	Stick = {},
	Trunk = { mesh = "Log", scale = v3(1, 0.92, 0.92) },
	Bunch = {},
	Bottle = {},
	-- in the maze
	Scrap = { scale = v3(1.5, 1.5, 1.5) },
}
Props.ITEMS = ITEMS

-- a model around an invisible core, out of the way of physics and clicks
function Props.build(name: string): Model
	local item = ITEMS[name]
	local model = Instance.new("Model")
	model.Name = name
	local core = Instance.new("Part")
	core.Name = "Core"
	core.Size = v3(0.2, 0.2, 0.2)
	core.Transparency = 1
	local mesh = ReplicatedStorage:WaitForChild("PropMeshes"):WaitForChild(item.mesh or name):Clone() :: MeshPart
	local scale = item.scale or Vector3.one
	mesh.Size *= scale
	mesh.PivotOffset = mesh.PivotOffset.Rotation + mesh.PivotOffset.Position * scale
	mesh:PivotTo(core.CFrame * CFrame.new(0, 0, -(item.out or 0)) * CFrame.Angles(0, 0, item.roll or 0))
	for _, part in { core, mesh } :: { BasePart } do
		part.Anchored = false
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Massless = true
		part.Parent = model
	end
	model.PrimaryPart = core
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = core
	weld.Part1 = mesh
	weld.Parent = mesh
	return model
end

return Props
