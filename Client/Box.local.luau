--!strict
-- The Box as this player sees and hears it: the cage in its shaft, the hatch, the lights, and whoever is coming up in it.
-- The first time in a session, a player comes up through its own eyes, waking on the floor of the cage; later the camera is left alone.
-- When it moves is in Shared/Ride and Server/Box.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Paper = require(Shared:WaitForChild("Paper"))
local Ride = require(Shared:WaitForChild("Ride"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local V = Vector3.new

local HANDOVER = 1.1 -- seconds from the player's eyes to the camera behind them
local GIVE_UP = 25 -- seconds in the dark before something must have gone wrong
local LIT = 46 -- studs from the cage at which the lamps of the shaft light it
local CLOSE, USUAL = 6.5, 12.5 -- studs from the player to the camera behind them: inside the cage, under its roof, and out of it
local EYE = 4.75 -- above the floor of the cage, standing

---------------------------------------------------------------- the dark, the eyelids and the way to skip

local gui = Instance.new("ScreenGui")
gui.Name = "Waking"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 50
local lids: { Frame } = {}
for index = 0, 1 do
	local lid = Instance.new("Frame")
	lid.BackgroundColor3 = Color3.new(0, 0, 0)
	lid.BorderSizePixel = 0
	lid.AnchorPoint = Vector2.new(0, index)
	lid.Position = UDim2.fromScale(0, index)
	lid.Size = UDim2.fromScale(1, 0.75)
	local soft = Instance.new("UIGradient") -- the edge of a lid is out of focus
	soft.Rotation = if index == 0 then 90 else -90
	soft.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.72, 0), NumberSequenceKeypoint.new(1, 1) })
	soft.Parent = lid
	lid.Parent = gui
	lids[index + 1] = lid
end
local skip = Instance.new("TextButton")
skip.AnchorPoint = Vector2.new(1, 1)
skip.Position = UDim2.new(1, -28, 1, -24)
skip.Size = UDim2.fromOffset(110, 44)
skip.BackgroundTransparency = 1
skip.FontFace = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold)
skip.Text = "Skip"
skip.TextSize = 18
skip.TextColor3 = Paper.FADED
skip.TextXAlignment = Enum.TextXAlignment.Right
skip.ZIndex = 3
skip.Visible = false
skip.Parent = gui
skip.Activated:Connect(function()
	skip.Visible = false
	;(ReplicatedStorage:WaitForChild("BoxSkip") :: RemoteEvent):FireServer()
end)

-- 0 is shut, 1 is wide open
local function openEyes(amount: number)
	for index, lid in lids do
		lid.Visible = amount < 1
		local away = amount * 0.78
		lid.Position = UDim2.fromScale(0, if index == 1 then -away else 1 + away)
	end
end
openEyes(0)
gui.Parent = playerGui

local blur = Instance.new("BlurEffect")
blur.Name = "Waking"
blur.Size = 0
blur.Parent = Lighting

---------------------------------------------------------------- the pieces

local box = workspace:WaitForChild("Map"):WaitForChild("Glade"):WaitForChild("Box")
local cage, shaft, hatch = box:WaitForChild("Cage"), box:WaitForChild("Shaft"), box:WaitForChild("Hatch")
local origin = cage:WaitForChild("Origin") :: BasePart
local east, west = hatch:WaitForChild("East") :: BasePart, hatch:WaitForChild("West") :: BasePart
local eastHome, westHome = east.CFrame, west.CFrame

type Piece = { part: BasePart, offset: CFrame }
type Gate = { part: BasePart, hinge: CFrame, side: number, offset: CFrame }
local pieces: { Piece }, gates: { Gate }, shuts: { BasePart } = {}, {}, {}
local beacons: { { glass: BasePart, light: PointLight, plain: Color3 } } = {}
for _, part in cage:GetChildren() do
	if part:IsA("BasePart") then
		local offset = origin.CFrame:ToObjectSpace(part.CFrame)
		if part.Name == "Gate" then
			local hinge, side = part:GetAttribute("Hinge") :: CFrame, part:GetAttribute("Side") :: number
			local shut = hinge * CFrame.Angles(0, if side == 1 then math.pi else 0, 0)
			table.insert(gates, { part = part, hinge = hinge, side = side, offset = shut:ToObjectSpace(offset) })
		else
			table.insert(pieces, { part = part, offset = offset })
			if part.Name == "Shut" then
				table.insert(shuts, part)
			elseif part.Name == "Beacon" then
				table.insert(beacons, { glass = part, light = part:FindFirstChildOfClass("PointLight") :: PointLight, plain = part.Color })
			end
		end
	end
