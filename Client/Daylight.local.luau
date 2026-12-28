--!strict
-- Moves the sun and lights the world for the hour, and lights the torches and lanterns after dark.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Daylight = require(ReplicatedStorage.Shared.Daylight)

local STEP = 0.1 -- seconds between moves of the sun: too small to see, and shadows are not redrawn every frame
local FLAME = "NightLight" -- tag on every part that burns after dark; its Light has the attribute Glow, its full brightness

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
