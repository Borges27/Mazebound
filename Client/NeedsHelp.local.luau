--!strict
-- A thin outline on the injured and the infected, only from close by and never through walls:
-- it says who needs help, it does not say where people are in the maze.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local SHOW = 25 -- studs
local HIDE = 30 -- farther than SHOW, so it does not flicker at the edge
local CHECK_EVERY = 0.2
local FADE = TweenInfo.new(0.5)
local VISIBLE = 0.25
local COLORS = {
	Injured = Color3.fromRGB(196, 142, 84), -- old bandage
	Infected = Color3.fromRGB(128, 150, 92), -- sick skin
}

local player = Players.LocalPlayer
local outlines: { [Model]: Highlight } = {}

local function outline(character: Model): Highlight
	local highlight = Instance.new("Highlight")
	highlight.Name = "NeedsHelp"
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.FillTransparency = 1
	highlight.OutlineTransparency = 1
	highlight.Parent = character
	return highlight
end

local function fade(highlight: Highlight, transparency: number): Tween
	local tween = TweenService:Create(highlight, FADE, { OutlineTransparency = transparency })
	tween:Play()
	return tween
end

local function hide(character: Model, highlight: Highlight)
	outlines[character] = nil
	fade(highlight, 1).Completed:Once(function()
		highlight:Destroy()
	end)
end

local function update()
	local own = player.Character
	local wanted: { [Model]: boolean } = {}
	for _, other in Players:GetPlayers() do
		local character = other.Character
		local color = COLORS[other:GetAttribute("Condition")]
		if other == player or not own or not character or not color then
			continue
		end
		local shown = outlines[character]
		if (character:GetPivot().Position - own:GetPivot().Position).Magnitude > (if shown then HIDE else SHOW) then
			continue
		end
		wanted[character] = true
		if not shown then
			shown = outline(character)
			outlines[character] = shown
			fade(shown, VISIBLE)
		end
		shown.OutlineColor = color
	end
	for character, highlight in outlines do
		if not wanted[character] then
			hide(character, highlight)
		end
	end
end

while true do
	update()
	task.wait(CHECK_EVERY)
end