end
local lamps: { { part: BasePart, light: SurfaceLight, color: Color3 } } = {}
for _, part in shaft:GetChildren() do
	local light = part.Name == "Lamp" and part:FindFirstChildOfClass("SurfaceLight")
	if light then
		table.insert(lamps, { part = part :: BasePart, light = light, color = (part :: BasePart).Color })
	end
end

---------------------------------------------------------------- sound: the machine on the cage, the hatch on the hatch

local function speaker(at: BasePart, reach: { [number]: number }): AudioEmitter
	local emitter = Instance.new("AudioEmitter")
	emitter:SetDistanceAttenuation(reach)
	emitter.Parent = at
	return emitter
end
local function sound(id: number, to: AudioEmitter, volume: number, speed: number, loop: NumberRange?): AudioPlayer
	local p = Instance.new("AudioPlayer")
	p.Asset = `rbxassetid://{id}`
	p.Volume, p.PlaybackSpeed = volume, speed
	if loop then
		p.Looping, p.LoopRegion = true, loop
	end
	p.Parent = to.Parent
	local wire = Instance.new("Wire")
	wire.SourceInstance, wire.TargetInstance = p, to
	wire.Parent = p
	return p
end
-- from above, a growl under the ground long before anything is seen
local onCage = speaker(origin, { [0] = 1, [30] = 0.9, [120] = 0.35, [380] = 0.12, [600] = 0 })
local onHatch = speaker(hatch:WaitForChild("Ground") :: BasePart, { [0] = 1, [30] = 0.9, [140] = 0.25, [300] = 0 })
local motor = sound(9114533605, onCage, 0, 0.8, NumberRange.new(8, 40))
local rumble = sound(9114223352, onCage, 0, 0.9, NumberRange.new(7, 22))
local grind = sound(9113807632, onHatch, 0, 0.55, NumberRange.new(1, 11.5))

-- what is heard once, at its second of the ride or of the way down
type Cue = { at: number, player: AudioPlayer, from: number, till: number? }
local UP: { Cue } = {
	{ at = 4.4, player = sound(9125667610, onCage, 0.7, 0.9), from = 0, till = Ride.STOP },
	{ at = 11.2, player = sound(9116638401, onCage, 0.55, 0.85), from = 0, till = Ride.STOP },
	{ at = Ride.ALARM, player = sound(9113085292, onCage, 0.35, 0.72), from = 0.3, till = Ride.STOP },
	{ at = Ride.ALARM + 1.3, player = sound(9116638438, onCage, 1.1, 1.05), from = 0, till = Ride.STOP }, -- the brakes
	{ at = Ride.STOP - 0.05, player = sound(9117284446, onCage, 2, 0.6), from = 0 },
	{ at = Ride.STOP, player = sound(9114205783, onCage, 0.5, 0.55), from = 0, till = Ride.STOP + 1.4 },
	{ at = Ride.OPENING, player = sound(9117284446, onHatch, 1.6, 0.8), from = 0 },
	{ at = Ride.OPEN - 0.1, player = sound(9117284446, onHatch, 1.2, 0.7), from = 0 },
	{ at = Ride.LENGTH - 0.15, player = sound(9117284446, onCage, 1.1, 0.95), from = 0 },
	{ at = Ride.GATES, player = sound(9114533328, onCage, 1.2, 0.9), from = 0 },
}
local DOWN: { Cue } = {
	{ at = 0, player = sound(9114533328, onCage, 1, 0.9), from = 0 },
	{ at = 1.3, player = sound(9117284446, onCage, 1, 0.8), from = 0 },
	{ at = 8.7, player = sound(9117284446, onHatch, 1.6, 0.75), from = 0 },
}

