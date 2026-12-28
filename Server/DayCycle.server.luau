--!strict
-- Starts the clock of the day. There is no session system yet: when there is, it calls Daylight.start() as a session begins.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Daylight = require(ReplicatedStorage.Shared.Daylight)

Daylight.start()
