--!strict
-- The one owner of who does what. Others read it from attributes on the Player:
--   Profession       - what the player was given
--   Duty_<profession> - how fast the player does that work: 1, 0.5 when covering for lack of anyone better, or nothing
-- Slots are dealt at random when a session begins; whoever comes later takes the first free one. Who comes back from the dead has
-- none: a Greenie, who helps with everything at half speed.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Professions = require(ReplicatedStorage.Shared.Professions)

local UNTRAINED = 0.5

local Roster = {}

local function count(profession: string, living: boolean): number
	local total = 0
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("Profession") == profession and not (living and player:GetAttribute("Condition") == "Dead") then
			total += 1
		end
	end
	return total
end

local function pick(): string
	local slots = {}
	for _, profession in Professions.SLOTS do
		slots[profession] = (slots[profession] or 0) + 1
		if count(profession, false) < slots[profession] then
			return profession
		end
	end
	-- the lobby is over the professions' slots, which are the leaders' places: help where there are fewest
	local fewest = Professions.SLOTS[1]
	for profession in Professions.TASKS do
		if count(profession, true) < count(fewest, true) then
			fewest = profession
		end
	end
	return fewest
end

function Roster.duty(player: Player, profession: string): number?
	local own = player:GetAttribute("Profession")
	if own == nil then
		return nil -- not here yet
	elseif own == profession then
		return 1
	elseif own == Professions.GREENIE then
		return UNTRAINED
	elseif count(profession, true) > 0 then
		return nil
	end
	local cover = Professions.COVERED_BY[profession]
	if cover and count(cover, true) > 0 then
		return if own == cover then 1 else nil
	end
	return UNTRAINED
end

local function refresh()
	for _, player in Players:GetPlayers() do
		for profession in Professions.TASKS do
			player:SetAttribute("Duty_" .. profession, Roster.duty(player, profession))
		end
	end
end

local function onPlayer(player: Player)
	player:GetAttributeChangedSignal("Profession"):Connect(refresh)
	player:GetAttributeChangedSignal("Condition"):Connect(refresh)
	refresh()
end

-- the first free slot, for a player without one
function Roster.assign(player: Player)
	if not player:GetAttribute("Profession") then
		player:SetAttribute("Profession", pick())
	end
end

function Roster.demote(player: Player)
	player:SetAttribute("Profession", Professions.GREENIE)
end

-- a new session: everybody's slot, in a random order
function Roster.deal()
	local players = Players:GetPlayers()
	for _, player in players do
		player:SetAttribute("Profession", nil)
	end
	Random.new():Shuffle(players)
	for _, player in players do
		Roster.assign(player)
	end
end

function Roster.start()
	Players.PlayerAdded:Connect(onPlayer)
	Players.PlayerRemoving:Connect(function()
		task.defer(refresh) -- once the player is gone from the list
	end)
	for _, player in Players:GetPlayers() do
		onPlayer(player)
	end
end

return Roster
