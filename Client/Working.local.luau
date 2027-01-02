--!strict
-- The body at work. This player: a prompt being held turns them to the work and plays its animation; walking away stops it.
-- Everybody: whoever plays a work animation gets its tool in the hand, and every blow its sound and its chips.
local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Props = require(Shared:WaitForChild("Props"))
local Works = require(Shared:WaitForChild("Works"))

local HEAR = 70
local FLAT = Vector3.new(1, 0, 1)

local player = Players.LocalPlayer
local animations = ReplicatedStorage:WaitForChild("WorkAnimations")
local random = Random.new()

-- ahead of time, or the first blow of each work comes late
task.spawn(function()
	ContentProvider:PreloadAsync(animations:GetChildren())
end)

---------------------------------------------------------------- blows

local loose = Instance.new("Folder")
loose.Name = "WorkEffects"
loose.Parent = workspace

local function play(mark: Works.Mark, position: Vector3)
	local place = Instance.new("Attachment")
	place.WorldPosition = position
	place.Parent = workspace.Terrain
	local sound = Instance.new("Sound")
	sound.SoundId = "rbxassetid://" .. mark.sound
	sound.PlaybackRegionsEnabled = true
	sound.PlaybackRegion = mark.parts[random:NextInteger(1, #mark.parts)]
	sound.Volume = mark.volume * random:NextNumber(0.85, 1.1)
	sound.PlaybackSpeed = (mark.pitch or 1) * random:NextNumber(0.94, 1.06)
	sound.RollOffMaxDistance = HEAR
	sound.RollOffMinDistance = 8
	sound.Parent = place
	sound:Play()
	Debris:AddItem(place, 4)
end

local function throw(mark: Works.Mark, position: Vector3, towards: Vector3)
	local chips = mark.chips
	if not chips then
		return
	end
	for _ = 1, chips.count do
		local chip = Instance.new("Part")
		local size = chips.size * random:NextNumber(0.5, 1.4)
		chip.Size = Vector3.new(size, size * 0.35, size * random:NextNumber(0.6, 1.6))
		chip.Color = chips.color:Lerp(Color3.new(), random:NextNumber(0, 0.3))
		chip.Material = chips.material
		chip.CanTouch = false
		chip.CanQuery = false
		chip.CanCollide = false
		chip.CastShadow = false
		chip.CFrame = CFrame.new(position) * CFrame.Angles(random:NextNumber(0, 6), random:NextNumber(0, 6), 0)
		chip.AssemblyLinearVelocity = (towards + random:NextUnitVector() * 0.7 + Vector3.new(0, 1.1, 0)) * (chips.speed or 8)
		chip.AssemblyAngularVelocity = random:NextUnitVector() * 25
		chip.Parent = loose
		TweenService:Create(chip, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.45), { Size = Vector3.zero }):Play()
		Debris:AddItem(chip, 0.9)
	end
end

---------------------------------------------------------------- everybody

local function fasten(model: Model, part: BasePart, offset: CFrame): Weld
	model:PivotTo(part.CFrame * offset)
	local weld = Instance.new("Weld")
	weld.Part0 = part
	weld.Part1 = model.PrimaryPart
	weld.C0 = offset
	weld.Parent = model.PrimaryPart
	model.Parent = loose
	return weld
end

local HOLD = CFrame.new(0, -0.35, -1.45) -- as in Server/Carrying
local LEVEL = CFrame.new(0.08, -0.06, -0.5) * CFrame.Angles(0, 0, math.rad(-127)) -- upright in a left hand that is held up, as in Work_Eat
-- how what is held moves, from how far through the gesture it is (0 to 1 and back to 0)
local TILTS: { [string]: (number) -> CFrame } = {
	Place = function(u)
		return CFrame.new(0, -0.35 * u, -0.55 * u) * CFrame.Angles(-0.25 * u, 0, 0)
	end,
	Pour = function(u)
		return CFrame.new(0, 0.25 * u, -0.5 * u) * CFrame.Angles(-1.75 * u, 0, 0)
	end,
	Fill = function(u)
		return CFrame.new(0, -1.1 * u, -0.45 * u) * CFrame.Angles(-0.8 * u, 0, 0)
	end,
}

local function pouring(core: BasePart): ParticleEmitter
	local lip = Instance.new("Attachment")
	lip.Position = Vector3.new(0, 0.6, -0.7)
	lip.Parent = core
	local water = Instance.new("ParticleEmitter")
	water.Texture = "rbxasset://textures/particles/smoke_main.dds"
	water.Color = ColorSequence.new(Color3.fromRGB(150, 176, 182))
	water.LightInfluence = 1
	water.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.28), NumberSequenceKeypoint.new(1, 0.5) })
	water.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	water.Lifetime = NumberRange.new(0.45, 0.6)
	water.Rate = 70
	water.Speed = NumberRange.new(1, 2)
	water.SpreadAngle = Vector2.new(10, 10)
	water.Acceleration = Vector3.new(0, -26, 0)
	water.Enabled = false
	water.Parent = lip
	return water