---------------------------------------------------------------- dust from the seam of the hatch, sparks from the brakes

local function emitter(at: BasePart, place: CFrame): ParticleEmitter
	local holder = Instance.new("Attachment")
	holder.CFrame = place
	holder.Parent = at
	local p = Instance.new("ParticleEmitter")
	p.Enabled = false
	p.Parent = holder
	return p
end
local dusts: { ParticleEmitter } = {}
for _, z in { -11, -7, -3, 1, 5, 9 } do
	local dust = emitter(hatch:WaitForChild("Ground") :: BasePart, CFrame.new(0, -2, z + 1) * CFrame.Angles(math.pi, 0, 0))
	dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
	dust.Color = ColorSequence.new(Color3.fromRGB(190, 172, 140))
	dust.LightInfluence = 1
	dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 3.2) })
	dust.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
	dust.Lifetime = NumberRange.new(1, 2.2)
	dust.Speed = NumberRange.new(2, 7)
	dust.SpreadAngle = Vector2.new(14, 14)
	dust.Acceleration = V(0, -9, 0)
	dust.Rotation = NumberRange.new(0, 360)
	table.insert(dusts, dust)
end
local sparks: { ParticleEmitter } = {}
for _, x in { -1, 1 } do
	for _, z in { -1, 1 } do
		local spark = emitter(origin, CFrame.new(x * 13, 8.2, z * 11.2) * CFrame.Angles(math.pi, 0, 0))
		spark.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		spark.Color = ColorSequence.new(Color3.fromRGB(255, 196, 120), Color3.fromRGB(255, 96, 30))
		spark.LightEmission, spark.LightInfluence = 1, 0
		spark.Size = NumberSequence.new(0.16, 0.03)
		spark.Lifetime = NumberRange.new(0.25, 0.6)
		spark.Speed = NumberRange.new(14, 30)
		spark.SpreadAngle = Vector2.new(24, 24)
		spark.Acceleration = V(0, -60, 0)
		spark.Rate = 90
		table.insert(sparks, spark)
	end
end

---------------------------------------------------------------- what the eyes do: second, height above the floor, pitch, turn, roll

local LOOKS = {
	{ 0, 0.9, 84, 24, 16 },
	{ 4, 0.9, 82, 12, 11 },
	{ 7.5, 1.1, 78, -10, 4 },
	{ 9.6, 1.8, 62, -22, 3 }, -- sits up
	{ 11.2, 4.2, 12, -62, -3 }, -- stands
	{ 12.6, 4.8, 3, -8, 0 },
	{ 14.4, EYE, 4, 58, 1 },
	{ 15.5, EYE, 30, 30, 0 }, -- the alarm
	{ 16.6, EYE, 62, 6, 0 },
	{ 18, EYE - 0.3, 56, 2, 0 },
	{ 20.6, EYE, 66, 0, 0 },
	{ 24.2, EYE, 68, 0, 0 },
	{ 25.9, EYE, 20, 0, 0 },
	{ 27, EYE, 2, 0, 0 },
	{ 40, EYE, 2, 0, 0 },
}
local LIDS = { { 0, 0 }, { 0.7, 0 }, { 1.2, 0.3 }, { 1.55, 0.26 }, { 1.8, 0 }, { 2.3, 0 }, { 2.7, 0.55 }, { 2.95, 0.5 }, { 3.15, 0.08 }, { 3.35, 0.1 }, { 4.1, 1 }, { 100, 1 } }

