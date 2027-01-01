--!strict
-- What players carry in their hands: one thing at a time, held with both. Put down, it stays on the ground for anyone to take.
-- Others read it from the attribute "Carrying" on the Player.
local Players = game:GetService("Players")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Props = require(ReplicatedStorage.Shared.Props)

local Carrying = {}

local HOLD = CFrame.new(0, -0.35, -1.45) -- from the chest
local ON_GROUND_FOR = 120

local held: { [Player]: Model } = {}

local function build(name: string): Model
	local item = Props.ITEMS[name]
	local model = Props.build(name)
	local reach = item.grip or 0.8
	for side, x in { Left = -reach, Right = reach } do
		local grip = Instance.new("Attachment")
		grip.Name = side .. "Grip"
		grip.Position = Vector3.new(x, -0.25, 0.1)
		grip.Parent = model.PrimaryPart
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
	local weld = core:FindFirstChild("Hold")
	if weld then
		weld:Destroy()
	end
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { character }
	local root = character:GetPivot()
	local ahead = root * CFrame.new(0, 0, -2)
	local ground = workspace:Raycast(ahead.Position, Vector3.new(0, -30, 0), params)
	local box, size = model:GetBoundingBox()
	local base = size.Y / 2 - core.CFrame:ToObjectSpace(box).Y -- how far the origin is above what it stands on
	core.Anchored = true
	model.Parent = workspace
	model:PivotTo(CFrame.new(if ground then ground.Position + Vector3.new(0, base, 0) else ahead.Position) * root.Rotation)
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
