--!strict
-- Moves the sun and lights the world for the hour, and lights the torches and lanterns after dark.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Daylight = require(ReplicatedStorage.Shared.Daylight)

local STEP = 0.1 -- seconds between moves of the sun: too small to see, and shadows are not redrawn every frame
local FLAME = "NightLight" -- tag on every part that burns after dark; its Light has the attribute Glow, its full brightness

local player = game:GetService("Players").LocalPlayer
local PIT, PIT_SHADE = Color3.fromRGB(13, 17, 19), Color3.fromRGB(8, 10, 12)

-- down in the shaft of the Box there is no day. Client/Box says how far (Underground, 0 to 1) and how dazzled the eyes are (Dazzle)
local function goUnder()
	local depth = player:GetAttribute("Underground")
	if typeof(depth) ~= "number" then
		return
	end
	local Lighting = game:GetService("Lighting")
	Lighting.Ambient = Lighting.Ambient:Lerp(PIT, depth)
	Lighting.OutdoorAmbient = Lighting.OutdoorAmbient:Lerp(PIT_SHADE, depth)
	Lighting.Brightness *= 1 - depth
	Lighting.EnvironmentDiffuseScale *= 1 - depth
	Lighting.EnvironmentSpecularScale *= 1 - depth
	Lighting.ExposureCompensation = math.lerp(Lighting.ExposureCompensation, 0, depth) + ((player:GetAttribute("Dazzle") or 0) :: number)
	local air = Lighting:FindFirstChildOfClass("Atmosphere")
	if air then -- its mist would glow blue at the top of the shaft
		local none = depth ^ 6 -- but it is back with the first light through the hatch
		air.Density *= 1 - none
		air.Haze *= 1 - none
		air.Color, air.Decay = air.Color:Lerp(PIT_SHADE, none), air.Decay:Lerp(PIT_SHADE, none)
	end
end

local flames: { [Instance]: number } = {} -- each with its own rhythm
local dark: boolean? = nil

local function burn(flame: Instance, lit: boolean)
	for _, child in flame:GetDescendants() do
		if child:IsA("Light") or child:IsA("Fire") then
			child.Enabled = lit
		end
	end
	if flame:IsA("BasePart") and flame:GetAttribute("Glass") then
		flame.Material = if lit then Enum.Material.Neon else Enum.Material.Glass
	end
end
local function add(flame: Instance)
	flames[flame] = math.random() * 100
	if dark ~= nil then
		burn(flame, dark)
	end
end
CollectionService:GetInstanceAddedSignal(FLAME):Connect(add)
CollectionService:GetInstanceRemovedSignal(FLAME):Connect(function(flame)
	flames[flame] = nil
end)
for _, flame in CollectionService:GetTagged(FLAME) do
	add(flame)
end

local waited = STEP
RunService.Heartbeat:Connect(function(dt)
	waited += dt
	if waited < STEP then
		return
	end
	waited = 0
	local hour = Daylight.hour()
	Daylight.apply(hour)
	goUnder()
	local now = Daylight.isDark(hour)
	if now ~= dark then
		dark = now
		for flame in flames do
			burn(flame, now)
		end
	end
	if now then
		local t = os.clock()
		for flame, offset in flames do
			local light = flame:FindFirstChildWhichIsA("Light")
			if light then
				light.Brightness = (light:GetAttribute("Glow") or 1) * (0.88 + 0.24 * math.noise(t * 1.7, offset))
			end
		end
	end
end)
