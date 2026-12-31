--!strict
-- What the community has is there to be seen: logs in the Storage, bowls on the tables, a fire that burns while there is wood.
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Props = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Props"))

local work = ReplicatedStorage:WaitForChild("Work")
local glade = workspace:WaitForChild("Map"):WaitForChild("Glade")
local folder = Instance.new("Folder")
folder.Name = "Stores"
folder.Parent = workspace

type Store = { prop: string, spots: { CFrame }, sound: number, part: NumberRange, volume: number }

-- down onto whatever is there: the buildings can be moved without coming back here
local function settle(x: number, y: number, z: number, turn: number): CFrame
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { folder }
	local hit = workspace:Raycast(Vector3.new(x, y, z), Vector3.new(0, -8, 0), params)
	return CFrame.new(x, if hit then hit.Position.Y else y, z) * CFrame.Angles(0, turn, 0)
end

local function part(building: string, name: string): BasePart
	return glade:WaitForChild(building):WaitForChild(name) :: BasePart
end

local function pile(base: CFrame, size: number, rows: { number }): { CFrame }
	local spots = {}
	for row, count in rows do
		for i = 1, count do
			table.insert(spots, base * CFrame.new((i % 2 - 0.5) * 0.16, size * (0.48 + (row - 1) * 0.86), (i - (count + 1) / 2) * size) * CFrame.Angles(i * 2.1, 0, 0))
		end
	end
	return spots
end

