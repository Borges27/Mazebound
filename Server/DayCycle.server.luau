--!strict
-- Starts the clock of the day, and changes the maze: another one for each session, and part of it every midnight.
-- There is no session system yet. When there is, it calls Daylight.start() as a session begins and, between chapters,
-- Maze.slide(), or Maze.change() while the screen is dark.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Daylight = require(ReplicatedStorage.Shared.Daylight)
local Maze = require(script.Parent.Maze)

Maze.change(0)
Daylight.start()

local hour = Daylight.hour()
while true do
	task.wait(1)
	local now = Daylight.hour()
	if now < hour then
		Maze.slide()
	end
	hour = now
end
