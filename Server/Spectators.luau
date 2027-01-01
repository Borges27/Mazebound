--!strict
-- Players without a living character watch the living ones. The server chooses whom, and has the world around them sent to the
-- watcher; the attribute Watching of the watcher is the UserId of the watched (Client/Spectating).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerCondition = require(script.Parent.PlayerCondition)

local LINGER = 4 -- seconds a player stays with their own body after dying

local Spectators = {}

local since: { [Player]: number } = {} -- when each stopped living

local function watchable(): { Player }
	local found: { Player } = {}
	for _, player in Players:GetPlayers() do
		if PlayerCondition.living(player) and player.Character and player.Character.PrimaryPart then
			table.insert(found, player)
		end
	end
	table.sort(found, function(a: Player, b: Player)
		return a.UserId < b.UserId
	end)
	return found
end

local function watch(player: Player, target: Player?)
	player:SetAttribute("Watching", if target then target.UserId else nil)
	player.ReplicationFocus = if target and target.Character then target.Character.PrimaryPart else nil
end

-- the next one, or the same while still alive when not asked to move on
local function choose(player: Player, onward: boolean)
	local all = watchable()
	local watched = player:GetAttribute("Watching")
	local index = 0
	for i, other in all do
		if other.UserId == watched then
			index = i
		end
	end
	if index == 0 or onward then
		index = index % math.max(#all, 1) + 1
	end
	watch(player, all[index])
end

function Spectators.start()
	local remote = Instance.new("RemoteEvent")
	remote.Name = "WatchNext"
	remote.Parent = ReplicatedStorage
	remote.OnServerEvent:Connect(function(player)
		if player:GetAttribute("Watching") then
			choose(player, true)
		end
	end)
	Players.PlayerRemoving:Connect(function(player)
		since[player] = nil
	end)
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				if PlayerCondition.living(player) then
					since[player] = nil
					if player:GetAttribute("Watching") then
						watch(player, nil)
					end
				else
					since[player] = since[player] or os.clock()
					if os.clock() - since[player] > LINGER then
						choose(player, false)
					end
				end
			end
			task.wait(0.5)
		end
	end)
end

return Spectators
