--!strict
-- The one owner of who is sprinting and how much breath they have left. The client only says that it wants to
-- (Client/Sprint); the numbers and the attributes are in Shared/Stamina.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Stamina = require(ReplicatedStorage.Shared.Stamina)
local PlayerCondition = require(script.Parent.PlayerCondition)

local STEP = 0.1

local wish = Instance.new("RemoteEvent")
wish.Name = "Sprint"
wish.Parent = ReplicatedStorage

type Runner = { wants: boolean, left: number, rests: number } -- rests: when it starts to come back
local runners: { [Player]: Runner } = {}

local function set(player: Player, sprinting: boolean)
	if (player:GetAttribute("Sprinting") == true) ~= sprinting then
		player:SetAttribute("Sprinting", if sprinting then true else nil)
		PlayerCondition.pace(player)
	end
end

local function tell(player: Player, left: number)
	player:SetAttribute("Stamina", math.round(left * 100) / 100)
end

wish.OnServerEvent:Connect(function(player, wants)
	local runner = runners[player]
	if runner then
		runner.wants = wants == true
		set(player, runner.wants and Stamina.may(player))
	end
end)

local function step(player: Player, runner: Runner, dt: number)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = humanoid and humanoid.RootPart
	if not humanoid or not root or humanoid.Health <= 0 then
		set(player, false)
		return
	end
	local sprinting = runner.wants and Stamina.may(player)
	local speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
	local strain = Stamina.strain(player)
	local now = os.clock()
	if sprinting and speed > Stamina.MOVING then
		runner.left -= dt / Stamina.LASTS * strain
		runner.rests = now + Stamina.PAUSE
		if runner.left <= 0 then
			player:SetAttribute("Winded", true)
			runner.wants = false -- it takes a new one, or they would stagger from one burst to the next
			sprinting = false
		end
	elseif now >= runner.rests then
		runner.left += dt / (if speed > Stamina.MOVING then Stamina.WALKING else Stamina.STANDING) / strain
		if runner.left >= Stamina.RESTED then
			player:SetAttribute("Winded", nil)
		end
	end
	runner.left = math.clamp(runner.left, 0, 1)
	tell(player, runner.left)
	set(player, sprinting)
end

local function onPlayer(player: Player)
	local runner: Runner = { wants = false, left = 1, rests = 0 }
	runners[player] = runner
	player.CharacterAdded:Connect(function()
		runner.wants, runner.left, runner.rests = false, 1, 0
		player:SetAttribute("Winded", nil)
		set(player, false)
		tell(player, 1)
	end)
end
Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	onPlayer(player)
end
Players.PlayerRemoving:Connect(function(player)
	runners[player] = nil
end)

while true do
	local dt = task.wait(STEP)
	for player, runner in runners do
		step(player, runner, dt)
	end
end
