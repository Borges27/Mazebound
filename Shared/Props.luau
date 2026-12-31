--!strict
-- Things made of a few parts: what players carry, the tools in their hands and what fills the stores.
-- Tools point along -z from the fist, with the edge or the teeth towards -y.
local Props = {}

type Piece = { shape: Enum.PartType?, size: Vector3, at: CFrame?, color: Color3, material: Enum.Material }
export type Item = { pieces: { Piece }, grip: number?, uses: number? } -- grip: how far each hand is from the middle

local rgb, v3, at, turn = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local WOOD, PLANKS, METAL, FABRIC = Enum.Material.Wood, Enum.Material.WoodPlanks, Enum.Material.CorrodedMetal, Enum.Material.Fabric
local CYLINDER, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
local UPRIGHT = turn(0, 0, math.pi / 2)
local ALONG = turn(0, math.pi / 2, 0)
local STONE = Enum.Material.Slate

local function basket(color: Color3, size: number): Item
	local pieces: { Piece } = {
		{ shape = CYLINDER, size = v3(0.9, 1.7, 1.7), at = UPRIGHT, color = rgb(122, 92, 58), material = PLANKS },
		{ shape = CYLINDER, size = v3(0.12, 1.85, 1.85), at = at(0, 0.42, 0) * UPRIGHT, color = rgb(94, 70, 44), material = WOOD },
	}
	for i, spot in { v3(-0.4, 0.5, 0.2), v3(0.35, 0.52, 0.3), v3(0.05, 0.6, -0.35), v3(-0.35, 0.46, -0.4), v3(0.5, 0.45, -0.2) } do
		local s = size * (0.85 + 0.1 * (i % 4))
		table.insert(pieces, { shape = BALL, size = v3(s, s, s), at = at(spot), color = color:Lerp(rgb(60, 50, 30), 0.08 * (i % 3)), material = FABRIC })
	end
	return { pieces = pieces, grip = 0.9 }
end

local function vessel(body: Color3, content: Color3): Item
	return {
		grip = 0.85,
		pieces = {
			{ shape = CYLINDER, size = v3(1.3, 1.5, 1.5), at = UPRIGHT, color = body, material = METAL },
			{ shape = CYLINDER, size = v3(0.06, 1.34, 1.34), at = at(0, 0.64, 0) * UPRIGHT, color = content, material = Enum.Material.SmoothPlastic },
		},
	}
end

local bark = rgb(92, 72, 52)
local board = rgb(150, 118, 78)
local water = vessel(rgb(112, 110, 104), rgb(74, 96, 100))
water.uses = 3

