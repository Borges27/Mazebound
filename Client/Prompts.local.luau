--!strict
-- The prompts of the work: shows only those this player can use now, draws them, and lets them put down what they carry.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Hunger = require(Shared:WaitForChild("Hunger"))
local Paper = require(Shared:WaitForChild("Paper"))

local TAG = "WorkPrompt"
local ALONG = "WorkAlong"

local player = Players.LocalPlayer
local work = ReplicatedStorage:WaitForChild("Work")
local putDown = work:WaitForChild("PutDown") :: RemoteEvent

---------------------------------------------------------------- which ones

-- the one being held: the others step aside, or a nearer one would cut the work short when the body moves to it
local busy: ProximityPrompt? = nil

local function show(prompt: ProximityPrompt)
	local profession = prompt:GetAttribute("Profession") :: string?
	local speed = if profession then player:GetAttribute("Duty_" .. profession) :: number? else 1
	local own = player.Character ~= nil and prompt:IsDescendantOf(player.Character)
	local sketches = not prompt:GetAttribute("NeedsSketches")
		or ((player:GetAttribute("Sketches") or 0) :: number) + ((player:GetAttribute("Clues") or 0) :: number) > 0
	local meal = prompt:GetAttribute("Meal") :: string?
	local usable = speed ~= nil
		and own == (prompt:GetAttribute("Own") == true)
		and (not meal or Hunger.may(player, meal))
		and sketches
		and prompt:GetAttribute("Ready") == true
		and prompt:GetAttribute("Carrying") == (player:GetAttribute("Carrying") or "")
	prompt:SetAttribute("Usable", usable) -- for Client/Guide
	prompt.Enabled = usable and (busy == nil or busy == prompt)
	if speed then
		prompt.HoldDuration = (prompt:GetAttribute("Hold") :: number) / (if profession then speed * Hunger.work(player) else speed)
	end
end

local function onPrompt(prompt: Instance)
	if prompt:IsA("ProximityPrompt") then
		prompt.MaxActivationDistance = prompt:GetAttribute("Reach") :: number
		show(prompt)
		prompt:GetAttributeChangedSignal("Ready"):Connect(function()
			show(prompt)
		end)
	end
end

---------------------------------------------------------------- how they look

local gui = Instance.new("ScreenGui")
gui.Name = "Prompts"
gui.ResetOnSpawn = false

local QUICK = TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local PUNCH = TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

local function keyName(prompt: ProximityPrompt, input: Enum.ProximityPromptInputType): string
	if input == Enum.ProximityPromptInputType.Gamepad then
		return if prompt.GamepadKeyCode == Enum.KeyCode.ButtonY then "Y" elseif prompt.GamepadKeyCode == Enum.KeyCode.DPadUp then "Up" else "X"
	elseif input == Enum.ProximityPromptInputType.Touch then
		return "Hold"
	end
	return prompt.KeyboardKeyCode.Name
end

