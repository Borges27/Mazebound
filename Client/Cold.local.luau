--!strict
-- The cold as it is seen: breath in the night air, people who hug themselves and shiver, and frost on the ground.
-- How cold each player is comes from the server (Server/Warmth, by Shared/Cold).
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Cold = require(Shared:WaitForChild("Cold"))
local Daylight = require(Shared:WaitForChild("Daylight"))

local SEEN = 90 -- studs; farther away nobody can tell
local BREATH = 3.4 -- seconds between two; the colder, the faster
local HUG = { -- the arms across the chest, as joint turns
	RightShoulder = CFrame.Angles(math.rad(48), math.rad(38), 0),
	LeftShoulder = CFrame.Angles(math.rad(42), math.rad(-38), 0),
	RightElbow = CFrame.Angles(math.rad(98), 0, 0),
	LeftElbow = CFrame.Angles(math.rad(104), 0, 0),
}
local SHAKEN = { RightShoulder = 1, LeftShoulder = 1, Neck = 0.7, Waist = 0.35 }
local TINTS = { -- of what this player sees, by level
	[0] = { saturation = 0, tint = Color3.new(1, 1, 1) },
	{ saturation = -0.06, tint = Color3.fromRGB(244, 248, 255) },
	{ saturation = -0.18, tint = Color3.fromRGB(226, 236, 252) },
	{ saturation = -0.38, tint = Color3.fromRGB(202, 218, 246) },
}

local me = Players.LocalPlayer

---------------------------------------------------------------- people

type Body = { joints: { [string]: any }, breath: ParticleEmitter, animator: Animator?, hug: number, nextBreath: number, seed: number }
local bodies: { [Player]: Body } = {}

local function breathOf(head: BasePart): ParticleEmitter
	local mouth = Instance.new("Attachment")
	mouth.Name = "Breath"
	mouth.CFrame = CFrame.new(0, -head.Size.Y * 0.22, -head.Size.Z * 0.6) * CFrame.Angles(math.rad(-90), 0, 0) -- up is forward
	local breath = Instance.new("ParticleEmitter")
	breath.Texture = "rbxasset://textures/particles/smoke_main.dds"
	breath.Color = ColorSequence.new(Color3.fromRGB(214, 222, 232))
	breath.LightInfluence = 0.8
	breath.LightEmission = 0.1
	breath.Size = NumberSequence.new(0.25, 1.5)
	breath.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.86), NumberSequenceKeypoint.new(0.3, 0.84), NumberSequenceKeypoint.new(1, 1) })
	breath.Lifetime = NumberRange.new(0.9, 1.5)
	breath.Speed = NumberRange.new(1.4, 2.4)
	breath.SpreadAngle = Vector2.new(9, 9)
	breath.Drag = 1.6
	breath.Acceleration = Vector3.new(0, 0.5, 0)
	breath.Rotation = NumberRange.new(0, 360)
	breath.RotSpeed = NumberRange.new(-25, 25)
	breath.Enabled = false
	breath.Parent = mouth
	mouth.Parent = head
	return breath
end

local function onCharacter(player: Player, character: Model)
	local head = character:WaitForChild("Head", 20)
	local humanoid = character:WaitForChild("Humanoid", 20)
	if not head or not head:IsA("BasePart") or not humanoid or player.Character ~= character then
		return
	end
	local joints = {}
	for _, name in { "RightShoulder", "LeftShoulder", "RightElbow", "LeftElbow", "Neck", "Waist" } do
		joints[name] = character:FindFirstChild(name, true)
	end
	bodies[player] = {
		joints = joints, breath = breathOf(head), animator = humanoid:FindFirstChildOfClass("Animator"),
		hug = 0, nextBreath = os.clock() + math.random() * BREATH, seed = math.random() * 100,
	}
end

local function onPlayer(player: Player)
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	if player.Character then
		onCharacter(player, player.Character)
	end
end
Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayer, player)
end
Players.PlayerRemoving:Connect(function(player)
	bodies[player] = nil
end)

