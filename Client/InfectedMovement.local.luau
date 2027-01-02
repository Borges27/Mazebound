--!strict
-- How this player's own body moves while infected. An Animator that the player owns shows its animations to everybody.
--   Infection - moves as always, with a hand on the sting
--   Symptoms  - staggers, shivers and coughs
--   Critical  - drags a foot, folded over, and the legs give
-- The clips are in ReplicatedStorage.InfectedAnimations. In the air Roblox's own animations take over again.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

type Gait = { idle: string, move: string, speed: number } -- speed: studs per second of the move clip at normal playback

local GAITS: { [string]: Gait } = {
	Symptoms = { idle = "Symptoms_Idle", move = "Symptoms_Move", speed = 12 },
	Critical = { idle = "Critical_Idle", move = "Critical_Move", speed = 8 },
}
local ARM = "Infected_Arm"
local FADE = 0.35
local MOVING = 0.5 -- studs per second
local ON_FOOT = { [Enum.HumanoidStateType.Running] = true, [Enum.HumanoidStateType.Landed] = true }

local player = Players.LocalPlayer
local clips = ReplicatedStorage:WaitForChild("InfectedAnimations")

local function onCharacter(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local animator = humanoid:WaitForChild("Animator") :: Animator
	local root = character:WaitForChild("HumanoidRootPart") :: BasePart
	local tracks: { [string]: AnimationTrack } = {}
	local playing: string? = nil

	-- all of them now: a clip takes about a second to download, and the first stage would start without it
	for _, clip in clips:GetChildren() do
		local track = animator:LoadAnimation(clip :: Animation)
		track.Looped = true
		-- over the default movement, under a Griever's grip; the hand stays on the sting in a sprint too
		track.Priority = if clip.Name == ARM then Enum.AnimationPriority.Action2 else Enum.AnimationPriority.Action
		tracks[clip.Name] = track
	end

	local update
	update = RunService.PreAnimation:Connect(function()
		if player.Character ~= character or humanoid.Health <= 0 then
			update:Disconnect()
			for _, track in tracks do
				track:Stop(0.1)
			end
			return
		end
		local stage = player:GetAttribute("InfectionStage")
		local gait = GAITS[stage :: string]
		local velocity = root.AssemblyLinearVelocity
		local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
		local wanted: string? = nil
		if gait and ON_FOOT[humanoid:GetState()] then
			wanted = if speed > MOVING then gait.move else gait.idle
		elseif stage == "Infection" then
			wanted = ARM
		end
		if wanted ~= playing then
			if playing then
				tracks[playing]:Stop(FADE)
			end
			if wanted then
				tracks[wanted]:Play(FADE)
			end
			playing = wanted
		end
		if gait and wanted == gait.move then
			tracks[gait.move]:AdjustSpeed(speed / gait.speed)
		end
	end)
end

player.CharacterAdded:Connect(onCharacter)
if player.Character then
	onCharacter(player.Character)
end