local ITEMS: { [string]: Item } = {
	Vegetables = basket(rgb(168, 104, 48), 0.6),
	Berries = basket(rgb(96, 36, 52), 0.42),
	Herbs = basket(rgb(86, 110, 62), 0.6),
	Stew = vessel(rgb(52, 50, 48), rgb(116, 72, 40)),
	Water = water,
	Firewood = {
		grip = 0.8,
		pieces = {
			{ shape = CYLINDER, size = v3(2.6, 0.5, 0.5), at = at(0, -0.2, -0.28), color = bark, material = WOOD },
			{ shape = CYLINDER, size = v3(2.4, 0.46, 0.46), at = at(0.1, -0.2, 0.24) * turn(0, 0.06, 0), color = bark, material = WOOD },
			{ shape = CYLINDER, size = v3(2.7, 0.52, 0.52), at = at(-0.08, 0.22, 0) * turn(0, -0.08, 0), color = rgb(104, 84, 60), material = WOOD },
			{ shape = CYLINDER, size = v3(2.2, 0.36, 0.36), at = at(0.12, 0.5, 0.26) * turn(0, 0.12, 0.05), color = bark, material = WOOD },
		},
	},
	Log = { grip = 1, pieces = { { shape = CYLINDER, size = v3(5.2, 1.05, 1.05), color = bark, material = WOOD } } },
	Axe = {
		pieces = {
			{ shape = CYLINDER, size = v3(1.5, 0.15, 0.17), at = at(0, 0, 0.45) * ALONG, color = rgb(140, 104, 66), material = WOOD },
			{ shape = CYLINDER, size = v3(1.3, 0.13, 0.17), at = at(0, 0.02, -0.85) * ALONG, color = rgb(148, 112, 72), material = WOOD },
			{ size = v3(0.2, 0.42, 0.34), at = at(0, 0, -1.35), color = rgb(72, 70, 68), material = METAL },
			{ size = v3(0.13, 0.36, 0.42), at = at(0, -0.34, -1.37), color = rgb(96, 94, 92), material = Enum.Material.Metal },
			{ size = v3(0.05, 0.14, 0.56), at = at(0, -0.56, -1.38), color = rgb(178, 178, 174), material = Enum.Material.Metal },
		},
	},
	Saw = {
		pieces = {
			{ size = v3(0.14, 0.62, 0.16), color = rgb(116, 78, 46), material = WOOD },
			{ size = v3(0.14, 0.16, 0.42), at = at(0, 0.27, -0.2), color = rgb(116, 78, 46), material = WOOD },
			{ size = v3(0.14, 0.16, 0.42), at = at(0, -0.25, -0.2), color = rgb(108, 72, 42), material = WOOD },
			{ size = v3(0.04, 0.62, 1.1), at = at(0, 0, -0.92), color = rgb(150, 146, 140), material = Enum.Material.Metal },
			{ size = v3(0.04, 0.46, 1), at = at(0, -0.08, -1.95), color = rgb(146, 140, 132), material = Enum.Material.Metal },
			{ size = v3(0.05, 0.05, 2.05), at = at(0, -0.3, -1.42), color = rgb(196, 194, 188), material = Enum.Material.Metal },
		},
	},
	Hammer = {
		pieces = {
			{ shape = CYLINDER, size = v3(1.35, 0.14, 0.16), at = at(0, 0, -0.35) * ALONG, color = rgb(138, 100, 62), material = WOOD },
			{ size = v3(0.2, 0.3, 0.22), at = at(0, 0, -0.98), color = rgb(76, 74, 72), material = METAL },
			{ shape = CYLINDER, size = v3(0.24, 0.27, 0.27), at = at(0, -0.24, -0.98) * UPRIGHT, color = rgb(130, 128, 124), material = Enum.Material.Metal },
			{ size = v3(0.16, 0.3, 0.09), at = at(0, 0.27, -0.95) * turn(-0.35, 0, 0), color = rgb(88, 86, 84), material = METAL },
		},
	},
	Ladle = {
		pieces = {
			{ shape = CYLINDER, size = v3(1.9, 0.11, 0.11), at = at(0, 0, -0.6) * ALONG, color = rgb(132, 98, 62), material = WOOD },
			{ shape = BALL, size = v3(0.4, 0.4, 0.4), at = at(0, 0, -1.6), color = rgb(122, 88, 54), material = WOOD },
		},
	},
	Pestle = {
		pieces = {
			{ shape = CYLINDER, size = v3(0.75, 0.2, 0.2), at = at(0, 0, -0.18) * ALONG, color = rgb(132, 128, 120), material = STONE },
			{ shape = BALL, size = v3(0.32, 0.32, 0.32), at = at(0, 0, -0.55), color = rgb(120, 116, 108), material = STONE },
		},
	},
	Charcoal = {
		pieces = { { shape = CYLINDER, size = v3(0.6, 0.1, 0.1), at = at(0, 0, -0.18) * ALONG, color = rgb(34, 32, 32), material = Enum.Material.Slate } },
	},
	Spoon = {
		pieces = {
			{ shape = CYLINDER, size = v3(0.72, 0.07, 0.07), at = at(0, 0, -0.22) * ALONG, color = rgb(140, 106, 70), material = WOOD },
			{ shape = BALL, size = v3(0.18, 0.18, 0.18), at = at(0, 0, -0.64), color = rgb(116, 72, 40), material = WOOD },
		},
	},
	Bandage = {
		pieces = {
			{ shape = CYLINDER, size = v3(0.42, 0.4, 0.4), at = at(0, 0, -0.15), color = rgb(206, 196, 174), material = FABRIC },
			{ size = v3(0.34, 0.04, 0.9), at = at(-0.05, 0.16, -0.5) * turn(0.2, 0.3, 0), color = rgb(214, 205, 184), material = FABRIC },
		},
	},
	Bowl = {
		pieces = {
			{ shape = CYLINDER, size = v3(0.24, 0.72, 0.72), at = UPRIGHT, color = rgb(118, 84, 52), material = WOOD },
			{ shape = CYLINDER, size = v3(0.1, 0.42, 0.42), at = at(0, -0.15, 0) * UPRIGHT, color = rgb(100, 70, 44), material = WOOD },
			{ shape = CYLINDER, size = v3(0.05, 0.6, 0.6), at = at(0, 0.11, 0) * UPRIGHT, color = rgb(116, 72, 40), material = Enum.Material.SmoothPlastic },
		},
	},
	Mortar = {
		pieces = {
			{ shape = CYLINDER, size = v3(0.6, 0.85, 0.85), at = at(0, 0.3, 0) * UPRIGHT, color = rgb(118, 114, 106), material = STONE },
			{ shape = CYLINDER, size = v3(0.04, 0.66, 0.66), at = at(0, 0.6, 0) * UPRIGHT, color = rgb(66, 80, 48), material = Enum.Material.Grass },
		},
	},
	Pot = {
		pieces = {
			{ shape = BALL, size = v3(2, 2, 2), color = rgb(40, 39, 39), material = Enum.Material.Metal },
			{ shape = CYLINDER, size = v3(0.5, 1.9, 1.9), at = at(0, 0.62, 0) * UPRIGHT, color = rgb(46, 44, 43), material = Enum.Material.Metal },
			{ shape = CYLINDER, size = v3(0.06, 1.6, 1.6), at = at(0, 0.87, 0) * UPRIGHT, color = rgb(92, 58, 34), material = Enum.Material.SmoothPlastic },
		},
	},
	Stick = { pieces = { { shape = CYLINDER, size = v3(2.6, 0.48, 0.48), color = bark, material = WOOD } } },
	Trunk = { pieces = { { shape = CYLINDER, size = v3(5.2, 0.95, 0.95), color = bark, material = WOOD } } },
	Bunch = {
		pieces = {
			{ shape = BALL, size = v3(0.5, 0.5, 0.5), at = at(0, 0.24, 0.12), color = rgb(82, 108, 58), material = Enum.Material.Grass },
			{ shape = BALL, size = v3(0.42, 0.42, 0.42), at = at(0.12, 0.2, -0.2), color = rgb(98, 122, 70), material = Enum.Material.Grass },
			{ shape = CYLINDER, size = v3(0.5, 0.16, 0.16), at = at(0, 0.1, 0.5) * ALONG, color = rgb(112, 98, 62), material = FABRIC },
		},
	},
	Bottle = {
		pieces = {
			{ shape = CYLINDER, size = v3(0.5, 0.36, 0.36), at = at(0, 0.25, 0) * UPRIGHT, color = rgb(94, 74, 44), material = Enum.Material.Glass },
			{ shape = CYLINDER, size = v3(0.2, 0.17, 0.17), at = at(0, 0.58, 0) * UPRIGHT, color = rgb(104, 84, 52), material = Enum.Material.Glass },
			{ shape = CYLINDER, size = v3(0.12, 0.19, 0.19), at = at(0, 0.72, 0) * UPRIGHT, color = rgb(158, 124, 84), material = WOOD },
			{ shape = CYLINDER, size = v3(0.2, 0.38, 0.38), at = at(0, 0.24, 0) * UPRIGHT, color = rgb(196, 180, 146), material = FABRIC },
		},
	},
	Planks = {
		grip = 1,
		pieces = {
			{ size = v3(5.4, 0.18, 0.95), at = at(0, -0.2, 0), color = board, material = PLANKS },
			{ size = v3(5.1, 0.18, 0.95), at = at(0.12, 0, 0.04) * turn(0, 0.03, 0), color = rgb(138, 108, 72), material = PLANKS },
			{ size = v3(5.3, 0.18, 0.9), at = at(-0.1, 0.2, -0.05) * turn(0, -0.04, 0), color = board, material = PLANKS },
		},
	},
}

Props.ITEMS = ITEMS

-- a model around an invisible core, everything welded to it and out of the way of physics and clicks
function Props.build(name: string): Model
	local model = Instance.new("Model")
	model.Name = name
	local core = Instance.new("Part")
	core.Name = "Core"
	core.Size = v3(0.2, 0.2, 0.2)
	core.Transparency = 1
	core.Parent = model
	model.PrimaryPart = core
	for _, piece in ITEMS[name].pieces do
		local part = Instance.new("Part")
		part.Shape = piece.shape or Enum.PartType.Block
		part.Size = piece.size
		part.CFrame = piece.at or CFrame.identity
		part.Color = piece.color
		part.Material = piece.material
		part.Parent = model
	end
	for _, part in model:GetChildren() do
		local piece = part :: BasePart
		piece.CanCollide = false
		piece.CanTouch = false
		piece.CanQuery = false
		piece.Massless = true
		if piece ~= core then
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = core
			weld.Part1 = piece
			weld.Parent = piece
		end
	end
	return model
end

return Props