end

local function perform(character: Model, humanoid: Humanoid, track: AnimationTrack, work: Works.Work)
	local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local right = character:FindFirstChild("RightHand") :: BasePart?
	local left = character:FindFirstChild("LeftHand") :: BasePart?
	local chest = character:FindFirstChild("UpperTorso") :: BasePart?
	if not root or not right or not left or not chest then
		return
	end
	local own = character == player.Character
	local shown: { Model } = {}
	local function show(name: string): Model
		local model = Props.build(name)
		table.insert(shown, model)
		return model
	end

	-- where the blow lands, from the hand
	local tip: Vector3? = nil
	if work.tool then
		fasten(show(work.tool), right, CFrame.identity)
		tip = Props.ITEMS[work.tool].tip
	end
	if work.left then
		fasten(show(work.left), left, LEVEL)
	end
	if work.piece then
		local piece = show(work.piece)
		local core = piece.PrimaryPart :: BasePart
		core.Anchored = true
		piece:PivotTo(root.CFrame * CFrame.new(-0.2, 0.15, work.focus.Z - 0.05) * CFrame.Angles(math.pi / 2, 0, 0))
		piece.Parent = loose
	end

	local carried: Model? = nil
	for _, child in character:GetChildren() do
		if child:IsA("Model") and child:FindFirstChild("Core") then
			carried = child
		end
	end
	local weld: Weld? = nil
	local rest = HOLD
	if work.holds then
		weld = fasten(show(work.holds), chest, HOLD)
	elseif work.tilt and carried then
		weld = (carried:FindFirstChild("Core") :: BasePart):FindFirstChild("Hold") :: Weld?
	end
	local water = if weld and work.tilt == "Pour" then pouring(weld.Part1 :: BasePart) else nil
	local function hide(hidden: boolean)
		if not work.free then
			return
		end
		for _, control in humanoid:GetChildren() do
			if control:IsA("IKControl") and control.Name:find("^Carry") then
				control.Enabled = not hidden
			end
		end
		for _, piece in if carried then carried:GetChildren() else {} do
			if piece:IsA("BasePart") then
				piece.LocalTransparencyModifier = if hidden then 1 else 0
			end
		end
	end
	hide(true)

	local connections: { RBXScriptConnection } = {}
	for name, mark in work.marks do
		table.insert(connections, track:GetMarkerReachedSignal(name):Connect(function()
			local camera = workspace.CurrentCamera
			if not camera or (camera.CFrame.Position - root.Position).Magnitude > HEAR then
				return
			end
			local at = if tip then right.CFrame * tip else root.CFrame * Vector3.new(0, right.Position.Y - root.Position.Y, work.focus.Z)
			play(mark, at)
			throw(mark, at, -root.CFrame.LookVector * 0.6)
			if own then
				player:SetAttribute("Strike", ((player:GetAttribute("Strike") or 0) :: number) + 1)
				if mark.shake then
					humanoid.CameraOffset = Vector3.new(0, -mark.shake, 0)
					TweenService:Create(humanoid, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CameraOffset = Vector3.zero }):Play()
				end
			end
		end))
	end
	if weld and work.tilt then
		local tilt, began = TILTS[work.tilt], os.clock()
		table.insert(connections, RunService.PreRender:Connect(function()
			local u = math.clamp((os.clock() - began) / 0.45, 0, 1)
			u = u * u * (3 - 2 * u)
			local sway = 0.04 * math.sin((os.clock() - began) * 5) * u
			weld.C0 = rest * tilt(u) * CFrame.Angles(0, 0, sway)
			if water then
				water.Enabled = u > 0.75
			end
		end))
	end

	track.Stopped:Once(function()
		for _, connection in connections do
			connection:Disconnect()
		end
		hide(false)
		if water and water.Parent then
			(water.Parent :: Instance):Destroy()
		end
		for _, model in shown do
			model:Destroy()
		end
		if weld and weld.Parent and not work.holds then
			TweenService:Create(weld, TweenInfo.new(0.25, Enum.EasingStyle.Quad), { C0 = rest }):Play()
		end
	end)