-- the arms have something better to do
local function busy(player: Player, body: Body): boolean
	if player:GetAttribute("Carrying") or not body.animator then
		return true
	end
	for _, track in body.animator:GetPlayingAnimationTracks() do
		if track.Priority.Value >= Enum.AnimationPriority.Action.Value and track.Priority ~= Enum.AnimationPriority.Core and track.WeightTarget > 0 then
			return true
		end
	end
	return false
end

-- after the animations of the frame, and on top of them
RunService.PreSimulation:Connect(function(dt)
	local camera = workspace.CurrentCamera
	local now = os.clock()
	local night = Cold.isNight(Daylight.hour())
	for player, body in bodies do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = humanoid and humanoid.RootPart
		if not humanoid or not root or humanoid.Health <= 0 or not camera or (root.Position - camera.CFrame.Position).Magnitude > SEEN then
			continue
		end
		local level = Cold.level(player)
		if night and now >= body.nextBreath then
			body.nextBreath = now + BREATH / (1 + level * 0.3 + 2 * (1 - ((player:GetAttribute("Stamina") or 1) :: number))) * (0.85 + math.random() * 0.3)
			if player:GetAttribute("Shelter") ~= "Fire" and not player:GetAttribute("Underground") then
				body.breath:Emit(7)
			end
		end
		local hugging = level >= 2 and not player:GetAttribute("Winded") and humanoid.MoveDirection.Magnitude < 0.1 and humanoid.FloorMaterial ~= Enum.Material.Air and not busy(player, body)
		body.hug += ((if hugging then 1 else 0) - body.hug) * math.min(1, dt * 4)
		if body.hug > 0.01 then
			for name, turn in HUG do
				local joint = body.joints[name]
				if joint then
					joint.Transform = joint.Transform:Lerp(turn, body.hug)
				end
			end
		end
		if level > 0 then
			-- it comes in fits, and never quite stops when it is worst
			local fit = math.clamp(math.noise(now * 0.7, body.seed) * 2.4 + level * 0.3, 0, 1) * (0.012 + level * 0.012)
			for name, share in SHAKEN do
				local joint = body.joints[name]
				if joint then
					local t = now * 11
					joint.Transform *= CFrame.Angles(math.noise(t, body.seed, share) * fit * share * 2, 0, math.noise(t, share, body.seed) * fit * share * 2)
				end
			end
		end
	end
end)

---------------------------------------------------------------- what this player sees

local color = Instance.new("ColorCorrectionEffect")
color.Name = "ColdColor"
color.Parent = Lighting
local function tint()
	local look = TINTS[Cold.level(me)]
	TweenService:Create(color, TweenInfo.new(3), { Saturation = look.saturation, TintColor = look.tint }):Play()
end
me:GetAttributeChangedSignal("Cold"):Connect(tint)
tint()

---------------------------------------------------------------- frost on the ground, from the small hours until the sun has been up a while

local terrain = workspace.Terrain
local GROUND: { [Enum.Material]: Color3 } = {}
for _, material in { Enum.Material.Grass, Enum.Material.LeafyGrass, Enum.Material.Ground, Enum.Material.Mud } do
	GROUND[material] = terrain:GetMaterialColor(material)
end
local RIME, DEAD = Color3.fromRGB(176, 186, 190), Color3.fromRGB(112, 102, 70)

local shown = 0
while true do
	local frost = (workspace:GetAttribute("Frost") or 0) :: number
	local hour = Daylight.hour()
	local rime = if frost == 0 then 0 elseif hour >= 2 and hour < 7.5 then math.min(1, (hour - 2) / 1.5) elseif hour >= 7.5 and hour < 10.5 then (10.5 - hour) / 3 else 0
	local key = frost + rime
	if math.abs(key - shown) > 0.02 or (rime == 0 and key ~= shown) then
		shown = key
		for material, own in GROUND do
			local grass = material == Enum.Material.Grass or material == Enum.Material.LeafyGrass
			local dying = own:Lerp(DEAD, if grass then math.min(0.6, frost * 0.2) else 0)
			terrain:SetMaterialColor(material, dying:Lerp(RIME, rime * (if grass then 0.6 else 0.3)))
		end
	end
	task.wait(0.5)
end
