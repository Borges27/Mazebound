--!strict
-- The hour of the day during a session, and how the world is lit at each hour.
-- The server starts the clock (Server/DayCycle); server and clients work out the same hour from it, so nothing is sent while it runs.
local Lighting = game:GetService("Lighting")

local Daylight = {}

-- a session is two days and the morning after. Minute of the session, and hours since the midnight before it began.
-- The chapters are in CLAUDE.md; here they always take their full time, because there is no chapter system yet
local SCHEDULE = {
	{ 0, 8 }, -- The Arrival
	{ 2, 9 }, -- The Exploration
	{ 9, 19.5 }, -- a short night, while the maze changes
	{ 11, 24 + 7 }, -- The Key
	{ 18, 24 + 17.5 }, -- The Nightfall
	{ 20, 24 + 20 }, -- The Invasion, in the dark
	{ 25, 48 + 5 }, -- The Escape, from first light
	{ 30, 48 + 8 },
}
local STARTED = "DayStarted" -- attribute of workspace: server time at which the session began

export type Look = {
	brightness: number, -- of the sun, or of the moon at night
	sun: Color3,
	shade: Color3, -- light in open shade
	indoors: Color3, -- light where no sky is seen
	sky: number, -- how much the colour of the sky tints the shade
	exposure: number,
	haze: number,
	density: number,
	air: Color3,
	far: Color3, -- the air away from the sun
	glare: number,
	saturation: number,
	contrast: number,
	tint: Color3,
	cover: number, -- clouds
	cloud: Color3,
}

local rgb = Color3.fromRGB
local LOOKS: { { hour: number, look: Look } } = {
	{ hour = 0, look = {
		brightness = 2.2, sun = rgb(120, 150, 205), shade = rgb(104, 122, 156), indoors = rgb(72, 78, 96), sky = 0.3, exposure = 0.7,
		haze = 1.2, density = 0.36, air = rgb(92, 110, 142), far = rgb(44, 54, 76), glare = 0,
		saturation = -0.18, contrast = 0.04, tint = rgb(222, 232, 255), cover = 0.45, cloud = rgb(70, 80, 100),
	} },
	{ hour = 5, look = {
		brightness = 1.6, sun = rgb(140, 160, 200), shade = rgb(116, 128, 154), indoors = rgb(80, 84, 98), sky = 0.3, exposure = 0.55,
		haze = 2, density = 0.42, air = rgb(120, 130, 150), far = rgb(50, 58, 76), glare = 0,
		saturation = -0.15, contrast = 0.04, tint = rgb(230, 236, 252), cover = 0.5, cloud = rgb(130, 136, 152),
	} },
	{ hour = 6.6, look = { -- mist over the Glade, sun on the tops of the walls
		brightness = 2, sun = rgb(255, 196, 140), shade = rgb(144, 140, 142), indoors = rgb(122, 116, 110), sky = 0.35, exposure = 0.35,
		haze = 2.4, density = 0.4, air = rgb(222, 196, 172), far = rgb(118, 116, 128), glare = 0.4,
		saturation = 0, contrast = 0.05, tint = rgb(255, 246, 236), cover = 0.5, cloud = rgb(255, 224, 200),
	} },
	{ hour = 9, look = {
		brightness = 2.7, sun = rgb(255, 232, 200), shade = rgb(148, 146, 140), indoors = rgb(184, 176, 164), sky = 0.35, exposure = 0,
		haze = 2, density = 0.32, air = rgb(206, 208, 204), far = rgb(122, 134, 150), glare = 0.2,
		saturation = -0.03, contrast = 0.05, tint = rgb(255, 251, 244), cover = 0.6, cloud = rgb(255, 250, 244),
	} },
	{ hour = 13, look = {
		brightness = 2.9, sun = rgb(255, 244, 226), shade = rgb(152, 151, 147), indoors = rgb(190, 183, 172), sky = 0.35, exposure = -0.05,
		haze = 1.8, density = 0.3, air = rgb(204, 210, 212), far = rgb(120, 136, 156), glare = 0.1,
		saturation = -0.04, contrast = 0.05, tint = rgb(255, 253, 248), cover = 0.62, cloud = rgb(255, 255, 255),
	} },
	{ hour = 16.6, look = { -- long warm light
		brightness = 2.7, sun = rgb(255, 208, 150), shade = rgb(152, 143, 135), indoors = rgb(174, 162, 147), sky = 0.35, exposure = 0,
		haze = 2.1, density = 0.32, air = rgb(226, 200, 168), far = rgb(124, 122, 134), glare = 0.5,
		saturation = 0, contrast = 0.05, tint = rgb(255, 246, 232), cover = 0.58, cloud = rgb(255, 232, 206),
	} },
	{ hour = 17.9, look = {
		brightness = 1.7, sun = rgb(255, 160, 100), shade = rgb(140, 126, 130), indoors = rgb(108, 97, 96), sky = 0.35, exposure = 0.3,
		haze = 2.3, density = 0.36, air = rgb(224, 152, 116), far = rgb(94, 84, 108), glare = 0.6,
		saturation = 0.05, contrast = 0.06, tint = rgb(255, 238, 228), cover = 0.5, cloud = rgb(255, 180, 140),
	} },
	{ hour = 19.2, look = {
		brightness = 1.6, sun = rgb(130, 150, 200), shade = rgb(112, 118, 148), indoors = rgb(78, 80, 98), sky = 0.3, exposure = 0.6,
		haze = 1.8, density = 0.38, air = rgb(92, 96, 122), far = rgb(38, 42, 62), glare = 0,
		saturation = -0.1, contrast = 0.05, tint = rgb(232, 234, 255), cover = 0.47, cloud = rgb(96, 98, 124),
	} },
}

