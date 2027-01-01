--!strict
-- Moves the walls of the maze while it changes, and its gates, and makes it heard and felt: a rumble from the side of the maze that is moving,
-- and, close by, stone grinding on stone, dust out of the slot and a tremor.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Daylight = require(ReplicatedStorage.Shared.Daylight)
local Sliding = require(ReplicatedStorage.Shared.Sliding)

local SEEN = 500 -- studs; walls further away change without being moved
local CLOSE = 170 -- studs; within this a wall can be heard grinding
local RIGS = 4 -- walls heard at once: the closest ones
local RUMBLE, GRIND, SLAM = "rbxassetid://9114223352", "rbxassetid://9113807632", "rbxassetid://9117284446"
local SHAKE = math.rad(0.35) -- of the camera, next to a wall
local FLAT = Vector3.new(1, 0, 1)

---------------------------------------------------------------- the walls

-- home: where it stands, or where a gate is when it stops
type Wall = { part: BasePart, home: CFrame, from: CFrame, to: CFrame, kind: string, start: number, parts: { BasePart }, offsets: { CFrame }, done: boolean }
local walls: { [BasePart]: Wall } = {}

local function add(instance: Instance)
	local part = instance :: BasePart
	local from, to = part:GetAttribute("From") :: CFrame?, part:GetAttribute("To") :: CFrame?
	local kind, start = part:GetAttribute("Kind") :: string?, part:GetAttribute("Start") :: number?
	if not from or not to or not kind or not start then
		return
	end
	local home = if kind == "Sink" then from else to
	local wall: Wall = { part = part, home = home, from = from, to = to, kind = kind, start = start, parts = { part }, offsets = { CFrame.identity }, done = false }
	for _, child in part:GetDescendants() do -- the ivy, or the steel
		if child:IsA("BasePart") then
			table.insert(wall.parts, child)
			table.insert(wall.offsets, part.CFrame:ToObjectSpace(child.CFrame))
		end
	end
	walls[part] = wall
end
CollectionService:GetInstanceAddedSignal(Sliding.TAG):Connect(add)
CollectionService:GetInstanceRemovedSignal(Sliding.TAG):Connect(function(part)
	walls[part :: BasePart] = nil
end)
for _, part in CollectionService:GetTagged(Sliding.TAG) do
	add(part)
end

local function distance(wall: Wall, from: Vector3): number -- to its closest end, along the ground
	local at = wall.home:PointToObjectSpace(from)
	return Vector3.new(math.max(math.abs(at.X) - wall.part.Size.X / 2, 0), 0, math.max(math.abs(at.Z) - wall.part.Size.Z / 2, 0)).Magnitude
end

---------------------------------------------------------------- sound and dust

local stage = Instance.new("Folder")
stage.Name = "Sliding"
stage.Parent = workspace

local function wire(from: Instance, to: Instance)
	local w = Instance.new("Wire")
	w.SourceInstance, w.TargetInstance = from, to
	w.Parent = to
end
local function player(asset: string, speed: number, loop: NumberRange?, parent: Instance): AudioPlayer
	local p = Instance.new("AudioPlayer")
	p.Asset = asset
	p.PlaybackSpeed = speed
	if loop then
		p.Looping = true
		p.LoopRegion = loop
	end
	p.Parent = parent
	return p
end
local function source(name: string, size: Vector3, reach: { [number]: number }): (Part, AudioEmitter)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Transparency = 1
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
	part.Parent = stage
	local emitter = Instance.new("AudioEmitter")
	emitter:SetDistanceAttenuation(reach)
	emitter.Parent = part
	return part, emitter
end

type Rig = { part: Part, edges: { Part }, grind: AudioPlayer, slam: AudioPlayer, dust: { ParticleEmitter }, wall: Wall?, free: number }
local rigs: { Rig } = {}
for index = 1, RIGS do
	local part, emitter = source("Slot", Vector3.new(42, 1, 18), { [0] = 1, [25] = 0.8, [80] = 0.25, [CLOSE] = 0 })
	-- slowed down until a cinder block sounds like a wall; no two at the same pitch
	local grind = player(GRIND, 0.38 + index * 0.05, NumberRange.new(1, 11.5), part)
	local slam = player(SLAM, 0.55 + index * 0.04, nil, part)
	slam.Volume = 1.6
	wire(grind, emitter)
	wire(slam, emitter)
	local dust, edges = {}, {}
	for _, side in { Enum.NormalId.Front, Enum.NormalId.Back } do -- out of the slot, along both faces
		local edge = part:Clone()
		edge:ClearAllChildren()
		edge.Size = Vector3.new(40, 0.5, 1)
		edge.Parent = stage
		table.insert(edges, edge)
		local cloud = Instance.new("ParticleEmitter")
		cloud.Texture = "rbxasset://textures/particles/smoke_main.dds"
		cloud.Color = ColorSequence.new(Color3.fromRGB(196, 182, 156))
		cloud.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 9) })
		cloud.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 0.35), NumberSequenceKeypoint.new(1, 1) })
		cloud.Lifetime = NumberRange.new(2, 4)
		cloud.Speed = NumberRange.new(2, 5)
		cloud.SpreadAngle = Vector2.new(50, 50)
		cloud.Drag = 1.5
		cloud.Acceleration = Vector3.new(0, 1, 0)
		cloud.RotSpeed = NumberRange.new(-20, 20)
		cloud.Rotation = NumberRange.new(0, 360)
		cloud.Rate = 22
		cloud.Enabled = false
		cloud.EmissionDirection = side
		cloud.Parent = edge
		table.insert(dust, cloud)
	end
	table.insert(rigs, { part = part, edges = edges, grind = grind, slam = slam, dust = dust, wall = nil, free = 0 })
