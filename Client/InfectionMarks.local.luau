--!strict
-- What the infection does to the body, on every player that this client sees: a torn shirt over the stinger wound, and
-- veins that reach further with each stage. The state lives on the server (PlayerCondition); a dead body keeps its marks.
-- The marks are ready-made decals in ReplicatedStorage.InfectionMarks, by body part and stage. They fit any head.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local SPREAD_TIME: { [string]: number } = { Infection = 0.3, Symptoms = 10, Critical = 10 } -- the wound is there at once, the veins creep
local HEAL_TIME = 4
local PREFIX = "Infection_"
local SKIN = PREFIX .. "Skin"

local library = ReplicatedStorage:WaitForChild("InfectionMarks")

local function marksOn(part: Instance): { Decal }
	local marks = {}
	for _, child in part:GetChildren() do
		if child:IsA("Decal") and child.Name:sub(1, #PREFIX) == PREFIX then
			table.insert(marks, child)
		end
	end
	return marks
end

local function fade(mark: Decal, transparency: number, duration: number): Tween
	local tween = TweenService:Create(mark, TweenInfo.new(duration, Enum.EasingStyle.Sine), { Transparency = transparency })
	tween:Play()
	return tween
end

local function addMark(part: BasePart, source: Instance, layer: number): Decal
	local mark = source:Clone() :: Decal
	mark.Name = PREFIX .. source.Name
	mark.ZIndex = layer
	mark.Parent = part
	return mark
end

local function heal(part: Instance)
	for _, mark in marksOn(part) do
		mark.Name = "Healing"
		fade(mark, 1, HEAL_TIME).Completed:Once(function()
			mark:Destroy()
		end)
	end
end

local function infect(part: BasePart, marks: Instance, stage: string)
	local source = marks:FindFirstChild(stage)
	if not source or part:FindFirstChild(PREFIX .. stage) or not part:FindFirstChildWhichIsA("WrapTarget") then
		return
	end
	local before = {}
	local layer = 1
	for _, mark in marksOn(part) do
		if mark.Name ~= SKIN then
			table.insert(before, mark)
			layer = math.max(layer, mark.ZIndex)
		end
	end
	local skin = marks:FindFirstChild("Skin")
	local character = part.Parent :: Instance
	if skin and not part:FindFirstChild(SKIN) and character:FindFirstChildWhichIsA("Shirt") then
		addMark(part, skin, 1).Color3 = part.Color
	end
	local mark = addMark(part, source, layer + 1)
	mark.Transparency = 1
	-- the new stage shows over the old one, which can then go
	fade(mark, 0, SPREAD_TIME[stage]).Completed:Once(function()
		for _, old in before do
			old:Destroy()
		end
	end)
end

local function refresh(player: Player, part: Instance)
	local marks = library:FindFirstChild(part.Name)
	if not marks or not part:IsA("BasePart") then
		return
	end
	local stage = player:GetAttribute("InfectionStage")
	if type(stage) == "string" then
		infect(part, marks, stage)
	elseif player:GetAttribute("Condition") ~= "Dead" then
		heal(part)
	end
end

local function onPlayer(player: Player)
	local function refreshAll()
		local character = player.Character
		if character then
			for _, child in character:GetChildren() do
				refresh(player, child)
			end
		end
	end
	local function onCharacter(character: Model)
		character.ChildAdded:Connect(function(child)
			refresh(player, child)
		end)
		refreshAll()
	end
	player:GetAttributeChangedSignal("InfectionStage"):Connect(refreshAll)
	player:GetAttributeChangedSignal("Condition"):Connect(refreshAll)
	player.CharacterAdded:Connect(onCharacter)
	if player.Character then
		onCharacter(player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	onPlayer(player)
end
