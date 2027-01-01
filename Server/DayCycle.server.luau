--!strict
-- The days of a session, and what the maze does in them: the south gate opens in the morning, an alarm sounds at sunset, the
-- gate closes and some sectors change during the night. On the last evening it does not close: the other three open as well.
-- There is no session system yet. When there is, it takes the place of the clock and runs these same steps.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Daylight = require(ReplicatedStorage.Shared.Daylight)
local Gates = require(script.Parent.Gates)
local Maze = require(script.Parent.Maze)

-- Open, Warning, Closed; on the last evening Nightfall and Invasion, and then Escape. Players' own games read it
local function phase(name: string)
	workspace:SetAttribute("MazePhase", name)
end

local function open()
	phase("Open")
	Gates.open("SouthDoor")
end

local STEPS: { { at: number, run: () -> () } } = { -- hours, as Daylight counts them
	{ at = 9, run = open },
	{ at = 16.8, run = function() -- a minute and three quarters to get back
		phase("Warning")
	end },
	{ at = 19.4, run = function()
		phase("Closed")
		Gates.close("SouthDoor")
	end },
	{ at = 21.5, run = Maze.shift }, -- the gate is shut by now
	{ at = 24 + 7, run = open },
	{ at = 24 + 17.5, run = function()
		phase("Nightfall")
	end },
	{ at = 24 + 20, run = function()
		phase("Invasion")
		for _, gate in { "NorthDoor", "EastDoor", "WestDoor" } do
			Gates.open(gate)
		end
		Maze.shift()
	end },
	{ at = 48 + 5, run = function()
		phase("Escape")
	end },
}

while true do
	local seed = Random.new():NextInteger(1, 2 ^ 31 - 1)
	workspace:SetAttribute("MazeSeed", seed) -- the whole session can be played again from it
	phase("Closed")
	Gates.reset()
	Maze.begin(seed)
	Daylight.start()

	local step, before = 1, Daylight.hours()
	while true do
		local now = Daylight.hours()
		if now < before - 1 then
			break -- the session is over: another one begins
		end
		before = now
		while STEPS[step] and now >= STEPS[step].at do
			STEPS[step].run()
			step += 1
		end
		task.wait(0.5)
	end
end
