--!strict
-- The Box, the lift in the middle of the Glade: every morning it brings supplies, whoever has just joined and the dead, who
-- come back as Greenies. CLAUDE.md, sections 2 and 8.3. Server/Session says when it comes, and when it stops.
-- Clients move it (Client/Box), all from the same seconds of server time (Shared/Ride):
--   BoxRide of workspace - when it last started to come up; BoxLeft - when it last went down
--   BoxRide of a player  - when they started to come up with it. On the first morning, whoever joins late comes up alone
--   BoxPlace of a player - where in the cage they stand
-- On the server whoever is coming up is already at the top, held still until the gates open.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CharacterSpawner = require(script.Parent.CharacterSpawner)
local PlayerCondition = require(script.Parent.PlayerCondition)
local Ride = require(ReplicatedStorage.Shared.Ride)
local Roster = require(script.Parent.Roster)

local EATERS = 4 -- living players to one ingredient: half of what they eat in a day
local METAL, FABRIC = 2, 1 -- enough for one snare
local PATIENCE = 15 -- seconds to wait for somebody's game to load before the Box starts without them
local STAY = 20 -- seconds it stands open after it arrives
local INSIDE = 15 -- half the cage, and the swing of the gates

-- in the order they fill up: first where there is most room, all with a way to either gate
local PLACES: { Vector3 } = {}
-- they lie there at first, 5 studs long with the feet to the south: each row lies in the gaps of the one before
for _, row in { { -2, 0 }, { 2.4, 2.1 }, { -6.3, -1.5 }, { 5.85, 0 } } do
	for _, x in { 0, -4.2, 4.2, -8.2, 8.2 } do
		table.insert(PLACES, Vector3.new(x + row[2], Ride.FLOOR, row[1] + x * 0.06)) -- not in ranks
	end
end

local Box = {}

local ready = Instance.new("RemoteEvent") -- from a client that can draw the ride
ready.Name = "BoxReady"
ready.Parent = ReplicatedStorage
local skip = Instance.new("RemoteEvent") -- from a client that wants to be up at once
skip.Name = "BoxSkip"
skip.Parent = ReplicatedStorage

-- how those who left had ended, by UserId: leaving and joining again changes nothing
local fates: { [number]: "Dead" | "Lost" } = {}
local arriving = false -- the first morning: whoever joins comes up too
local loaded: { [Player]: boolean } = {}
local aboard: { [Player]: Model } = {} -- held still, with the body they are held in
local session = 0

local function now(): number
	return workspace:GetServerTimeNow()
end

local function fateOf(player: Player): ("Dead" | "Lost")?
	if player:GetAttribute("Lost") then
		return "Lost"
	elseif PlayerCondition.get(player) == "Dead" then
		return "Dead"
	end
	return nil
end

local function land(player: Player)
	local character = aboard[player]
	aboard[player] = nil
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		root.Anchored = false
	end
end

local function freePlace(): number
	local taken: { [number]: boolean } = {}
	for other in aboard do
		taken[(other:GetAttribute("BoxPlace") or 0) :: number] = true
	end
	for index in PLACES do
		if not taken[index] then
			return index
		end
	end
	return math.random(#PLACES)
end

-- puts a player in the cage. Returns false when the Box does not bring them
local function board(player: Player): boolean
	local fate = fateOf(player) or fates[player.UserId]
	if fate == "Lost" then
		player:SetAttribute("Lost", true)
		return false
	end
	fates[player.UserId] = nil
	if fate == "Dead" then
		Roster.demote(player)
	else
		Roster.assign(player)
	end
	player:SetAttribute("BoxRide", nil)
	CharacterSpawner.spawn(player)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not root or not humanoid then
		return false
	end
	local place = freePlace()
	player:SetAttribute("BoxPlace", place)
	aboard[player] = character
	root.Anchored = true
	local foot = PLACES[place]
	character:PivotTo(CFrame.new(foot + Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)) * CFrame.Angles(0, math.pi, 0)) -- facing the south gate
	return true