local function draw(prompt: ProximityPrompt, input: Enum.ProximityPromptInputType)
	local card = Instance.new("TextButton") -- the whole card is the button on a phone
	card.AutoButtonColor = false
	card.Text = ""
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Size = UDim2.fromOffset(150, 52)
	card.BackgroundColor3 = Paper.PAPER
	card.BackgroundTransparency = 0.12
	card.BorderSizePixel = 0
	local scale = Instance.new("UIScale")
	scale.Scale = 0.8
	scale.Parent = card

	local content = Instance.new("Frame")
	content.BackgroundTransparency = 1
	content.Size = UDim2.fromScale(0, 1)
	content.AutomaticSize = Enum.AutomaticSize.X
	content.Parent = card
	Paper.pad(content, 9, 8)
	content:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		card.Size = UDim2.fromOffset(content.AbsoluteSize.X / scale.Scale, 52)
	end)
	local row = Paper.list(content, 10)
	row.FillDirection = Enum.FillDirection.Horizontal
	row.VerticalAlignment = Enum.VerticalAlignment.Center

	local key = Paper.text(content, if input == Enum.ProximityPromptInputType.Touch then 13 else 18, Paper.PAPER, Enum.FontWeight.Bold)
	key.Text = keyName(prompt, input)
	key.BackgroundTransparency = 0
	key.BackgroundColor3 = Paper.INK
	key.TextXAlignment = Enum.TextXAlignment.Center
	key.TextWrapped = false
	key.AutomaticSize = Enum.AutomaticSize.X
	key.Size = UDim2.fromOffset(32, 32)
	Paper.pad(key, 6, 0)

	local words = Instance.new("Frame")
	words.BackgroundTransparency = 1
	words.AutomaticSize = Enum.AutomaticSize.XY
	words.LayoutOrder = 1
	words.Parent = content
	Paper.list(words, 1)
	for i, line in { { prompt.ActionText, 16, Paper.INK }, { prompt.ObjectText, 12, Paper.FADED } } :: { any } do
		local label = Paper.text(words, line[2], line[3], if i == 1 then Enum.FontWeight.Bold else nil)
		label.Text = line[1]
		label.LayoutOrder = i
		label.TextWrapped = false
		label.AutomaticSize = Enum.AutomaticSize.XY
		label.Size = UDim2.new()
	end

	local track, fill = Paper.bar(card, 4)
	track.AnchorPoint = Vector2.new(0, 1)
	track.Position = UDim2.fromScale(0, 1)
	track.Visible = prompt.HoldDuration > 0

	card.InputBegan:Connect(function(pressed)
		if pressed.UserInputType == Enum.UserInputType.Touch or pressed.UserInputType == Enum.UserInputType.MouseButton1 then
			prompt:InputHoldBegin()
		end
	end)
	card.InputEnded:Connect(function(pressed)
		if pressed.UserInputType == Enum.UserInputType.Touch or pressed.UserInputType == Enum.UserInputType.MouseButton1 then
			prompt:InputHoldEnd()
		end
	end)
	-- over the work, but never off the screen
	local function follow()
		local camera = workspace.CurrentCamera
		local place = prompt.Parent
		if not camera or not place then
			return
		end
		if prompt:GetAttribute("Own") then -- of the player, not of a place: above the button that puts things down
			card.Position = UDim2.new(0.5, 0, 1, -82)
			return
		end
		local at = if place:IsA("Attachment") then place.WorldPosition else (place :: BasePart).Position
		local point = camera:WorldToViewportPoint(at + Vector3.new(0, 1.8, 0))
		local view, half = camera.ViewportSize, card.AbsoluteSize / 2
		card.Visible = point.Z > 0
		card.Position = UDim2.fromOffset(
			math.clamp(point.X, half.X + 8, view.X - half.X - 8) - gui.AbsolutePosition.X + prompt.UIOffset.X,
			math.clamp(point.Y, view.Y * 0.28, view.Y - 110) - gui.AbsolutePosition.Y + prompt.UIOffset.Y
		)
	end
	follow()
	card.Parent = gui
	TweenService:Create(scale, PUNCH, { Scale = 1 }):Play()

	local filling: Tween? = nil
	local holding = false
	local connections = {
		RunService.PreRender:Connect(follow),
		prompt.PromptButtonHoldBegan:Connect(function()
			holding = true
			filling = TweenService:Create(fill, TweenInfo.new(prompt.HoldDuration, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(1, 1) });
			(filling :: Tween):Play()
			TweenService:Create(card, QUICK, { BackgroundTransparency = 0 }):Play()
		end),
		prompt.PromptButtonHoldEnded:Connect(function()
			holding = false
			if filling then
				filling:Cancel()
			end
			TweenService:Create(fill, QUICK, { Size = UDim2.fromScale(0, 1) }):Play()
			TweenService:Create(card, QUICK, { BackgroundTransparency = 0.12 }):Play()
		end),
		-- every blow is felt in the card as well
		player:GetAttributeChangedSignal("Strike"):Connect(function()
			if holding then
				scale.Scale = 1.07
				TweenService:Create(scale, PUNCH, { Scale = 1 }):Play()
			end
		end),
		prompt.Triggered:Connect(function()
			card.BackgroundColor3 = Paper.DONE
			TweenService:Create(card, TweenInfo.new(0.4), { BackgroundColor3 = Paper.PAPER }):Play()
		end),
	}
	prompt.PromptHidden:Once(function()
		for _, connection in connections do
			connection:Disconnect()
		end
		card.Active = false
		TweenService:Create(scale, QUICK, { Scale = 0 }):Play()
		task.delay(0.17, card.Destroy, card)
	end)
