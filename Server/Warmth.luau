--!strict
-- The one owner of how cold each player is, and of the frost. The attributes are in Shared/Cold.
-- The cold goes by the hour and not by the second, so a short night and the long one of the Invasion chill the same.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Cold = require(ReplicatedStorage.Shared.Cold)
local Daylight = require(ReplicatedStorage.Shared.Daylight)
local PlayerCondition = require(script.Parent.PlayerCondition)

-- first values, to be balanced. A chill of 1 is the first level, 2 the second, 3 the last
local CHILL = 0.4 -- an hour in the open at night
local HARM = 10 -- health an hour, at the last level
local WORSE = 0.5 -- added to both by each night after the Box stopped
local ROOF = 0.5 -- under a roof, only this much of both
local ROOF_KEEPS = 1.9 -- and until the Box stops, a roof alone never lets it get past the first level
local FIRE_WARMS, DAY_WARMS = 0.12, 0.1 -- a second
local FIRE_REACH = 22 -- the logs to sit on are at 15
local FROST_AT = 2 -- the hour it kills the plants
local STEP = 0.5

local Warmth = {}

local glade = workspace:WaitForChild("Map"):WaitForChild("Glade")
local pit = glade:WaitForChild("Council"):WaitForChild("FirePit") :: BasePart

local COVERS = { Roof = true, PorchRoof = true, Awning = true, Loft = true, Deck = true }
local above = RaycastParams.new()
above.FilterType = Enum.RaycastFilterType.Include
for _, part in glade:GetDescendants() do
	if part:IsA("BasePart") and COVERS[part.Name] then
		above:AddToFilter(part)
	end
end

local chill: { [Player]: number } = {}

local function shelter(position: Vector3): string?
	local work = ReplicatedStorage:FindFirstChild("Work")
	if work and work:GetAttribute("FireLit") and (position - pit.Position).Magnitude < FIRE_REACH then
		return "Fire"
	end
	return if workspace:Raycast(position, Vector3.new(0, 32, 0), above) then "Roof" else nil
end

local function show(player: Player)
	local entry = Cold.LEVELS[math.min(#Cold.LEVELS, math.floor(chill[player] or 0))]
	local name = if entry then entry.name else nil
	if player:GetAttribute("Cold") ~= name then
		player:SetAttribute("Cold", name)
		PlayerCondition.pace(player)
	end
end

-- something hot, by so many levels
function Warmth.warm(player: Player, levels: number)
	chill[player] = math.max(0, (chill[player] or 0) - levels)
	show(player)
end

local nights = 0 -- since the Box stopped

local function feel(player: Player, humanoid: Humanoid, root: BasePart, hour: number, hours: number)
	local cover = shelter(root.Position)
	player:SetAttribute("Shelter", cover)
	local before = chill[player] or 0
	local now = before
	local bite = (1 + WORSE * nights) * (if cover == "Roof" then ROOF else 1)
	if cover == "Fire" then
		now -= FIRE_WARMS * STEP
	elseif Cold.isNight(hour) then
		now += CHILL * bite * hours
		if cover == "Roof" and nights == 0 then
			now = math.min(now, math.max(before, ROOF_KEEPS))
		end
	elseif not Daylight.isDark(hour) then
		now -= DAY_WARMS * STEP
	end
	chill[player] = math.clamp(now, 0, #Cold.LEVELS)
	show(player)
	if chill[player] >= #Cold.LEVELS and Cold.isNight(hour) and cover ~= "Fire" then
		humanoid.Health -= HARM * bite * hours
		if humanoid.Health <= 0 then
			player:SetAttribute("Cold", "Frozen")
		end
	end
end

task.spawn(function()
	local before = Daylight.hour()
	while true do
		task.wait(STEP)
		local hour = Daylight.hour()
		local hours = (hour - before) % 24
		if hours > 2 then
			hours = 0 -- a new session put the clock back
		end
		if workspace:GetAttribute("BoxStopped") and Cold.isNight(hour) and not Cold.isNight(before) then
			nights += 1
		end
		if nights > 0 and hour >= FROST_AT and hour < Cold.DAWN and workspace:GetAttribute("Frost") ~= nights then
			workspace:SetAttribute("Frost", nights)
		end
		before = hour
		for _, player in Players:GetPlayers() do
			local character = player.Character
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local root = humanoid and humanoid.RootPart
			if humanoid and root and humanoid.Health > 0 and PlayerCondition.living(player) then
				feel(player, humanoid, root, hour, hours)
			end
		end
	end
end)

workspace:GetAttributeChangedSignal("MazeSeed"):Connect(function()
	nights = 0
	workspace:SetAttribute("Frost", nil)
end)

local function onPlayer(player: Player)
	player.CharacterAdded:Connect(function()
		chill[player] = 0
		player:SetAttribute("Shelter", nil)
		show(player)
	end)
end
Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	onPlayer(player)
end
Players.PlayerRemoving:Connect(function(player)
	chill[player] = nil
end)

return Warmth