-- starts the day of a session now. Server only
function Daylight.start()
	workspace:SetAttribute(STARTED, workspace:GetServerTimeNow())
end

-- hours since the midnight before the session began: 31 is seven in the morning of the second day. Starts again with each session
function Daylight.hours(): number
	local started = workspace:GetAttribute(STARTED)
	if not started then
		return SCHEDULE[1][2]
	end
	local minute = math.max(0, workspace:GetServerTimeNow() - started) / 60 % SCHEDULE[#SCHEDULE][1]
	for i = 2, #SCHEDULE do
		local from, to = SCHEDULE[i - 1], SCHEDULE[i]
		if minute <= to[1] then
			return math.map(minute, from[1], to[1], from[2], to[2])
		end
	end
	return SCHEDULE[1][2]
end

-- 0 to 24
function Daylight.hour(): number
	return Daylight.hours() % 24
end

-- whether torches and lanterns burn
function Daylight.isDark(hour: number): boolean
	return hour < 6.5 or hour > 17.6
end

local function find(class: string, name: string, parent: Instance): any
	local found = parent:FindFirstChildOfClass(class) :: Instance?
	if class == "ColorCorrectionEffect" then
		found = parent:FindFirstChild(name) -- others have their own
	end
	if not found then
		local new = Instance.new(class)
		new.Name = name
		new.Parent = parent
		found = new
	end
	return found
end

-- lights the world for an hour
function Daylight.apply(hour: number)
	local before, after = LOOKS[#LOOKS], LOOKS[1]
	for i, key in LOOKS do
		if hour >= key.hour then
			before, after = key, LOOKS[i % #LOOKS + 1]
		end
	end
	local length = (after.hour - before.hour) % 24
	local t = (hour - before.hour) % 24 / length
	local a, b = before.look, after.look
	local function number(key: string): number
		return math.lerp((a :: any)[key], (b :: any)[key], t)
	end
	local function color(key: string): Color3
		return (a :: any)[key]:Lerp((b :: any)[key], t)
	end

	Lighting.ClockTime = hour
	Lighting.GeographicLatitude = 28 -- the sun never stands straight overhead, so walls always throw a shadow
	Lighting.Brightness = number("brightness")
	Lighting.ColorShift_Top = color("sun")
	Lighting.OutdoorAmbient = color("shade")
	Lighting.Ambient = color("indoors")
	Lighting.EnvironmentDiffuseScale = number("sky")
	Lighting.EnvironmentSpecularScale = 0.6
	Lighting.ExposureCompensation = number("exposure")

	local air = find("Atmosphere", "Atmosphere", Lighting) :: Atmosphere
	air.Density, air.Haze, air.Glare = number("density"), number("haze"), number("glare")
	air.Color, air.Decay = color("air"), color("far")
	local grade = find("ColorCorrectionEffect", "DayColor", Lighting) :: ColorCorrectionEffect
	grade.Saturation, grade.Contrast, grade.TintColor = number("saturation"), number("contrast"), color("tint")
	local clouds = find("Clouds", "Clouds", workspace.Terrain) :: Clouds
	clouds.Cover, clouds.Density, clouds.Color = number("cover"), 0.45, color("cloud")
	local bloom = find("BloomEffect", "Bloom", Lighting) :: BloomEffect
	bloom.Intensity, bloom.Size, bloom.Threshold = 0.35, 24, 1.6
	local rays = find("SunRaysEffect", "SunRays", Lighting) :: SunRaysEffect
	rays.Intensity, rays.Spread = 0.05, 0.6
end

return Daylight
