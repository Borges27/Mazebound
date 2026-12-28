--!strict
-- What the player sees and reads when hurt or infected. The state itself lives on the server (PlayerCondition).
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

type Look = { message: string, saturation: number, tint: Color3, blur: number, pulse: number }

local LOOKS: { [string]: Look } = {
	Injured = { message = "You're hurt.", saturation = -0.15, tint = Color3.fromRGB(255, 238, 232), blur = 0, pulse = 0 },
	Infection = { message = "You've been stung.", saturation = -0.2, tint = Color3.fromRGB(242, 244, 226), blur = 0, pulse = 0 },
	Symptoms = { message = "The venom is spreading.", saturation = -0.45, tint = Color3.fromRGB(226, 232, 200), blur = 5, pulse = 0.9 },
	Critical = { message = "You can barely stand.", saturation = -0.75, tint = Color3.fromRGB(206, 206, 178), blur = 12, pulse = 1.5 },
}
local NORMAL: Look = { message = "", saturation = 0, tint = Color3.new(1, 1, 1), blur = 0, pulse = 0 }
local MESSAGE_TIME = 4

local player = Players.LocalPlayer

local color = Instance.new("ColorCorrectionEffect")
color.Name = "ConditionColor"
color.Parent = Lighting
local blur = Instance.new("BlurEffect")
blur.Name = "ConditionBlur"
blur.Size = 0
blur.Parent = Lighting

local gui = Instance.new("ScreenGui")
gui.Name = "Condition"
gui.ResetOnSpawn = false
local label = Instance.new("TextLabel")
label.AnchorPoint = Vector2.new(0.5, 1)
label.Position = UDim2.fromScale(0.5, 0.82)
label.Size = UDim2.fromScale(0.8, 0.05)
label.BackgroundTransparency = 1
label.FontFace = Font.fromEnum(Enum.Font.SourceSansSemibold)
label.TextScaled = true
label.TextColor3 = Color3.fromRGB(232, 226, 210)
label.TextStrokeColor3 = Color3.fromRGB(20, 18, 14)
label.TextTransparency = 1
label.Parent = gui
local limit = Instance.new("UITextSizeConstraint")
limit.MaxTextSize = 28
limit.Parent = label
gui.Parent = player:WaitForChild("PlayerGui")

local look = NORMAL
local shown = 0

local function showMessage(text: string)
	shown += 1
	local mine = shown
	label.Text = text
	TweenService:Create(label, TweenInfo.new(0.4), { TextTransparency = 0, TextStrokeTransparency = 0.5 }):Play()
	task.delay(MESSAGE_TIME, function()
		if mine == shown then
			TweenService:Create(label, TweenInfo.new(1.2), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
end

local function refresh()
	local key = player:GetAttribute("InfectionStage") or player:GetAttribute("Condition")
	local nextLook = LOOKS[key :: string] or NORMAL
	if nextLook == look then
		return
	end
	look = nextLook
	TweenService:Create(color, TweenInfo.new(2), { Saturation = look.saturation, TintColor = look.tint }):Play()
	if look.message ~= "" then
		showMessage(look.message)
	end
end
player:GetAttributeChangedSignal("Condition"):Connect(refresh)
player:GetAttributeChangedSignal("InfectionStage"):Connect(refresh)
refresh()

-- vision swims in waves: mostly clear, so the player can still find the way back
RunService.PreRender:Connect(function(dt)
	local wave = if look.pulse > 0 then math.max(0, math.sin(os.clock() * look.pulse)) ^ 3 else 0
	blur.Size += (look.blur * wave - blur.Size) * math.min(1, dt * 6)
end)
