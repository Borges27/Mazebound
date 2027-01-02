--!strict
-- What a Runner makes of a clue: a note, for as long as it takes to read.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Paper = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Paper"))

local READING = 9 -- seconds
local PAGE = 9118835414 -- Scrapbook Open And Turn Pages 2
local DRAWING = "rbxassetid://99382629503126"

local NOTES = {
	Prints = { "Tracks", "Too deep and too far apart for any Griever we know. They go %s." },
	Claws = { "Claw marks", "Higher than the others reach. It is larger, and it climbs. It went %s." },
	Body = { "A drawing", "Somebody was here before us, and drew this. Two walls that close, and two cranks, far apart. The arm points %s." },
	Metal = { "Torn metal", "It broke off something. So it carries a machine on its body. The oil leads %s." },
} :: { [string]: { string } }
local LINES = {
	"One line. It is somewhere along it.",
	"Two lines. One more, and there is no doubt where they meet.",
	"Look at where the lines meet.",
}

local gui = Instance.new("ScreenGui")
gui.Name = "ClueNote"
gui.ResetOnSpawn = false
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local sheet = Instance.new("CanvasGroup")
sheet.AnchorPoint = Vector2.new(1, 0.5)
sheet.Position = UDim2.new(1, -16, 0.42, 0)
sheet.Size = UDim2.fromOffset(250, 0)
sheet.AutomaticSize = Enum.AutomaticSize.Y
sheet.BackgroundColor3 = Paper.PAPER
sheet.BackgroundTransparency = 0.12
sheet.BorderSizePixel = 0
sheet.GroupTransparency = 1
sheet.Visible = false
sheet.Parent = gui
Paper.pad(sheet, 14, 12)
Paper.list(sheet, 6)
local picture = Instance.new("ImageLabel")
picture.BackgroundTransparency = 1
picture.Image = DRAWING
picture.Size = UDim2.new(1, 0, 0, 222)
picture.LayoutOrder = 0
picture.Parent = sheet
local title = Paper.text(sheet, 18, Paper.INK, Enum.FontWeight.Bold)
title.LayoutOrder = 1
local text = Paper.text(sheet, 15, Paper.INK)
text.LayoutOrder = 2
local advice = Paper.text(sheet, 13, Paper.MARK)
advice.LayoutOrder = 3

local rustle = Instance.new("Sound")
rustle.SoundId = `rbxassetid://{PAGE}`
rustle.Volume = 0.35
rustle.Parent = SoundService

local reading = 0
local function note(heading: string, words: string, more: string?, drawn: boolean)
	reading += 1
	local this = reading
	title.Text, text.Text, advice.Text = heading, words, more or ""
	advice.Visible = more ~= nil
	picture.Visible = drawn
	sheet.Visible = true
	rustle:Play()
	TweenService:Create(sheet, TweenInfo.new(0.35), { GroupTransparency = 0 }):Play()
	task.wait(READING + if drawn then 4 else 0)
	if reading == this then
		TweenService:Create(sheet, TweenInfo.new(0.8), { GroupTransparency = 1 }):Play()
		task.wait(0.8)
		if reading == this then
			sheet.Visible = false
		end
	end
end

local told = ReplicatedStorage:WaitForChild("ClueFound") :: RemoteEvent
told.OnClientEvent:Connect(function(kind: string, detail: any)
	if kind == "Line" then
		note("On the map", LINES[math.clamp(detail, 1, #LINES)], nil, false)
	else
		local words = NOTES[kind]
		note(words[1], words[2]:format(detail), "Put it on the map, in the Map Room.", kind == "Body")
	end
end)
ContentProvider:PreloadAsync({ picture, rustle })
