--!strict
-- The Box, the lift in the middle of the Glade: every morning it brings supplies, whoever has just joined and the dead, who
-- come back as Greenies. CLAUDE.md, sections 2 and 8.3. Server/Session says when it comes, and when it stops.
-- It does not move yet: people and supplies are simply there. What it brings goes straight into the stores.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CharacterSpawner = require(script.Parent.CharacterSpawner)
local PlayerCondition = require(script.Parent.PlayerCondition)
local Roster = require(script.Parent.Roster)

local EATERS = 4 -- living players to one ingredient: half of what they eat in a day
local METAL, FABRIC = 2, 1 -- enough for one snare

local Box = {}

-- how those who left had ended, by UserId: leaving and joining again changes nothing
local fates: { [number]: "Dead" | "Lost" } = {}
local arriving = false -- the first morning: whoever joins comes up at once

local function fateOf(player: Player): ("Dead" | "Lost")?
	if player:GetAttribute("Lost") then
		return "Lost"
	elseif PlayerCondition.get(player) == "Dead" then
		return "Dead"
	end
	return nil
end

local function bringUp(player: Player)
	local fate = fateOf(player) or fates[player.UserId]
	if fate == "Lost" then
		player:SetAttribute("Lost", true)
		return
	end
	fates[player.UserId] = nil
	if fate == "Dead" then
		Roster.demote(player)
	else
		Roster.assign(player)
	end
	task.spawn(CharacterSpawner.spawn, player)
end

local function supply()
	local living = 0
	for _, player in Players:GetPlayers() do
		if PlayerCondition.living(player) then
			living += 1
		end
	end
	local work = ReplicatedStorage:WaitForChild("Work")
	for thing, amount in { Ingredients = math.ceil(living / EATERS), Metal = METAL, Fabric = FABRIC } do
		local name = "Stock_" .. thing
		work:SetAttribute(name, ((work:GetAttribute(name) or 0) :: number) + amount)
	end
end

-- a new session: nobody is dead or lost any more
function Box.begin()
	table.clear(fates)
end

-- the first morning: everybody comes up, and so does whoever joins until it closes
function Box.open()
	arriving = true
	for _, player in Players:GetPlayers() do
		bringUp(player)
	end
end
function Box.close()
	arriving = false
end

-- a morning. On the first day everybody is up already
function Box.bring(people: boolean)
	if people then
		for _, player in Players:GetPlayers() do
			if not PlayerCondition.living(player) then
				bringUp(player)
			end
		end
	end
	supply()
end

Players.PlayerAdded:Connect(function(player)
	if arriving then
		bringUp(player)
	end
end)
Players.PlayerRemoving:Connect(function(player)
	fates[player.UserId] = fateOf(player) or fates[player.UserId]
end)

return Box
