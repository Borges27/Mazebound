--!strict
-- Running for it. Tells the server when this player wants to (Shift, the left stick pressed in, or the button on a phone), and
-- shows what it costs: everybody's stride, breath and folded body, and for this player a line that runs out.
-- The server decides who may and for how long (Server/Sprint, by Shared/Stamina).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Paper = require(Shared:WaitForChild("Paper"))
local Stamina = require(Shared:WaitForChild("Stamina"))

local GROUND_SPEED = 18 -- of the clip at normal playback
local WIDER = 7 -- degrees of view
local SEEN = 80 -- studs
local TIRED = 0.6 -- of the stamina: under this it shows
local PANT = "rbxassetid://94880290956394"
local FOLD = { -- hands on the thighs, as joint turns measured against the legs of Player_Idle
	Waist = CFrame.Angles(math.rad(-34), 0, 0),
	Neck = CFrame.Angles(math.rad(12), 0, 0),
	RightShoulder = CFrame.Angles(math.rad(19), 0, math.rad(-5)),
	LeftShoulder = CFrame.Angles(math.rad(-18), math.rad(-16), 0),
	RightElbow = CFrame.Angles(math.rad(20), 0, 0),
	LeftElbow = CFrame.Angles(math.rad(85), 0, 0),
	RightWrist = CFrame.identity,
	LeftWrist = CFrame.identity,
}

local me = Players.LocalPlayer
local wish = ReplicatedStorage:WaitForChild("Sprint") :: RemoteEvent
local clip = ReplicatedStorage:WaitForChild("LandingAnimations"):WaitForChild("Player_Sprint") :: Animation

---------------------------------------------------------------- asking for it

local held, toggled = false, false
local asked = false
local function ask()
	local wants = held or toggled
	if wants ~= asked then
		asked = wants
		wish:FireServer(wants)
	end
end

local gui = Instance.new("ScreenGui")
gui.Name = "Sprint"
gui.ResetOnSpawn = false

local button = Instance.new("TextButton") -- phones: beside the jump button
button.AnchorPoint = Vector2.new(1, 1)
button.Position = UDim2.new(1, -118, 1, -34)
button.Size = UDim2.fromOffset(58, 58)
button.BackgroundColor3 = Paper.PAPER
button.BackgroundTransparency = 0.25
button.BorderSizePixel = 0
button.FontFace = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold)
button.Text = "Run"
button.TextSize = 15
button.TextColor3 = Paper.INK
button.Visible = false
button.Parent = gui

local context = Instance.new("InputContext")
context.Name = "SprintContext"
local function action(name: string, key: Enum.KeyCode): InputAction
	local new = Instance.new("InputAction")
	new.Name = name
	local binding = Instance.new("InputBinding")
	binding.KeyCode = key
	binding.Parent = new
	new.Parent = context
	return new
end
local hold = action("Hold", Enum.KeyCode.LeftShift)
local toggle = action("Toggle", Enum.KeyCode.ButtonL3)
local tap = Instance.new("InputBinding")
tap.UIButton = button
tap.Parent = toggle
context.Parent = gui
hold.Pressed:Connect(function()
	held = true
	ask()
end)
hold.Released:Connect(function()
	held = false
	ask()
end)
toggle.Pressed:Connect(function()
	toggled = not toggled and Stamina.may(me)
	ask()
end)
me:GetAttributeChangedSignal("Winded"):Connect(function()
	if me:GetAttribute("Winded") then -- the server has dropped the wish: it takes a new one
		held, toggled, asked = false, false, false
	end
end)
me.CharacterAdded:Connect(function()
	held, toggled, asked = false, false, false
end)

---------------------------------------------------------------- what is left

local line = Instance.new("Frame")
line.AnchorPoint = Vector2.new(0.5, 1)
line.Position = UDim2.new(0.5, 0, 1, -124)
line.Size = UDim2.fromOffset(190, 24)
line.BackgroundTransparency = 1
line.Parent = gui
local track, fill = Paper.bar(line, 4)
track.AnchorPoint = Vector2.new(0, 1)
track.Position = UDim2.fromScale(0, 1)
track.BackgroundColor3 = Paper.PAPER
fill.AnchorPoint = Vector2.new(0.5, 0) -- it closes from both ends
fill.Position = UDim2.fromScale(0.5, 0)
fill.Size = UDim2.fromScale(1, 1)
local hint = Paper.text(line, 14, Paper.INK, Enum.FontWeight.Bold)
hint.TextXAlignment = Enum.TextXAlignment.Center
local outline = Instance.new("UIStroke")
outline.Color = Paper.PAPER
outline.Thickness = 1.5
outline.Parent = hint

local learnt = false -- how to, until they have done it once
local function write()
	local left = (me:GetAttribute("Stamina") or 1) :: number
	local winded = me:GetAttribute("Winded") == true
	local may = Stamina.may(me)
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	gui.Enabled = not me:GetAttribute("Underground")
	button.Visible = touch and (may or winded)
	button.BackgroundTransparency = if me:GetAttribute("Sprinting") then 0 else 0.25
	hint.Visible = not learnt and may and not touch and workspace:GetAttribute("MazePhase") ~= "Closed"
	hint.Text = if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then "Press the left stick to run" else "Hold Shift to run"
	TweenService:Create(fill, TweenInfo.new(0.12, Enum.EasingStyle.Linear), {
		Size = UDim2.fromScale(left, 1),
		BackgroundColor3 = if winded then Color3.fromRGB(150, 74, 52) else Paper.INK,
		BackgroundTransparency = if left >= 1 then 1 else 0.1,
	}):Play()
	track.BackgroundTransparency = if left >= 1 then 1 else 0.45