end

ProximityPromptService.PromptShown:Connect(function(prompt, input)
	if prompt.Style == Enum.ProximityPromptStyle.Custom then
		draw(prompt, input)
	end
end)

---------------------------------------------------------------- putting down

local button = Instance.new("TextButton")
button.Name = "PutDown"
button.AnchorPoint = Vector2.new(0.5, 1)
button.Position = UDim2.new(0.5, 0, 1, -14)
button.Size = UDim2.fromOffset(0, 34)
button.AutomaticSize = Enum.AutomaticSize.X
button.BackgroundColor3 = Paper.PAPER
button.BackgroundTransparency = 0.2
button.BorderSizePixel = 0
button.FontFace = Font.new("rbxasset://fonts/families/Merriweather.json")
button.TextSize = 14
button.TextColor3 = Paper.INK
button.Visible = false
Paper.pad(button, 14, 0)
button.Parent = gui

local context = Instance.new("InputContext")
context.Name = "CarryContext"
context.Enabled = false
local action = Instance.new("InputAction")
action.Name = "PutDown"
action.Parent = context
for _, key in { Enum.KeyCode.G, Enum.KeyCode.ButtonB } do
	local binding = Instance.new("InputBinding")
	binding.KeyCode = key
	binding.Parent = action
end
local tap = Instance.new("InputBinding")
tap.UIButton = button
tap.Parent = action
context.Parent = gui
action.Pressed:Connect(function()
	putDown:FireServer()
end)

local function carry()
	local carrying = player:GetAttribute("Carrying") :: string?
	context.Enabled = carrying ~= nil
	button.Visible = carrying ~= nil
	if carrying then
		local input = UserInputService.PreferredInput
		local key = if input == Enum.PreferredInput.Touch then "" elseif input == Enum.PreferredInput.Gamepad then "B  " else "G  "
		button.Text = `{key}Put down: {carrying:lower()}`
	end
end

---------------------------------------------------------------- keeping up

local waiting = false
local function update()
	if waiting then
		return
	end
	waiting = true
	task.defer(function()
		waiting = false
		for _, prompt in CollectionService:GetTagged(TAG) do
			show(prompt :: ProximityPrompt)
		end
		carry()
	end)
end

CollectionService:GetInstanceAddedSignal(TAG):Connect(onPrompt)
for _, prompt in CollectionService:GetTagged(TAG) do
	onPrompt(prompt)
end
for _, attribute in { "Carrying", "Profession", "Sketches", "Clues", "Hunger", "Served", "Ate", "Ration", "Duty_Runner", "Duty_Medic", "Duty_Builder", "Duty_Farmer", "Duty_Cook", "Duty_Maintainer" } do
	player:GetAttributeChangedSignal(attribute):Connect(update)
end
player.CharacterAdded:Connect(update)
ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt, who)
	if who == player then
		busy = prompt
		update()
	end
end)
ProximityPromptService.PromptButtonHoldEnded:Connect(function(_, who)
	if who == player then
		busy = nil
		update()
	end
end)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(carry)
update()
gui.Parent = player:WaitForChild("PlayerGui")

-- on long things (a row, a rail, a trunk) the prompt stays beside the player
while true do
	task.wait(0.15)
	local character = player.Character
	if character then
		local position = character:GetPivot().Position
		for _, spot in CollectionService:GetTagged(ALONG) do
			local part = spot.Parent
			if part and part:IsA("BasePart") and spot:IsA("Attachment") then
				local size = part.Size
				local axis = if size.X > size.Z then Vector3.xAxis else Vector3.zAxis
				local half = math.max(size.X, size.Z) / 2 - 1
				local own = spot.Position
				local where = math.clamp(part.CFrame:PointToObjectSpace(position):Dot(axis), -half, half)
				spot.Position = own - axis * own:Dot(axis) + axis * where
			end
		end
	end
end
