--!strict
-- While this player has no living character: follows whoever the server says (Server/Spectators) and tells them what to expect.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Paper = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Paper"))

local LAST_PARTS = { Nightfall = true, Invasion = true, Escape = true }

local player = Players.LocalPlayer
local nextOne = ReplicatedStorage:WaitForChild("WatchNext") :: RemoteEvent

local gui = Instance.new("ScreenGui")
gui.Name = "Spectating"
gui.ResetOnSpawn = false
gui.Enabled = false
local note = Paper.sheet(gui, 0.22)
note.AnchorPoint = Vector2.new(0.5, 1)
note.Position = UDim2.new(0.5, 0, 1, -24)
note.Size = UDim2.fromOffset(300, 0)
note.AutomaticSize = Enum.AutomaticSize.Y
Paper.pad(note, 14, 10)
Paper.list(note, 4)
local who = Paper.text(note, 18, Paper.INK, Enum.FontWeight.Bold)
who.LayoutOrder = 1
local hope = Paper.text(note, 14, Paper.FADED)
hope.LayoutOrder = 2
local button = Instance.new("TextButton")
button.BackgroundTransparency = 1
button.FontFace = who.FontFace
button.Text = "Watch someone else"
button.TextColor3 = Paper.MARK
button.TextSize = 15
button.TextXAlignment = Enum.TextXAlignment.Left
button.Size = UDim2.new(1, 0, 0, 34)
button.LayoutOrder = 3
button.Parent = note
button.Activated:Connect(function()
	nextOne:FireServer()
end)

local function fate(): string
	if player:GetAttribute("Escaped") then
		return "You are out of the maze."
	elseif player:GetAttribute("Lost") then
		return "The infection took you. You will not come back."
	elseif workspace:GetAttribute("BoxStopped") or LAST_PARTS[workspace:GetAttribute("MazePhase") :: string] then
		return "The Box no longer comes. Nobody else will arrive."
	end
	return "The Box may bring you up in the morning."
end

local function humanoidOf(target: Player?): Humanoid?
	local character = target and target.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

local function update()
	local watched = player:GetAttribute("Watching") :: number?
	local target = if watched then Players:GetPlayerByUserId(watched) else nil
	gui.Enabled = target ~= nil
	local subject = humanoidOf(target or player)
	local camera = workspace.CurrentCamera
	if subject and camera and camera.CameraSubject ~= subject then
		camera.CameraSubject = subject
	end
	if target then
		who.Text = `Watching {target.DisplayName}`
		hope.Text = fate()
		local others = 0
		for _, other in Players:GetPlayers() do
			local condition = other:GetAttribute("Condition")
			if condition and condition ~= "Dead" and not other:GetAttribute("Escaped") then
				others += 1
			end
		end
		button.Visible = others > 1
	end
end

gui.Parent = player:WaitForChild("PlayerGui")
while true do
	update() -- the watched one's body may stream in late, or change
	task.wait(0.25)
end
