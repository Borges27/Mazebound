--!strict
-- The one owner of a player's condition. Injured, Infected and Dead are separate states and never stand in for each other.
-- Others read it from attributes on the Player:
--   Condition      - "Healthy", "Injured", "Infected" or "Dead"
--   InfectionStage - "Infection", "Symptoms" or "Critical"; only set while Infected
local Players = game:GetService("Players")
local StarterPlayer = game:GetService("StarterPlayer")

export type Condition = "Healthy" | "Injured" | "Infected" | "Dead"

-- first values, to be balanced
local STAGES = {
	{ name = "Infection", duration = 60, speed = 1 },
	{ name = "Symptoms", duration = 90, speed = 0.75 },
	{ name = "Critical", duration = 60, speed = 0.5 },
}
local INJURED_SPEED = 0.8
local UNTREATED_SURVIVAL = 0.35 -- chance of pulling through with no cure at all

local PlayerCondition = {}

local random = Random.new()
local infections: { [Player]: thread } = {}

local function humanoidOf(player: Player): Humanoid?
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

local function set(player: Player, condition: Condition, speed: number)
	player:SetAttribute("Condition", condition)
	if condition ~= "Infected" then
		player:SetAttribute("InfectionStage", nil)
	end
	local humanoid = humanoidOf(player)
	if humanoid then
		humanoid.WalkSpeed = StarterPlayer.CharacterWalkSpeed * speed
	end
end

local function stopInfection(player: Player)
	local infection = infections[player]
	infections[player] = nil
	if infection and infection ~= coroutine.running() then
		task.cancel(infection)
	end
end

function PlayerCondition.get(player: Player): Condition
	return (player:GetAttribute("Condition") or "Healthy") :: Condition
end

-- hurt without being stung; an infected player stays infected
function PlayerCondition.injure(player: Player, damage: number)
	local humanoid = humanoidOf(player)
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	humanoid.Health -= damage
	if humanoid.Health > 0 and PlayerCondition.get(player) ~= "Infected" then
		set(player, "Injured", INJURED_SPEED)
	end
end

-- a sting never kills by itself: it starts the infection
function PlayerCondition.sting(player: Player, damage: number)
	local humanoid = humanoidOf(player)
	if not humanoid or humanoid.Health <= 0 then
		return
	end
	humanoid.Health = math.max(1, humanoid.Health - damage)
	if infections[player] then
		return -- already infected: a second sting does not restart it
	end
	infections[player] = task.spawn(function()
		for _, stage in STAGES do
			player:SetAttribute("InfectionStage", stage.name)
			set(player, "Infected", stage.speed)
			task.wait(stage.duration)
		end
		if random:NextNumber() < UNTREATED_SURVIVAL then
			PlayerCondition.recover(player)
		else
			PlayerCondition.kill(player)
		end
	end)
end

function PlayerCondition.recover(player: Player)
	if PlayerCondition.get(player) == "Dead" then
		return
	end
	stopInfection(player)
	set(player, "Healthy", 1)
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
	stopInfection(player)
	set(player, "Healthy", 1)
	humanoid.Died:Once(function()
		if player.Character == character then
			stopInfection(player)
			set(player, "Dead", 1)
		end
	end)
	humanoid.HealthChanged:Connect(function(health)
		if health >= humanoid.MaxHealth and PlayerCondition.get(player) == "Injured" then
			set(player, "Healthy", 1)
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
Players.PlayerRemoving:Connect(stopInfection)

return PlayerCondition