-- parts stream in late on a phone: each store is set up when its building is there
local function store(attribute: string, setUp: () -> Store)
	task.spawn(function()
		local place = setUp()
		local shown: { Model } = {}
		local first = true
		local function update()
			local have = math.min((work:GetAttribute(attribute) or 0) :: number, #place.spots)
			while #shown > have do
				(table.remove(shown) :: Model):Destroy()
			end
			while #shown < have do
				local model = Props.build(place.prop)
				local core = model.PrimaryPart :: BasePart
				local spot = place.spots[#shown + 1]
				core.Anchored = true
				table.insert(shown, model)
				if first then
					model:PivotTo(spot)
					model.Parent = folder
					continue
				end
				-- set down from just above, and it settles
				model:PivotTo(spot + Vector3.new(0, 1.2, 0))
				model.Parent = folder
				TweenService:Create(core, TweenInfo.new(0.45, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), { CFrame = spot }):Play()
				local sound = Instance.new("Sound")
				sound.SoundId = "rbxassetid://" .. place.sound
				sound.PlaybackRegionsEnabled = true
				sound.PlaybackRegion = place.part
				sound.Volume = place.volume
				sound.PlaybackSpeed = 0.95 + math.random() * 0.15
				sound.RollOffMaxDistance = 60
				sound.Parent = core
				task.delay(0.15, sound.Play, sound)
				Debris:AddItem(sound, 3)
			end
			first = false
		end
		work:GetAttributeChangedSignal(attribute):Connect(update)
		update()
	end)
end

local WOODEN, WOODEN_HIT = 9120871244, NumberRange.new(0.15, 0.65)
local LIGHT, LIGHT_HIT = 9113769181, NumberRange.new(0, 0.3)

store("Stock_Wood", function()
	local shelf = part("Storage", "Shelf")
	return { prop = "Trunk", spots = pile(settle(128.5, 5, 45, 0), 0.95, { 4, 3, 2 }), sound = WOODEN, part = WOODEN_HIT, volume = if shelf then 0.6 else 0 }
end)
store("Stock_Firewood", function()
	local pillar = part("Kitchen", "Chimney")
	return { prop = "Stick", spots = pile(settle(pillar.Position.X + 2.6, 3, pillar.Position.Z + 4.2, math.pi / 2), 0.48, { 5, 4, 3 }), sound = WOODEN, part = WOODEN_HIT, volume = 0.4 }
end)
store("Stock_Ingredients", function()
	local sacks = part("Kitchen", "Sacks")
	local spots = {}
	for i = 0, 5 do
		local x, z = sacks.Position.X + (i % 2 - 0.5) * 2, sacks.Position.Z + (i // 2 - 1) * 1.7
		table.insert(spots, CFrame.new(x, sacks.Position.Y + sacks.Size.Y / 2 + 0.45, z) * CFrame.Angles(0, i, 0))
	end
	return { prop = "Vegetables", spots = spots, sound = LIGHT, part = LIGHT_HIT, volume = 0.35 }
end)
store("Stock_Meals", function()
	part("Kitchen", "Table")
	local spots = {}
	for _, table_ in glade.Kitchen:GetChildren() do
		if table_.Name == "Table" and table_:IsA("BasePart") then
			for i = 0, 3 do
				local x, z = (i - 1.5) * 2.7, if i % 2 == 0 then 1.4 else -1.4
				table.insert(spots, CFrame.new(table_.Position + Vector3.new(x, table_.Size.Y / 2 + 0.2, z)))
			end
		end
	end
	return { prop = "Bowl", spots = spots, sound = LIGHT, part = LIGHT_HIT, volume = 0.25 }
end)

local function onBench(prop: string, from: number, count: number, gap: number): Store
	local bench = part("Infirmary", "Bench")
	local spots = {}
	for i = 0, count - 1 do
		local x = bench.Position.X + from + i * gap
		table.insert(spots, CFrame.new(x, bench.Position.Y + bench.Size.Y / 2 - 0.05, bench.Position.Z - 0.9) * CFrame.Angles(0, i * 0.7, 0))
	end
	return { prop = prop, spots = spots, sound = LIGHT, part = LIGHT_HIT, volume = 0.2 }
end
store("Stock_Herbs", function()
	return onBench("Bunch", -4, 5, 0.75)
end)
store("Stock_Medicine", function()
	return onBench("Bottle", 1.4, 6, 0.5)
end)

---------------------------------------------------------------- always there: the mortar, and the pot over the fire

task.spawn(function()
	local bench = part("Infirmary", "Bench")
	local mortar = Props.build("Mortar");
	(mortar.PrimaryPart :: BasePart).Anchored = true
	mortar:PivotTo(CFrame.new(bench.Position + Vector3.new(0, bench.Size.Y / 2 - 0.05, 0)))
	mortar.Parent = folder
end)

task.spawn(function()
	local wood = part("Kitchen", "Firewood")
	local pot = Props.build("Pot")
	local core = pot.PrimaryPart :: BasePart
	core.Anchored = true
	pot:PivotTo(CFrame.new(wood.Position.X, 3.05, wood.Position.Z + 0.2))
	pot.Parent = folder

	local hearth = Instance.new("Attachment")
	hearth.WorldPosition = wood.Position + Vector3.new(0, 0.2, 0)
	hearth.Parent = workspace.Terrain
	local fire = Instance.new("Fire") -- its flame is small enough to stay under the pot
	fire.Size = 3
	fire.Heat = 4
	fire.Color = Color3.fromRGB(226, 128, 52)
	fire.SecondaryColor = Color3.fromRGB(120, 50, 24)
	fire.Parent = hearth
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 160, 84)
	light.Range = 16
	light.Shadows = true
	light.Parent = hearth
	local steam = Instance.new("ParticleEmitter")
	steam.Texture = "rbxasset://textures/particles/smoke_main.dds"
	steam.Color = ColorSequence.new(Color3.fromRGB(190, 186, 178))
	steam.LightInfluence = 1
	steam.Size = NumberSequence.new(0.7, 1.8)
	steam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.8), NumberSequenceKeypoint.new(1, 1) })
	steam.Lifetime = NumberRange.new(1.4, 2.2)
	steam.Rate = 6
	steam.Speed = NumberRange.new(0.8, 1.4)
	steam.RotSpeed = NumberRange.new(-20, 20)
	steam.Parent = core
	local boil = Instance.new("Sound")
	boil.SoundId = "rbxassetid://1075001850"
	boil.Looped = true
	boil.Volume = 0.5
	boil.RollOffMaxDistance = 40
	boil.Parent = core

	local function update()
		local lit = ((work:GetAttribute("Stock_Firewood") or 0) :: number) > 0
		fire.Enabled = lit
		steam.Enabled = lit
		light.Enabled = lit
		if lit and not boil.IsPlaying then
			boil:Play()
		elseif not lit then
			boil:Stop()
		end
	end
	work:GetAttributeChangedSignal("Stock_Firewood"):Connect(update)
	update()
	while true do
		light.Brightness = 0.8 + 0.3 * math.noise(os.clock() * 5)
		task.wait(0.05)
	end
end)
