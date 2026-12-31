--!strict
-- What players carry in their hands: one thing at a time, held with both. Put down, it stays on the ground for anyone to take.
-- Others read it from the attribute "Carrying" on the Player.
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")

local Carrying = {}

local HOLD = CFrame.new(0, -0.35, -1.45) -- from the chest
local ON_GROUND_FOR = 120

type Piece = { shape: Enum.PartType?, size: Vector3, at: CFrame?, color: Color3, material: Enum.Material }
type Item = { pieces: { Piece }, grip: number, uses: number? } -- grip: how far each hand is from the middle

local rgb, v3, at, turn = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local WOOD, PLANKS, METAL, FABRIC = Enum.Material.Wood, Enum.Material.WoodPlanks, Enum.Material.CorrodedMetal, Enum.Material.Fabric
local CYLINDER, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
local UPRIGHT = turn(0, 0, math.pi / 2)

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
	Planks = {
		grip = 1,
		pieces = {
			{ size = v3(5.4, 0.18, 0.95), at = at(0, -0.2, 0), color = board, material = PLANKS },
			{ size = v3(5.1, 0.18, 0.95), at = at(0.12, 0, 0.04) * turn(0, 0.03, 0), color = rgb(138, 108, 72), material = PLANKS },
			{ size = v3(5.3, 0.18, 0.9), at = at(-0.1, 0.2, -0.05) * turn(0, -0.04, 0), color = board, material = PLANKS },
		},
	},
}

local held: { [Player]: Model } = {}

local function build(name: string): Model
	local item = ITEMS[name]
	local model = Instance.new("Model")
	model.Name = name
	local core = Instance.new("Part")
	core.Name = "Core"
	core.Size = v3(0.2, 0.2, 0.2)
	core.Transparency = 1
	core.Parent = model
	model.PrimaryPart = core
	for _, piece in item.pieces do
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
	for side, x in { Left = -item.grip, Right = item.grip } do
		local grip = Instance.new("Attachment")
		grip.Name = side .. "Grip"
		grip.Position = v3(x, -0.25, 0.1)
		grip.Parent = core
	end
	model:SetAttribute("Uses", item.uses or 1)
	return model
end

local function release(player: Player): Model?
	local model = held[player]
	held[player] = nil
	player:SetAttribute("Carrying", nil)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		for _, control in humanoid:GetChildren() do
			if control:IsA("IKControl") and control.Name:find("^Carry") then
				control:Destroy()
			end
		end
	end
	return model
end

function Carrying.get(player: Player): string?
	return player:GetAttribute("Carrying") :: string?
end

local function hold(player: Player, model: Model): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local chest = character and character:FindFirstChild("UpperTorso") :: BasePart?
	local core = model.PrimaryPart
	if held[player] or not character or not humanoid or not chest or not core or humanoid.Health <= 0 then
		return false
	end
	core.Anchored = false
	model:PivotTo(chest.CFrame * HOLD)
	local weld = Instance.new("Weld")
	weld.Name = "Hold"
	weld.Part0 = chest
	weld.Part1 = core
	weld.C0 = HOLD
	weld.Parent = core
	model.Parent = character
	for _, side in { "Left", "Right" } do
		local control = Instance.new("IKControl")
		control.Name = "Carry" .. side
		control.Type = Enum.IKControlType.Position
		control.ChainRoot = character:FindFirstChild(side .. "UpperArm")
		control.EndEffector = character:FindFirstChild(side .. "Hand")
		control.Target = core:FindFirstChild(side .. "Grip")
		control.SmoothTime = 0.12
		control.Parent = humanoid
	end
	held[player] = model
	player:SetAttribute("Carrying", model.Name)
	return true
end

function Carrying.give(player: Player, name: string): boolean
	return hold(player, build(name))
end

-- takes one use of what the player carries; the thing goes with the last one
function Carrying.use(player: Player)
	local model = held[player]
	if not model then
		return
	end
	local left = (model:GetAttribute("Uses") :: number) - 1
	model:SetAttribute("Uses", left)
	if left <= 0 then
		release(player)
		model:Destroy()
	end
end

-- onto the ground in front of the player; returns it so that it can be offered to others
function Carrying.putDown(player: Player): Model?
	local character = player.Character
	local model = release(player)
	local core = model and model.PrimaryPart
	if not model or not core or not character then
		if model then
			model:Destroy()
		end
		return nil
	end
	local hold = core:FindFirstChild("Hold")
	if hold then
		hold:Destroy()
	end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character }
	local root = character:GetPivot()
	local ahead = root * CFrame.new(0, 0, -2)
	local ground = workspace:Raycast(ahead.Position, v3(0, -30, 0), params)
	local _, size = model:GetBoundingBox()
	core.Anchored = true
	model.Parent = workspace
	model:PivotTo(CFrame.new(if ground then ground.Position + v3(0, size.Y / 2, 0) else ahead.Position) * root.Rotation)
	Debris:AddItem(model, ON_GROUND_FOR)
	return model
end

function Carrying.pickUp(player: Player, model: Model): boolean
	if held[player] or not model.Parent then
		return false
	end
	local copy = build(model.Name) -- a fresh one, so the clean-up of the old one cannot take it from the hands
	copy:SetAttribute("Uses", model:GetAttribute("Uses"))
	if not hold(player, copy) then
		copy:Destroy()
		return false
	end
	model:Destroy()
	return true
end

Players.PlayerRemoving:Connect(function(player)
	held[player] = nil
end)

return Carrying
