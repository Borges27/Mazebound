--!strict
-- What the community has is there to be seen: logs in the Storage, bowls on the tables, a fire that burns while there is wood.
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Daylight = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Daylight"))
local Props = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Props"))

local work = ReplicatedStorage:WaitForChild("Work")
local glade = workspace:WaitForChild("Map"):WaitForChild("Glade")
local folder = Instance.new("Folder")
folder.Name = "Stores"
folder.Parent = workspace

type Store = { prop: string, spots: { CFrame }, sound: number, part: NumberRange, volume: number }

-- Everything is placed from a part of its building, so a building can be moved and turned without coming back here.
-- This one goes down onto whatever is below.
local function settle(from: CFrame, offset: CFrame): CFrame
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = { folder }
	local place = from * offset
	local hit = workspace:Raycast(place.Position, Vector3.new(0, -8, 0), params)
	return if hit then place.Rotation + hit.Position else place
end

local function part(building: string, name: string): BasePart
	return glade:WaitForChild(building):WaitForChild(name) :: BasePart
end

-- where the pot hangs, facing the cook; Server/GladeWork sets it
local function hearth(): Attachment
	local found = CollectionService:GetTagged("Hearth")[1] or CollectionService:GetInstanceAddedSignal("Hearth"):Wait()
	return found :: Attachment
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
	local base = settle(part("Storage", "Floor").CFrame, CFrame.new(0.5, 4.9, 3))
	return { prop = "Trunk", spots = pile(base, 0.95, { 4, 3, 2 }), sound = WOODEN, part = WOODEN_HIT, volume = 0.6 }