end
me.AttributeChanged:Connect(write)
workspace:GetAttributeChangedSignal("MazePhase"):Connect(write)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(write)
write()
gui.Parent = me:WaitForChild("PlayerGui")

local wide = false
me:GetAttributeChangedSignal("Sprinting"):Connect(function()
	local camera = workspace.CurrentCamera
	local sprinting = me:GetAttribute("Sprinting") == true
	if sprinting then
		learnt = true
	end
	if camera and sprinting ~= wide then
		wide = sprinting
		TweenService:Create(camera, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.Out), { FieldOfView = if wide then 70 + WIDER else 70 }):Play()
	end
end)

---------------------------------------------------------------- bodies

type Body = { joints: { [string]: any }, pant: Sound, fold: number, beat: number }
local bodies: { [Player]: Body } = {}

local function onCharacter(player: Player, character: Model)
	local head = character:WaitForChild("Head", 20)
	local humanoid = character:WaitForChild("Humanoid", 20)
	if not head or not humanoid or player.Character ~= character then
		return
	end
	local joints = {}
	for name in FOLD do
		joints[name] = character:FindFirstChild(name, true)
	end
	local pant = Instance.new("Sound")
	pant.Name = "Pant"
	pant.SoundId = PANT
	pant.Looped = true
	pant.Volume = 0
	pant.RollOffMinDistance = 5
	pant.RollOffMaxDistance = 45
	pant.Parent = head
	bodies[player] = { joints = joints, pant = pant, fold = 0, beat = 0 }
end

-- an Animator that the player owns shows its animations to the others
local function stride(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local animator = humanoid:WaitForChild("Animator") :: Animator
	local root = character:WaitForChild("HumanoidRootPart") :: BasePart
	local track = animator:LoadAnimation(clip)
	track.Looped = true
	track.Priority = Enum.AnimationPriority.Action
	local idle = 0
	local update: RBXScriptConnection
	update = RunService.PreAnimation:Connect(function(dt)
		if me.Character ~= character or humanoid.Health <= 0 then
			update:Disconnect()
			track:Stop(0.1)
			return
		end
		idle = if humanoid.MoveDirection.Magnitude > 0.1 then 0 else idle + dt
		if toggled and idle > 0.3 then -- a toggle ends with the run
			toggled = false
			ask()
		end
		local speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
		local running = me:GetAttribute("Sprinting") == true and speed > Stamina.MOVING and humanoid:GetState() == Enum.HumanoidStateType.Running
		if running ~= track.IsPlaying then
			if running then
				track:Play(0.25)
			else
				track:Stop(0.3)
			end
		end
		if running then
			track:AdjustSpeed(speed / GROUND_SPEED)
		end
	end)
end

local function onPlayer(player: Player)
	local function new(character: Model)
		task.spawn(onCharacter, player, character)
		if player == me then
			task.spawn(stride, character)
		end
	end
	player.CharacterAdded:Connect(new)
	if player.Character then
		new(player.Character)
	end
end
Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	onPlayer(player)
end
Players.PlayerRemoving:Connect(function(player)
	bodies[player] = nil
end)

-- after the animations of the frame: the chest heaves, and who ran out of breath folds over their knees
RunService.PreSimulation:Connect(function(dt)
	local camera = workspace.CurrentCamera
	for player, body in bodies do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = humanoid and humanoid.RootPart
		local left = (player:GetAttribute("Stamina") or 1) :: number
		local effort = math.clamp((TIRED - left) / TIRED, 0, 1)
		local near = camera and root and (root.Position - camera.CFrame.Position).Magnitude < SEEN
		if not humanoid or humanoid.Health <= 0 or not near then
			effort = 0
		end
		body.pant.Volume = effort * 0.55
		if effort > 0 and not body.pant.IsPlaying then
			body.pant:Play()
		elseif effort == 0 and body.pant.IsPlaying then
			body.pant:Stop()
		end
		if not humanoid or not near then
			continue
		end
		body.pant.PlaybackSpeed = 0.95 + 0.2 * effort
		local folded = player:GetAttribute("Winded") == true
			and root ~= nil
			and root.AssemblyLinearVelocity.Magnitude < 1
			and humanoid.FloorMaterial ~= Enum.Material.Air
			and not player:GetAttribute("Carrying")
		body.fold += ((if folded then 1 else 0) - body.fold) * math.min(1, dt * (if folded then 3.5 else 6))
		if body.fold > 0.01 then
			for name, turn in FOLD do
				local joint = body.joints[name]
				if joint then
					joint.Transform = joint.Transform:Lerp(turn, body.fold)
				end
			end
		end
		if effort > 0 then
			body.beat += dt * (5 + 5 * effort) -- radians: up to a breath and a half a second
			local heave = math.sin(body.beat) * math.rad(4) * effort
			local waist, neck = body.joints.Waist, body.joints.Neck
			if waist and neck then
				waist.Transform *= CFrame.Angles(heave, 0, 0)
				neck.Transform *= CFrame.Angles(-heave * 0.6, 0, 0)
			end
		end
	end
end)