end

local function watch(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	local animator = humanoid and humanoid:WaitForChild("Animator", 10) :: Animator?
	if not humanoid or not animator then
		return
	end
	animator.AnimationPlayed:Connect(function(track)
		local animation = track.Animation
		if not animation then
			return
		end
		for _, known in animations:GetChildren() do
			if known:IsA("Animation") and known.AnimationId == animation.AnimationId then
				for _, work in Works do
					if work.animation == known.Name and (work.animation ~= "Work_Lean" or work == Works[character:GetAttribute("Leaning") or ""]) then
						perform(character, humanoid, track, work)
						return
					end
				end
			end
		end
	end)
end

local function onPlayer(other: Player)
	other.CharacterAdded:Connect(watch)
	if other.Character then
		watch(other.Character)
	end
end
Players.PlayerAdded:Connect(onPlayer)
for _, other in Players:GetPlayers() do
	task.spawn(onPlayer, other)
end

---------------------------------------------------------------- this player

local tracks: { [string]: AnimationTrack } = {}
player.CharacterAdded:Connect(function()
	table.clear(tracks)
end)

local stop: (() -> ())? = nil

-- in front of the work, at arm's length from it, facing it
local function stance(prompt: ProximityPrompt, work: Works.Work, root: BasePart): CFrame?
	if prompt:GetAttribute("Own") then
		return nil -- what is in the pocket is not anywhere to stand at
	end
	local place = prompt.Parent
	local part = if place and place:IsA("Attachment") then place.Parent else place
	if not part or not part:IsA("BasePart") then
		return nil
	end
	local position = root.Position
	local point = if place and place:IsA("Attachment") then place.WorldPosition else part.Position
	if not work.exact then
		local reach = part.Size / 2
		point = part.CFrame:PointToWorldSpace(part.CFrame:PointToObjectSpace(position):Max(-reach):Min(reach))
	end
	local side = place and place:GetAttribute("Side") :: Vector3?
	local away = side or (position - point) * FLAT
	if away.Magnitude < 0.3 then
		away = -root.CFrame.LookVector * FLAT
	end
	local facing = CFrame.lookAlong(Vector3.zero, -away.Unit)
	local at = point * FLAT - facing:VectorToWorldSpace(work.focus * FLAT)
	if (at - position * FLAT).Magnitude > 9 then
		return facing + position
	end
	return facing + Vector3.new(at.X, position.Y, at.Z)
end

ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt, who)
	local name = prompt:GetAttribute("Work") :: string?
	local work = name and Works[name]
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	local root = humanoid and humanoid.RootPart
	if who ~= player or not name or not work or not character or not humanoid or not animator or not root then
		return
	end
	if stop then
		stop()
	end
	local track = tracks[work.animation]
	if not track then
		track = animator:LoadAnimation(animations:WaitForChild(work.animation) :: Animation)
		tracks[work.animation] = track
	end
	character:SetAttribute("Leaning", name)

	local target = stance(prompt, work, root)
	local start, began, walked = root.CFrame, os.clock(), 0
	humanoid.AutoRotate = false
	local moving = RunService.PreSimulation:Connect(function(delta)
		local passed = os.clock() - began
		if passed < 0.25 then
			if target then
				local u = passed / 0.25
				root.CFrame = start:Lerp(target, u * u * (3 - 2 * u))
				root.AssemblyLinearVelocity = Vector3.zero
			end
		elseif passed > 0.5 and humanoid.MoveDirection.Magnitude > 0.2 then
			walked += delta
			if walked > 0.12 then
				prompt:InputHoldEnd()
			end
		else
			walked = 0
		end
	end)
	-- what stands at the spot is placed from the body, so the body gets there first
	local playing = task.delay(if work.piece then 0.26 else 0.08, function()
		track:Play(0.18)
	end)
	stop = function()
		stop = nil
		moving:Disconnect()
		if coroutine.status(playing) == "suspended" then
			task.cancel(playing)
		end
		track:Stop(0.22)
		humanoid.AutoRotate = true
	end
end)

ProximityPromptService.PromptButtonHoldEnded:Connect(function(_, who)
	if who == player and stop then
		stop()
	end
end)
player.CharacterRemoving:Connect(function()
	if stop then
		stop()
	end
end)
