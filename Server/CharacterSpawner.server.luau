--!strict
-- The one owner of player spawning. Every character gets the same R15 body, so animations line up with tools and other players.
-- Height, width, head, collider and animations come from Studio's Avatar Settings; this script fixes what those let through.
-- Automatic spawning is off so the first body a player gets is already the right one. Do not call LoadCharacterAsync elsewhere:
-- it would bring back the player's own body.
local Players = game:GetService("Players")

local DEPTH = 0.85
-- what Avatar Settings gives a 5.5-stud character with Roblox's basic head; measure it again if the height there changes
local BODY_SCALE = 1.0725
-- the R15 legs reach 2 studs below the root part at scale 1; Avatar Settings leaves less, and the feet sink into the ground
local HIP_HEIGHT = 2 * BODY_SCALE
local ATTEMPTS = 3
local RETRY_DELAY = 1
local PLAIN_SKIN = Color3.fromRGB(163, 162, 165)

Players.CharacterAutoLoads = false

-- for when there is no avatar to load; without a colour the skin would be black
local function plainLook(): HumanoidDescription
	local look = Instance.new("HumanoidDescription")
	look.HeadColor = PLAIN_SKIN
	look.TorsoColor = PLAIN_SKIN
	look.LeftArmColor = PLAIN_SKIN
	look.RightArmColor = PLAIN_SKIN
	look.LeftLegColor = PLAIN_SKIN
	look.RightLegColor = PLAIN_SKIN
	return look
end

-- the player's own look; test players in Studio have no account to read it from
local function lookOf(player: Player): HumanoidDescription
	if player.CharacterAppearanceId <= 0 then
		return plainLook()
	end
	return Players:GetHumanoidDescriptionFromUserIdAsync(player.CharacterAppearanceId)
end

-- Avatar Settings counts the head in the height, so a tall head would leave the player with a smaller body
local function evenOut(humanoid: Humanoid)
	local height = humanoid:FindFirstChild("BodyHeightScale") :: NumberValue
	local correction = BODY_SCALE / height.Value
	for _, name in { "BodyHeightScale", "BodyWidthScale", "BodyDepthScale", "HeadScale" } do
		local scale = humanoid:FindFirstChild(name) :: NumberValue
		scale.Value *= correction
	end
	humanoid.HipHeight = HIP_HEIGHT -- last: scaling moves it
end

local function spawnWith(player: Player, look: HumanoidDescription)
	look.BodyTypeScale = 0
	look.ProportionScale = 0
	look.DepthScale = DEPTH
	-- 0 is Roblox's basic part
	look.Torso = 0
	look.LeftArm = 0
	look.RightArm = 0
	look.LeftLeg = 0
	look.RightLeg = 0
	player:LoadCharacterWithHumanoidDescriptionAsync(look)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		evenOut(humanoid)
	end
end

local function spawnCharacter(player: Player)
	for _ = 1, ATTEMPTS do
		if not player.Parent then
			return
		end
		local ok, problem = pcall(function()
			spawnWith(player, lookOf(player))
		end)
		if ok then
			return
		end
		warn(`Could not load the avatar of {player.Name}: {problem}`)
		task.wait(RETRY_DELAY)
	end
	-- a plain character is better than none
	if player.Parent then
		spawnWith(player, plainLook())
	end
end

local function onCharacter(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid or not humanoid:IsA("Humanoid") then
		return
	end
	humanoid.Died:Once(function()
		task.wait(Players.RespawnTime)
		if player.Character == character then
			spawnCharacter(player)
		end
	end)
end

local function onPlayer(player: Player)
	player.CharacterAdded:Connect(function(character)
		onCharacter(player, character)
	end)
	spawnCharacter(player)
end

Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayer, player)
end