end)
store("Stock_Firewood", function()
	local base = settle(hearth().WorldCFrame, CFrame.new(-2.6, 0, -3.2) * CFrame.Angles(0, math.pi / 2, 0))
	return { prop = "Stick", spots = pile(base, 0.48, { 5, 4, 3 }), sound = WOODEN, part = WOODEN_HIT, volume = 0.4 }
end)
-- two and two, crossed, in the ring of stones
store("Stock_Fuel", function()
	local pit = part("Council", "FirePit")
	local spots = {}
	for i = 0, 9 do
		local row = i // 2
		table.insert(spots, CFrame.new(pit.Position)
			* CFrame.Angles(0, row * math.pi / 2 + math.sin(i * 7) * 0.16, 0)
			* CFrame.new(0, 0.45 + row * 0.44, (i % 2 - 0.5) * 1.5)
			* CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(i * 2.1, 0, 0))
	end
	return { prop = "Stick", spots = spots, sound = WOODEN, part = WOODEN_HIT, volume = 0.5 }
end)
store("Stock_Ingredients", function()
	local sacks = part("Kitchen", "Sacks")
	local spots = {}
	for i = 0, 5 do
		table.insert(spots, sacks.CFrame * CFrame.new((i % 2 - 0.5) * 2, sacks.Size.Y / 2 + 0.45, (i // 2 - 1) * 1.7) * CFrame.Angles(0, i, 0))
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
				table.insert(spots, table_.CFrame * CFrame.new(x, table_.Size.Y / 2 + 0.2, z))
			end
		end
	end
	return { prop = "Bowl", spots = spots, sound = LIGHT, part = LIGHT_HIT, volume = 0.25 }
end)

local function onBench(prop: string, from: number, count: number, gap: number): Store
	local bench = part("Infirmary", "Bench")
	local spots = {}
	for i = 0, count - 1 do
		table.insert(spots, bench.CFrame * CFrame.new(from + i * gap, bench.Size.Y / 2 - 0.05, 0.75) * CFrame.Angles(0, i * 0.7, 0)) -- in front of the jars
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
	mortar:PivotTo(bench.CFrame * CFrame.new(0, bench.Size.Y / 2 - 0.05, 0.75))
	mortar.Parent = folder
end)

task.spawn(function()
	local place = hearth().WorldCFrame
	local pot = Props.build("Pot")
	local core = pot.PrimaryPart :: BasePart
	core.Anchored = true
	pot:PivotTo(place * CFrame.new(0, -0.05, 0))
	pot.Parent = folder

	local embers = Instance.new("Attachment")
	embers.WorldPosition = place * Vector3.new(0, -1.7, 0.2)
	embers.Parent = workspace.Terrain
	local fire = Instance.new("Fire") -- its flame is small enough to stay under the pot
	fire.Size = 3
	fire.Heat = 4
	fire.Color = Color3.fromRGB(226, 128, 52)
	fire.SecondaryColor = Color3.fromRGB(120, 50, 24)
	fire.Parent = embers
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 160, 84)
	light.Range = 16
	light.Shadows = true
	light.Parent = embers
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
		fire.Enabled = lit and not Daylight.isDark(Daylight.hour()) -- banked for the night: embers under the ash, and no warmth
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
	local wasDark = false
	while true do
		local dark = Daylight.isDark(Daylight.hour())
		if dark ~= wasDark then
			wasDark = dark
			update()
		end
		light.Brightness = (0.8 + 0.3 * math.noise(os.clock() * 5)) * (if dark then 0.4 else 1)
		task.wait(0.05)
	end
end)

---------------------------------------------------------------- the night fire

task.spawn(function()
	local pit = part("Council", "FirePit")
	local heart = Instance.new("Attachment")
	heart.WorldPosition = pit.Position + Vector3.new(0, 0.9, 0)
	heart.Parent = workspace.Terrain
	local fire = Instance.new("Fire")
	fire.Size = 8
	fire.Heat = 10
	fire.Color = Color3.fromRGB(240, 138, 56)
	fire.SecondaryColor = Color3.fromRGB(150, 62, 26)
	fire.Enabled = false
	fire.Parent = heart
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 150, 74)
	light.Range = 46
	light.Shadows = true
	light.Brightness = 0
	light.Parent = heart
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Color = ColorSequence.new(Color3.fromRGB(255, 190, 110), Color3.fromRGB(255, 96, 30))
	sparks.LightEmission = 1
	sparks.Size = NumberSequence.new(0.14, 0.03)
	sparks.Lifetime = NumberRange.new(1, 2.4)
	sparks.Rate = 5
	sparks.Speed = NumberRange.new(4, 8)
	sparks.SpreadAngle = Vector2.new(22, 22)
	sparks.Acceleration = Vector3.new(0.8, 1, 0)
	sparks.Drag = 0.6
	sparks.Enabled = false
	sparks.Parent = heart
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new(Color3.fromRGB(110, 104, 98))
	smoke.LightInfluence = 1
	smoke.Size = NumberSequence.new(1.5, 7)
	smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.86), NumberSequenceKeypoint.new(1, 1) })
	smoke.Lifetime = NumberRange.new(4, 7)
	smoke.Rate = 4
	smoke.Speed = NumberRange.new(4, 6)
	smoke.SpreadAngle = Vector2.new(6, 6)
	smoke.Acceleration = Vector3.new(0.5, 0.2, 0)
	smoke.RotSpeed = NumberRange.new(-20, 20)
	smoke.Enabled = false
	smoke.Parent = heart
	local crackle = Instance.new("Sound")
	crackle.SoundId = "rbxassetid://121442216641422"
	crackle.Looped = true
	crackle.Volume = 0.7
	crackle.RollOffMinDistance = 8
	crackle.RollOffMaxDistance = 90
	crackle.Parent = heart
	local glow = 0 -- it catches slowly, and the embers die slowly
	while true do
		local lit = work:GetAttribute("FireLit") == true
		if lit ~= fire.Enabled then
			fire.Enabled, sparks.Enabled = lit, lit
			smoke.Enabled = true
			if lit then
				crackle:Play()
			else
				crackle:Stop()
				task.delay(8, function() -- a dead fire smokes for a while
					smoke.Enabled = fire.Enabled
				end)
			end
		end
		glow += ((if lit then 1 else 0) - glow) * (if lit then 0.03 else 0.012)
		light.Brightness = glow * (2 + 0.7 * math.noise(os.clock() * 4))
		task.wait(0.05)
	end
end)