end

-- heard from everywhere, and always from the side of the maze that is moving
local far, farEmitter = source("Rumble", Vector3.one, { [0] = 1, [200] = 1 })
local rumble = player(RUMBLE, 0.8, NumberRange.new(7, 22), far)
rumble.Volume = 0
wire(rumble, farEmitter)

---------------------------------------------------------------- every frame

local shaken = CFrame.identity
local tremor, jolt, loudness = 0, 0, 0
RunService:BindToRenderStep("SlidingSteady", Enum.RenderPriority.Camera.Value - 1, function()
	local camera = workspace.CurrentCamera
	camera.CFrame *= shaken:Inverse() -- the camera goes on from where it was: the tremor must not turn it
	shaken = CFrame.identity
end)

local function stop(rig: Rig)
	for _, cloud in rig.dust do
		cloud.Enabled = false
	end
	rig.grind:Stop()
	rig.wall = nil
end

RunService:BindToRenderStep("Sliding", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local camera = workspace.CurrentCamera
	local eye = camera.CFrame.Position
	local now = workspace:GetServerTimeNow()

	local parts: { BasePart }, frames: { CFrame } = {}, {}
	local heard: { { wall: Wall, away: number } } = {}
	local closest, side, moving = math.huge, Vector3.zero, 0
	for _, wall in walls do
		if wall.done then
			continue
		end
		local away = distance(wall, eye)
		local elapsed = now - wall.start
		wall.done = elapsed >= Sliding.TIME[wall.kind]
		if away < SEEN or wall.done then
			local frame = wall.from:Lerp(wall.to, Sliding.progress(wall.kind, elapsed))
			for index, part in wall.parts do
				table.insert(parts, part)
				table.insert(frames, frame * wall.offsets[index])
			end
		end
		if not wall.done then
			moving += 1
			closest = math.min(closest, away)
			side += (wall.home.Position - eye) * FLAT / math.max(away, 20) ^ 2 -- the near ones decide where it comes from
			if away < CLOSE then
				table.insert(heard, { wall = wall, away = away })
			end
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	end

	-- a rig stays with its wall until the wall stops, and then lets the dust settle
	table.sort(heard, function(a, b)
		return a.away < b.away
	end)
	local taken: { [Wall]: boolean } = {}
	for _, rig in rigs do
		local wall = rig.wall
		if wall and wall.done then
			rig.slam:Play()
			for _, cloud in rig.dust do
				cloud:Emit(30)
			end
			jolt = math.max(jolt, 1 - distance(wall, eye) / CLOSE)
			rig.free = now + 3
			stop(rig)
		elseif wall and not walls[wall.part] then
			stop(rig)
		elseif wall then
			taken[wall] = true
		end
	end
	for _, rig in rigs do
		if rig.wall or now < rig.free then
			continue
		end
		for _, entry in heard do
			if not taken[entry.wall] then
				taken[entry.wall] = true
				rig.wall = entry.wall
				rig.part.CFrame = entry.wall.home - Vector3.yAxis * (entry.wall.part.Size.Y / 2)
				for side, edge in rig.edges do
					edge.CFrame = rig.part.CFrame * CFrame.new(0, 0.3, (side * 2 - 3) * (entry.wall.part.Size.Z / 2 + 0.6))
				end
				for _, cloud in rig.dust do
					cloud.LightInfluence = if Daylight.isDark(Lighting.ClockTime) then 0.88 else 0.35 -- lit by the sky in shade, without glowing at night
					cloud.Enabled = true
				end
				rig.grind.TimePosition = math.random() * 8 + 1
				rig.grind:Play()
				break
			end
		end
	end

	local near = math.clamp(1 - closest / 420, 0, 1)
	local goal = if moving > 0 then 0.35 + 0.9 * near else 0
	loudness += (goal - loudness) * math.min(1, dt * 0.9)
	rumble.Volume = loudness
	if moving > 0 and not rumble.IsPlaying then
		rumble.TimePosition = 7
		rumble:Play()
	elseif moving == 0 and loudness < 0.01 and rumble.IsPlaying then
		rumble:Stop()
	end
	if side.Magnitude > 0 then
		far.Position = eye + side.Unit * 60
	end

	-- the ground shakes by how close it is, and once more when a wall comes to rest
	local shake = math.clamp(1 - closest / 110, 0, 1) ^ 2
	tremor += (shake - tremor) * math.min(1, dt * 5)
	jolt *= math.exp(-dt * 5)
	local strength = SHAKE * (tremor + jolt * jolt * 2.5)
	if strength > 1e-5 then
		local t = os.clock() * 11
		shaken = CFrame.Angles(math.noise(t, 1) * strength, math.noise(t, 2) * strength, math.noise(t, 3) * strength)
		camera.CFrame *= shaken
	end
end)
