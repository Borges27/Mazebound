--!strict
-- The one owner of who ate and who is hungry: one meal a day each, counted at dawn. The attributes are in Shared/Hunger.
-- Hunger stands apart from Injured, Infected and Dead: a player can be hungry and any of the first two.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Hunger = require(ReplicatedStorage.Shared.Hunger)
local PlayerCondition = require(script.Parent.PlayerCondition)

local HEALS = 35

local Meals = {}

local function setLevel(player: Player, level: number)
	local entry = Hunger.LEVELS[level]
	player:SetAttribute("Hunger", if entry then entry.name else nil)
	PlayerCondition.pace(player)
	-- Roblox's own script, which gives health back little by little
	local recovery = player.Character and player.Character:FindFirstChild("Health")
	if recovery and recovery:IsA("Script") then
		recovery.Enabled = level == 0
	end
end

local function eat(player: Player)
	player:SetAttribute("Ate", true)
	setLevel(player, math.max(0, Hunger.level(player) - 1))
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + HEALS)
	end
end

function Meals.eat(player: Player)
	player:SetAttribute("Served", true)
	eat(player)
end

function Meals.takeRation(player: Player)
	player:SetAttribute("Served", true)
	player:SetAttribute("Ration", true)
end

function Meals.eatRation(player: Player)
	player:SetAttribute("Ration", nil)
	eat(player)
end

function Meals.dawn()
	for _, player in Players:GetPlayers() do
		if not PlayerCondition.living(player) then
			continue
		end
		if not player:GetAttribute("Ate") then
			local level = Hunger.level(player) + 1
			if level > #Hunger.LEVELS then
				player:SetAttribute("Hunger", "Starved")
				PlayerCondition.kill(player)
			else
				setLevel(player, level)
			end
		end
		player:SetAttribute("Served", nil)
		player:SetAttribute("Ate", nil)
	end
end

-- whoever the Box brings has eaten
local function onPlayer(player: Player)
	player.CharacterAdded:Connect(function()
		for _, attribute in { "Hunger", "Served", "Ate", "Ration" } do
			player:SetAttribute(attribute, nil)
		end
		PlayerCondition.pace(player)
	end)
end
Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	onPlayer(player)
end

return Meals
