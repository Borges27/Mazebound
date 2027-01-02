--!strict
-- A session, from the first morning to the end: days that repeat until somebody uses the key, and then the last night and the
-- way out. Only the players move it on: no number of days ever starts the Invasion. CLAUDE.md, section 2.
-- There is no lobby yet, so a session starts as soon as somebody is here. Others read it from attributes of workspace:
--   Day        - 0 until the south gate first opens, then the number of the day
--   MazePhase  - Open, Warning, Closed; Nightfall, Invasion and Escape once the key is used; Fallen or Escaped at the end
--   MazeSeed   - the whole maze of the session can be played again from it. A new one means a new session
--   KeyUsed    - set to true by whatever opens the exit: that day ends with the Nightfall
--   BoxStopped - the morning came and the Box did not
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Daylight = require(ReplicatedStorage.Shared.Daylight)
local Box = require(script.Parent.Box)
local Gates = require(script.Parent.Gates)
local Maze = require(script.Parent.Maze)
local Meals = require(script.Parent.Meals)
local PlayerCondition = require(script.Parent.PlayerCondition)
local Roster = require(script.Parent.Roster)
local Spectators = require(script.Parent.Spectators)

-- seconds; first values, to be balanced
local ARRIVAL = 120
local DAY = 255 -- until the siren
local WARNING = 105 -- from the siren to the gate
local NIGHT = 120
local SHIFT_AFTER = 18 -- into the night: the gate is shut by then
local NIGHTFALL, INVASION, ESCAPE = 120, 300, 300
local ENDING = 12 -- to take in how it ended
local LAST_BOX = NumberRange.new(5, 7) -- the morning it does not come

-- hours at which each part of the day begins
local ARRIVING, FIRST_OPENING, MORNING, SUNSET, DUSK, DARK, FIRST_LIGHT, LATE_MORNING = 8, 9, 7, 17, 19.2, 20, 5, 8

-- to try a session quickly in Studio: the attribute SessionSpeed of workspace
local function seconds(time: number): number
	local speed = if RunService:IsStudio() then workspace:GetAttribute("SessionSpeed") :: number? else nil
	return time / (speed or 1)
end

local function phase(name: string)
	workspace:SetAttribute("MazePhase", name)
end

-- lets a part of the day go by
local function pass(from: number, to: number, time: number)
	Daylight.run(from, to, seconds(time))
	task.wait(seconds(time))
end

local function keyUsed(): boolean
	return workspace:GetAttribute("KeyUsed") == true
end

local function begin()
	workspace:SetAttribute("KeyUsed", nil)
	workspace:SetAttribute("BoxStopped", nil)
	workspace:SetAttribute("Day", 0)
	local seed = Random.new():NextInteger(1, 2 ^ 31 - 1)
	workspace:SetAttribute("MazeSeed", seed)
	phase("Closed")
	Gates.reset()
	Maze.begin(seed)
	for _, player in Players:GetPlayers() do
		PlayerCondition.clear(player)
	end
	Roster.deal()
	Box.begin()
end

-- one day and the night after it. Returns false when the key was used: that evening the gate stays open
local function live(day: number): boolean
	phase("Open")
	Gates.open("SouthDoor")
	pass(if day == 1 then FIRST_OPENING else MORNING, SUNSET, DAY)
	if keyUsed() then
		return false
	end
	phase("Warning")
	pass(SUNSET, DUSK, WARNING)
	if keyUsed() then
		return false
	end
	phase("Closed")
	Gates.close("SouthDoor")
	Daylight.run(DUSK, 24 + MORNING, seconds(NIGHT))
	task.wait(seconds(SHIFT_AFTER))
	Maze.shift()
	task.wait(seconds(NIGHT - SHIFT_AFTER))
	PlayerCondition.dawn()
	Meals.dawn()
	return true
end

local function lastNight()
	phase("Nightfall")
	pass(Daylight.hour(), DARK, NIGHTFALL)
	phase("Invasion")
	for _, gate in { "NorthDoor", "EastDoor", "WestDoor" } do
		Gates.open(gate)
	end
	Maze.shift()
	pass(DARK, 24 + FIRST_LIGHT, INVASION)
	PlayerCondition.dawn()
	Meals.dawn()
	phase("Escape")
	Gates.open("ExitDoor")
	pass(FIRST_LIGHT, LATE_MORNING, ESCAPE)
end

local function story()
	Box.open()
	pass(ARRIVING, FIRST_OPENING, ARRIVAL)
	Box.close()
	local stops = math.random(LAST_BOX.Min, LAST_BOX.Max)
	local day = 1
	repeat
		if day < stops then
			Box.bring(day > 1)
		else
			workspace:SetAttribute("BoxStopped", true)
		end
		workspace:SetAttribute("Day", day)
		local another = live(day)
		day += 1
	until not another
	lastNight()
end

-- whoever goes through the exit is out of the maze for good
local function watchExit()
	if workspace:GetAttribute("MazePhase") ~= "Escape" then
		return
	end
	local edge = Maze.corner(Maze.CELLS)
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if character and PlayerCondition.living(player) then
			local position = character:GetPivot().Position
			if position.Z > edge and math.abs(position.X - Maze.center(Maze.EXIT_CELL)) < Maze.CELL / 2 then
				player:SetAttribute("Escaped", true)
				player.Character = nil
				character:Destroy()
			end
		end
	end
end

local function anyone(test: (Player) -> boolean): boolean
	for _, player in Players:GetPlayers() do
		if test(player) then
			return true
		end
	end
	return false
end

Roster.start()
Spectators.start()
while true do
	while #Players:GetPlayers() == 0 do
		task.wait(1)
	end
	begin()
	local over = false
	local telling = task.spawn(function()
		story()
		over = true
	end)
	while not over do
		task.wait(0.5)
		watchExit()
		if coroutine.status(telling) == "dead" then
			over = true -- also when something went wrong in it: a new session is better than none
		end
		-- on the first morning players are still coming in
		if workspace:GetAttribute("Day") ~= 0 and not anyone(PlayerCondition.living) then
			task.cancel(telling)
			over = true
		end
	end
	local escaped = anyone(function(player)
		return player:GetAttribute("Escaped") == true
	end)
	phase(if escaped then "Escaped" else "Fallen")
	task.wait(ENDING)
end
