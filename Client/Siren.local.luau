--!strict
-- The alarm at sunset: an old siren on the wall over the south gate, heard all over the maze, and always from that side.
local RunService = game:GetService("RunService")

local GATE = Vector3.new(0, 80, 252)
local LENGTH = 24 -- seconds
local WARNS = { Warning = true, Nightfall = true }

local part = Instance.new("Part")
part.Name = "Siren"
part.Size = Vector3.one
part.Transparency = 1
part.Anchored = true
part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
part.Parent = workspace
local emitter = Instance.new("AudioEmitter")
emitter:SetDistanceAttenuation({ [0] = 1, [200] = 1 })
emitter.Parent = part
local siren = Instance.new("AudioPlayer")
siren.Asset = "rbxassetid://9113073742"
siren.PlaybackSpeed = 0.62 -- slower and lower: something large and worn out
siren.Parent = part
local wire = Instance.new("Wire")
wire.SourceInstance, wire.TargetInstance = siren, emitter
wire.Parent = emitter

local sounding = 0
local function sound()
	sounding += 1
	local this = sounding
	local started = os.clock()
	siren.TimePosition = 0
	siren:Play()
	while sounding == this and os.clock() - started < LENGTH do
		local eye = workspace.CurrentCamera.CFrame.Position
		local way = GATE - eye
		part.Position = eye + way.Unit * math.min(way.Magnitude, 60)
		local left = LENGTH - (os.clock() - started)
		siren.Volume = math.lerp(1, 0.3, math.clamp(way.Magnitude / 1000, 0, 1)) * math.clamp(left / 4, 0, 1)
		RunService.Heartbeat:Wait()
	end
	if sounding == this then
		siren:Stop()
	end
end

workspace:GetAttributeChangedSignal("MazePhase"):Connect(function()
	if WARNS[workspace:GetAttribute("MazePhase") :: string] then
		sound()
	end
end)