local function along(keys: { { number } }, time: number, column: number): number
	for i = 1, #keys - 1 do
		local a, b = keys[i], keys[i + 1]
		if time < b[1] then
			local t = math.clamp((time - a[1]) / (b[1] - a[1]), 0, 1)
			return a[column] + (b[column] - a[column]) * t * t * (3 - 2 * t)
		end
	end
	return keys[#keys][column]
end

-- seconds since something knocked the cage, as a shake that dies away
local KNOCKS = { { Ride.STOP, 1.5 }, { Ride.OPENING, 0.35 }, { Ride.LENGTH - 0.1, 0.3 } }
local function shake(time: number): (Vector3, number)
	local rough = 0.05 + 0.0022 * math.max(Ride.speed(time), 0)
	if time > Ride.STOP and time < Ride.RISE then
		rough = 0.012
	elseif time > Ride.ALARM and time <= Ride.STOP then
		rough = 0.2
	elseif time > Ride.LENGTH then
		rough = 0
	end
	local drop = 0
	for _, knock in KNOCKS do
		local since = time - knock[1]
		if since > 0 and since < 1.5 then
			drop += -knock[2] * math.exp(-since * 5) * math.cos(since * 19)
		end
	end
	local n = function(row: number, rate: number)
		return math.noise(time * rate, row, 3.7)
	end
	return V(n(1, 9), n(2, 11), n(3, 8)) * rough + V(0, drop * 0.35, 0), rough * n(4, 7) * 3 + drop * 1.6
end

---------------------------------------------------------------- this player's body: out cold on the floor, and getting up (Art/Player/src/Player_Wake.py)

local getUp = ReplicatedStorage:WaitForChild("BoxAnimations"):WaitForChild("Player_Wake") :: Animation
local DRIFT = 0.12 -- seconds the animation may be off the ride
local rising: AnimationTrack? = nil
local risingBody: Model? = nil
local moving = false

local function keepTime(track: AnimationTrack, time: number)
	if math.abs(track.TimePosition - time) > DRIFT then
		track.TimePosition = time
	end
end

-- time is of the ride, or nothing while it has not started. An Animator that the player owns shows this to everybody
local function rise(character: Model, time: number?)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		return
	end
	if risingBody ~= character then
		risingBody, moving = character, false
		local track = animator:LoadAnimation(getUp)
		track.Priority = Enum.AnimationPriority.Action2
		track.Looped = false
		track:Play(0, 1, 0)
		rising = track
	end
	local track = rising :: AnimationTrack
	if not time or track.Length == 0 or time >= track.Length then
		return
	end
	if not moving then
		moving = true
		track:Play(0, 1, 1) -- again, so that the others start it at the same time
		track.TimePosition = time
	else
		keepTime(track, time)
	end
end
-- what comes from another player can arrive late, and would stay late
local function othersRise(humanoid: Humanoid, time: number)
	local animator = humanoid:FindFirstChildOfClass("Animator")
	for _, track in if animator then animator:GetPlayingAnimationTracks() else {} do
		if track.Animation and track.Animation.AnimationId == getUp.AnimationId and time < track.Length then
			keepTime(track, time)
		end
	end
end
local function riseNoMore()
	if rising and rising.IsPlaying then
		rising:Stop(0.25)
	end
end

---------------------------------------------------------------- every frame

local seen: number? = nil -- the session in which this player already woke in the cage
local waking = false -- now, through their eyes
local landed: number? = nil -- the ride this player last got off
local near: number? = nil -- the ride for which the camera was last kept close
local drawn = 0
local ready = ReplicatedStorage:WaitForChild("BoxReady") :: RemoteEvent
local since = os.clock()
local last: { [string]: number } = { up = math.huge, down = math.huge }
local settled = ""

local function cue(list: { Cue }, name: string, time: number)
	local before = last[name]
	last[name] = time
	for _, entry in list do
		if time >= entry.at and before < entry.at and time - entry.at < 1 then
			entry.player.TimePosition = entry.from
			entry.player:Play()
		elseif entry.till and time >= entry.till and entry.player.IsPlaying then
			entry.player:Stop()
		end
	end
end

local function loud(what: AudioPlayer, volume: number)
	what.Volume = volume
	if volume > 0.01 and not what.IsPlaying then
		what:Play()
	elseif volume <= 0.01 and what.IsPlaying then
		what:Stop()
	end
end

-- puts everything where it belongs. height is of the cage; sink, part and swing go from 0 to 1
local function pose(height: number, sink: number, apart: number, swing: number, jitter: Vector3)
	local at = CFrame.new(jitter + V(0, Ride.FLOOR + height, 0))
	local parts: { BasePart }, frames: { CFrame } = {}, {}
	for _, piece in pieces do
		table.insert(parts, piece.part)
		table.insert(frames, at * piece.offset)
	end
	for _, gate in gates do
		local angle = math.rad(swing * 97)
		table.insert(parts, gate.part)
		table.insert(frames, at * gate.hinge * CFrame.Angles(0, if gate.side == 1 then math.pi - angle else angle, 0) * gate.offset)
	end
	local slide = V(apart * Ride.HATCH, -1.3 * sink, 0)
	table.insert(parts, east)
	table.insert(frames, eastHome + slide)
	table.insert(parts, west)
	table.insert(frames, westHome + slide * V(-1, 1, 1))
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
	for _, shut in shuts do
		shut.CanCollide = swing < 0.5
	end
end

local function lights(height: number, time: number?)
	local middle = Ride.FLOOR + height + 6
	local dead = time ~= nil and time >= Ride.STOP -- the current goes when it stops
	for _, lamp in lamps do
		local near = math.abs(lamp.part.Position.Y - middle) < LIT
		lamp.light.Enabled = near and not dead
		local material = if dead then Enum.Material.Glass else Enum.Material.Neon
		if lamp.part.Material ~= material then
			lamp.part.Material = material
			lamp.part.Color = if dead then Color3.fromRGB(70, 74, 72) else lamp.color
		end
	end
	local alarm = time ~= nil and time >= Ride.ALARM and time < Ride.STOP
	local beat = if alarm then 0.5 - 0.5 * math.cos(((time :: number) - Ride.ALARM) * math.pi * 2 / 0.95) else 0
	for _, beacon in beacons do
		beacon.light.Enabled = alarm
		beacon.light.Brightness = 1.7 * beat
		beacon.glass.Material = if beat > 0.25 then Enum.Material.Neon else Enum.Material.Glass
		beacon.glass.Color = if beat > 0.25 then Color3.fromRGB(255, 60, 40) else beacon.plain
	end
	for _, spark in sparks do
		spark.Enabled = time ~= nil and time > 16 and time < Ride.STOP
	end
end

-- nobody stands over the open shaft: a leaf of the hatch takes them along as it parts, and its edge keeps others out
local function keepOut(apart: number)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root or root.Anchored or math.abs(root.Position.Y) > 12 then
		return
	end
	local at = root.Position
	local inX, inZ = apart * (Ride.HATCH + 1) - math.abs(at.X), Ride.HATCH + 1 - math.abs(at.Z)
	if inX <= 0 or inZ <= 0 then
		return
	elseif inX < inZ then
		root.CFrame += V((if at.X < 0 then -1 else 1) * inX, 0, 0)
	else
		root.CFrame += V(0, 0, (if at.Z < 0 then -1 else 1) * inZ)
	end
end

local function showBody(character: Model, shown: boolean)
	for _, part in character:GetDescendants() do
		if part:IsA("BasePart") then
			part.LocalTransparencyModifier = if shown then 0 else 1
		end
	end
end

local function see(time: number, height: number, root: BasePart, character: Model)
	local camera = workspace.CurrentCamera
	local offset, roll = shake(time)
	local foot = V(root.Position.X, Ride.FLOOR + height, root.Position.Z)
	local turn = root.CFrame.Rotation
	local sway = V(math.noise(time * 0.35, 9), math.noise(time * 0.3, 17), 0) * (if time < 10 then 3 else 1.6)
	local eye = CFrame.new(foot + V(0, along(LOOKS, time, 2), 0) + offset)
		* turn
		* CFrame.Angles(0, math.rad(along(LOOKS, time, 4) + sway.X * 2), 0)
		* CFrame.Angles(math.rad(along(LOOKS, time, 3) + sway.Y * 2), 0, 0)
		* CFrame.Angles(0, 0, math.rad(along(LOOKS, time, 5) + roll))
	local over = math.clamp((time - Ride.LENGTH) / HANDOVER, 0, 1)
	if over > 0 then
		over = over * over * (3 - 2 * over)
		local behind = CFrame.new(root.Position + V(0, 1.5, 0)) * turn * CFrame.Angles(math.rad(-14), 0, 0) * CFrame.new(0, 0, CLOSE)
		eye = eye:Lerp(behind, over)
	end
	showBody(character, over > 0.25)
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = eye
	camera.Focus = eye * CFrame.new(0, 0, -10)
	camera.FieldOfView = 74 - 4 * over
	openEyes(along(LIDS, time, 2))
	blur.Size = math.max(0, 26 * (1 - time / 5.2))
	blur.Enabled = time < 5.2
end

-- keeps the camera under the roof until the player walks out, and then lets it back to where it usually is
local function closeIn()
	local most, least = player.CameraMaxZoomDistance, player.CameraMinZoomDistance
	player.CameraMaxZoomDistance = CLOSE
	task.spawn(function()
		while true do
			task.wait(0.1)
			local character = player.Character
			local at = if character then character:GetPivot().Position else Vector3.zero
			if not character or math.abs(at.X) > 13 or math.abs(at.Z) > 13 then
				break
			end
		end
		local camera = workspace.CurrentCamera
		player.CameraMaxZoomDistance = most
		if (camera.CFrame.Position - camera.Focus.Position).Magnitude > CLOSE - 1 then -- not if they chose to come closer
			local since = os.clock()
			while os.clock() - since < 1 do
				local t = os.clock() - since
				player.CameraMinZoomDistance = CLOSE + (USUAL - CLOSE) * t * t * (3 - 2 * t)
				RunService.RenderStepped:Wait()
			end
			player.CameraMinZoomDistance = least
		end
	end)
end

local function wake(character: Model)
	seen = workspace:GetAttribute("MazeSeed") :: number?
	waking = true
	skip.Visible = true
	showBody(character, false)
end
local function awake()
	waking = false
	skip.Visible = false
	blur.Enabled = false
	openEyes(1)
	local camera = workspace.CurrentCamera
	camera.FieldOfView = 70
	camera.CameraType = Enum.CameraType.Custom
	if player.Character then
		showBody(player.Character, true)
	end
	closeIn()
end

RunService:BindToRenderStep("Box", Enum.RenderPriority.Camera.Value - 2, function()
	local now = workspace:GetServerTimeNow()
	local mine = player:GetAttribute("BoxRide") :: number?
	local common, left = workspace:GetAttribute("BoxRide") :: number?, workspace:GetAttribute("BoxLeft") :: number?
	local start = common
	if mine and (now - mine < Ride.LENGTH + HANDOVER or common and mine < common and common - mine < Ride.LENGTH) then
		start = mine -- alone on the way up, or up before the others after a skip
	end

	-- the Box
	local time = if start then now - start else nil
	local gone = if left and start and left > start then now - left else nil
	local height = Ride.BOTTOM
	if gone then
		height = Ride.leavingHeight(gone)
		if gone < Ride.LEAVING + 1 or settled ~= "down" then
			settled = if gone > Ride.LEAVING then "down" else ""
			local sink, apart = Ride.leavingHatch(gone)
			pose(height, sink, apart, Ride.leavingGates(gone), Vector3.zero)
			lights(height, Ride.STOP)
			cue(DOWN, "down", gone)
			loud(motor, if gone > 1.4 and gone < Ride.LEAVING then 0.7 * (1 - gone / Ride.LEAVING) else 0)
			loud(grind, if gone > 4.8 and gone < 8.2 then 0.5 else 0)
			loud(rumble, 0)
			if gone > 1.4 then
				keepOut(apart)
			end
		end
	elseif time and time >= 0 then
		height = Ride.height(time)
		if time < Ride.LENGTH + 2 or settled ~= "up" then
			settled = if time > Ride.LENGTH + 1.5 then "up" else ""
			local sink, apart = Ride.hatch(time)
			local offset = shake(time)
			pose(height, sink, apart, Ride.gates(time), if time < Ride.LENGTH then offset * 0.25 else Vector3.zero)
			lights(height, time)
			cue(UP, "up", time)
			local pace = math.max(Ride.speed(time), 0) / 28
			motor.PlaybackSpeed = 0.62 + 0.5 * pace
			loud(motor, if time < Ride.LENGTH then 0.9 * math.sqrt(pace) else 0)
			loud(rumble, if time < Ride.STOP then 0.55 * pace else 0)
			loud(grind, if time > Ride.OPENING + 0.7 and time < Ride.OPEN then 0.8 else 0)
			for _, dust in dusts do
				dust.Rate = 26
				dust.Enabled = time > Ride.OPENING and time < Ride.OPENING + 1.9
			end
			if time < Ride.LENGTH - 0.6 then
				keepOut(apart)
			end
		end
	elseif settled ~= "down" then
		settled = "down"
		pose(Ride.BOTTOM, 0, 0, 0, Vector3.zero)
		lights(Ride.BOTTOM, Ride.STOP)
		for _, what in { motor, rumble, grind } do
			loud(what, 0)
		end
	end

	-- whoever is coming up in it
	for _, other in Players:GetPlayers() do
		local started = other:GetAttribute("BoxRide") :: number?
		local character = other.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local aboard = other:GetAttribute("BoxPlace") and (not started or now - started < Ride.LENGTH) -- or still waiting to start
		if aboard and root and humanoid and root.Anchored then
			local foot = Ride.FLOOR + Ride.height(if started then now - started else 0)
			root.CFrame = CFrame.new(root.Position.X, foot + humanoid.HipHeight + root.Size.Y / 2, root.Position.Z) * root.CFrame.Rotation
			if started and other ~= player then
				othersRise(humanoid, now - started)
			end
		end
	end

	-- this player
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local mineTime = if mine then now - mine else nil
	if mine and landed ~= mine and mineTime and mineTime >= Ride.LENGTH and character and root then
		riseNoMore()
		landed = mine -- this client has had the body below the ground, and now it is the one that moves it
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid and root.Position.Y < Ride.FLOOR + humanoid.HipHeight + root.Size.Y / 2 then
			root.CFrame += V(0, Ride.FLOOR + humanoid.HipHeight + root.Size.Y / 2 - root.Position.Y, 0)
			root.AssemblyLinearVelocity = Vector3.zero
		end
	end
	if character and root and root.Anchored and player:GetAttribute("BoxPlace") and (not mineTime or mineTime < Ride.LENGTH) then
		rise(character, mineTime)
	end
	if root and drawn < 20 and game:IsLoaded() then -- the Box waits until this game really draws
		drawn += 1
		if drawn == 20 then
			ready:FireServer()
		end
	end
	if character and root and mineTime and mineTime < Ride.LENGTH + HANDOVER then
		if not waking and seen ~= workspace:GetAttribute("MazeSeed") and mineTime < Ride.LENGTH then
			wake(character)
		end
		local own = Ride.height(mineTime)
		local _, apart = Ride.hatch(mineTime)
		player:SetAttribute("Underground", if mineTime < Ride.LENGTH + HANDOVER - 0.1 then 1 - apart else nil)
		player:SetAttribute("Dazzle", 2.6 * math.min(1, apart * 8) * math.clamp((Ride.LENGTH - 0.8 - mineTime) / 4.4, 0, 1) ^ 1.3)
		if waking then
			see(mineTime, own, root, character)
		else
			openEyes(1)
			if near ~= mine and mineTime < Ride.LENGTH then
				near = mine
				closeIn()
			end
		end
	else
		if waking then
			awake()
		end
		if player:GetAttribute("Underground") then
			player:SetAttribute("Underground", nil)
			player:SetAttribute("Dazzle", nil)
		end
		-- dark until there is something to see: the ride, or somebody to watch
		local held = root ~= nil and root.Anchored and not mine
		local nothing = not character and not player:GetAttribute("Watching") and not seen
		if (held or nothing) and os.clock() - since < GIVE_UP and not (held and seen) then
			openEyes(0)
		else
			openEyes(1)
			if not held and not nothing then
				since = os.clock()
			end
		end
	end
end)
