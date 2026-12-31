--!strict
-- The moment this player's body meets the ground. Roblox has a jump and a fall, but nothing for the landing.
-- Everybody sees it: an Animator that the player owns shows its animations to the others.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local SOFT = 25 -- studs per second downwards; under this it is a step, not a landing
local HARD = 75 -- a fall of about 14 studs; a jump on flat ground lands at 50
local MOVING = 2
local RUNNING_WEIGHT = 0.6 -- the legs keep running under the dip, or the feet would slide
local RUNNING_TIME = 0.18

local player = Players.LocalPlayer
local clips = ReplicatedStorage:WaitForChild("LandingAnimations")

local function onCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local animator = humanoid:WaitForChild("Animator") :: Animator
	local root = character:WaitForChild("HumanoidRootPart") :: BasePart

	local function load(name: string): AnimationTrack
		local track = animator:LoadAnimation(clips:WaitForChild(name) :: Animation)
		track.Looped = false
		track.Priority = Enum.AnimationPriority.Action2 -- over the infected movement, under a Griever's grip
		return track
	end
	local soft, hard = load("Player_Land"), load("Player_LandHard")

	local fallSpeed = 0
	local falling = RunService.PreSimulation:Connect(function()
		if humanoid:GetState() == Enum.HumanoidStateType.Freefall then
			fallSpeed = -root.AssemblyLinearVelocity.Y
		end
	end)
	humanoid.StateChanged:Connect(function(_, state)
		if state ~= Enum.HumanoidStateType.Landed then
			if state == Enum.HumanoidStateType.Jumping then
				soft:Stop(0.1)
				hard:Stop(0.1)
			end
			return
		end
		local speed = fallSpeed
		fallSpeed = 0
		if speed < SOFT then
			return
		end
		local track = if speed > HARD then hard else soft
		if humanoid.MoveDirection.Magnitude * humanoid.WalkSpeed > MOVING then
			track:Play(0.05, RUNNING_WEIGHT)
			task.delay(RUNNING_TIME, track.Stop, track, 0.25)
		else
			track:Play(0.05)
		end
	end)
	-- starting to walk does not wait for the end of the landing
	humanoid:GetPropertyChangedSignal("MoveDirection"):Connect(function()
		if humanoid.MoveDirection.Magnitude > 0 then
			for _, track in { soft, hard } do
				if track.IsPlaying and track.WeightTarget == 1 then -- the running one is short and stops by itself
					track:Stop(0.2)
				end
			end
		end
	end)
	character.Destroying:Once(function()
		falling:Disconnect()
	end)
end

player.CharacterAdded:Connect(onCharacter)
if player.Character then
	onCharacter(player.Character)
end
