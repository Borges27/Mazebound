--!strict
-- The one owner of a player's condition. Injured, Infected and Dead are separate states and never stand in for each other.
-- Others read it from attributes on the Player:
--   Condition      - "Healthy", "Injured", "Infected" or "Dead"; nothing before the Box first brings them
--   InfectionStage - "Infection", "Symptoms" or "Critical"; only set while Infected
--   Lost           - true when the infection took them: they never come back
--   Escaped        - true once they are out of the maze (Server/Session)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Cold = require(ReplicatedStorage.Shared.Cold)
local Hunger = require(ReplicatedStorage.Shared.Hunger)
local Stamina = require(ReplicatedStorage.Shared.Stamina)

export type Condition = "Healthy" | "Injured" | "Infected" | "Dead"

-- first values, to be balanced. An infection goes on one stage with each dawn
local STAGES = {
	{ name = "Infection", speed = 1 },
	{ name = "Symptoms", speed = 0.75 },
	{ name = "Critical", speed = 0.5 },
}
local INJURED_SPEED = 0.8
local UNTREATED_SURVIVAL = 0.1 -- chance of pulling through with no cure at all

local PlayerCondition = {}

local random = Random.new()

local function humanoidOf(player: Player): Humanoid?
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

-- how fast the player walks, and whether wounds heal by themselves, from everything that weighs on them
function PlayerCondition.pace(player: Player)
	local speed = Hunger.move(player) * Cold.move(player) * (if player:GetAttribute("Sprinting") then Stamina.FASTER else 1)
	if player:GetAttribute("Condition") == "Injured" then
		speed *= INJURED_SPEED
	end
	for _, stage in STAGES do
		if player:GetAttribute("InfectionStage") == stage.name then
			speed *= stage.speed
		end
	end
	local humanoid = humanoidOf(player)
	if humanoid then
		humanoid.WalkSpeed = StarterPlayer.CharacterWalkSpeed * speed
	end
	-- Roblox's own script, which gives health back little by little
	local recovery = player.Character and player.Character:FindFirstChild("Health")
	if recovery and recovery:IsA("Script") then
		recovery.Enabled = Hunger.level(player) == 0 and Cold.level(player) < 2
	end
end

local function set(player: Player, condition: Condition)
	player:SetAttribute("Condition", condition)
	if condition ~= "Infected" then
		player:SetAttribute("InfectionStage", nil)
	end
	PlayerCondition.pace(player)
end

local function infect(player: Player, stage: number)
	player:SetAttribute("InfectionStage", STAGES[stage].name)
	set(player, "Infected")
end

function PlayerCondition.get(player: Player): Condition
	return (player:GetAttribute("Condition") or "Healthy") :: Condition
end

-- in the Glade or the maze, and alive
function PlayerCondition.living(player: Player): boolean
	local condition = player:GetAttribute("Condition")
	return condition ~= nil and condition ~= "Dead" and not player:GetAttribute("Escaped")
end

-- how many are alive, which is what food and firewood are counted by
function PlayerCondition.count(): number
	local living = 0
	for _, player in Players:GetPlayers() do
		if PlayerCondition.living(player) then
			living += 1
		end
	end
	return living
end

-- as somebody who has not arrived yet, for a new session
function PlayerCondition.clear(player: Player)
	for _, attribute in { "Condition", "InfectionStage", "Lost", "Escaped" } do
		player:SetAttribute(attribute, nil)
	end
end

-- hurt without being stung; an infected player stays infected
function PlayerCondition.injure(player: Player, damage: number)
	local humanoid = humanoidOf(player)
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	humanoid.Health -= damage
	if humanoid.Health > 0 and PlayerCondition.get(player) ~= "Infected" then
		set(player, "Injured")
	end
end

-- a sting never kills by itself: it starts the infection
function PlayerCondition.sting(player: Player, damage: number)
	local humanoid = humanoidOf(player)
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	humanoid.Health = math.max(1, humanoid.Health - damage)
	if PlayerCondition.get(player) == "Infected" then
		return -- already infected: a second sting does not restart it
	end
	infect(player, 1)
end

-- every infection goes on one stage. After the last one the player pulls through or is lost
function PlayerCondition.dawn()
	for _, player in Players:GetPlayers() do
		local stage = 0
		for number, entry in STAGES do
			if player:GetAttribute("InfectionStage") == entry.name then
				stage = number
			end
		end
		if stage == 0 then
			continue
		elseif stage < #STAGES then
			infect(player, stage + 1)
		elseif random:NextNumber() < UNTREATED_SURVIVAL then
			PlayerCondition.recover(player)
		else
			player:SetAttribute("Lost", true)
			PlayerCondition.kill(player)
		end
	end
end

function PlayerCondition.recover(player: Player)
	if PlayerCondition.get(player) == "Dead" then
		return
	end
	set(player, "Healthy")
end

function PlayerCondition.kill(player: Player)
	local humanoid = humanoidOf(player)
	if humanoid then
		humanoid.Health = 0 -- Died sets the state
	end
end

local function onCharacter(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid or not humanoid:IsA("Humanoid") or player.Character ~= character then
		return
	end
	set(player, "Healthy")
	humanoid.Died:Once(function()
		if player.Character == character then
			set(player, "Dead")
		end
	end)
	humanoid.HealthChanged:Connect(function(health)
		if health >= humanoid.MaxHealth and PlayerCondition.get(player) == "Injured" then
			set(player, "Healthy")
		end
	end)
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

return PlayerCondition