end

-- a player who is aboard comes up with the Box that starts then
local function ride(player: Player, start: number)
	local character = aboard[player]
	if not character then
		return
	end
	player:SetAttribute("BoxRide", start)
	task.delay(start + Ride.LENGTH - now(), function()
		if aboard[player] == character then
			land(player)
		end
	end)
end

local function waitFor(player: Player, limit: number)
	local since = os.clock()
	while not loaded[player] and player.Parent and os.clock() - since < limit do
		task.wait(0.1)
	end
end

-- it goes down again once everybody is off it
local function leaveLater()
	local this = session
	task.spawn(function()
		local start = workspace:GetAttribute("BoxRide") :: number?
		if not start then
			return
		end
		task.wait(math.max(0, start + Ride.LENGTH + STAY - now()))
		while session == this do
			local empty = next(aboard) == nil
			for _, player in Players:GetPlayers() do
				local character = player.Character
				local at = if character then character:GetPivot().Position else nil
				if at and math.abs(at.X) < INSIDE and math.abs(at.Z) < INSIDE and math.abs(at.Y) < 20 then
					empty = false
				end
			end
			if empty then
				workspace:SetAttribute("BoxLeft", now())
				return
			end
			task.wait(1)
		end
	end)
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

-- a new session: nobody is dead or lost any more, and the Box is at the bottom
function Box.begin()
	session += 1
	table.clear(fates)
	table.clear(aboard)
	workspace:SetAttribute("BoxRide", nil)
	workspace:SetAttribute("BoxLeft", nil)
	for _, player in Players:GetPlayers() do
		player:SetAttribute("BoxRide", nil)
	end
end

-- the first morning: everybody comes up together as soon as their games have loaded, and whoever joins after that comes up alone
function Box.open()
	local first = Players:GetPlayers()
	local waiting = #first
	for _, player in first do
		task.spawn(function()
			if board(player) then
				waitFor(player, PATIENCE)
			end
			waiting -= 1
		end)
	end
	arriving = true
	local since = os.clock()
	while waiting > 0 and os.clock() - since < PATIENCE + 3 do
		task.wait(0.1)
	end
	local start = now() + 0.5
	workspace:SetAttribute("BoxRide", start)
	for _, player in Players:GetPlayers() do
		if aboard[player] and not player:GetAttribute("BoxRide") then
			ride(player, start)
		end
	end
end
function Box.close()
	arriving = false
	leaveLater()
end

-- a morning. On the first day everybody is up already, and so is what came with them
function Box.bring(people: boolean)
	if not people then
		supply()
		return
	end
	local this = session
	local start = now() + 1.5 -- long enough to load the bodies of those who come
	workspace:SetAttribute("BoxRide", start)
	for _, player in Players:GetPlayers() do
		if not PlayerCondition.living(player) then
			task.spawn(function()
				if board(player) then
					ride(player, start)
				end
			end)
		end
	end
	task.delay(start + Ride.LENGTH - now(), function()
		if session == this then
			supply()
		end
	end)
	leaveLater()
end

ready.OnServerEvent:Connect(function(player)
	loaded[player] = true
end)
skip.OnServerEvent:Connect(function(player)
	if aboard[player] and player:GetAttribute("BoxRide") then
		player:SetAttribute("BoxRide", now() - Ride.LENGTH)
		land(player)
	end
end)
Players.PlayerAdded:Connect(function(player)
	if arriving and board(player) then
		waitFor(player, PATIENCE)
		if not player:GetAttribute("BoxRide") then -- the others may have taken them along by now
			ride(player, now() + 0.3)
		end
	end
end)
Players.PlayerRemoving:Connect(function(player)
	fates[player.UserId] = fateOf(player) or fates[player.UserId]
	aboard[player], loaded[player] = nil, nil
end)

return Box
