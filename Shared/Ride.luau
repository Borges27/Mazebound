--!strict
-- How the Box moves: coming up with people and supplies, and going down again empty. Everything follows from the second it started,
-- so each client works it out alone and the server sends only that second (Server/Box, Client/Box).
local Ride = {}

Ride.LENGTH = 27 -- seconds until the cage is up and its gates open
Ride.ALARM, Ride.STOP, Ride.OPENING, Ride.OPEN, Ride.RISE, Ride.GATES = 15, 18, 21, 24.5, 24, 26.6
Ride.LEAVING = 9 -- seconds to go down and shut the hatch
Ride.FLOOR = 0.6 -- height of the floor of the cage when it is up, level with the frame of the hatch
Ride.HATCH = 14 -- half the opening

-- studs per second; straight lines between them
local SPEEDS = { { 0, 9 }, { 4, 10 }, { 10, 24 }, { 15, 28 }, { 16.5, 20 }, { 18, 0 }, { 24, 0 }, { 25.2, 32 / 3 }, { 27, 0 } }

local function travelled(time: number): number
	local sum = 0
	for i = 1, #SPEEDS - 1 do
		local a, b = SPEEDS[i], SPEEDS[i + 1]
		if time <= a[1] then
			break
		end
		local t = math.min(time, b[1]) - a[1]
		local speed = a[2] + (b[2] - a[2]) * t / (b[1] - a[1])
		sum += (a[2] + speed) / 2 * t
	end
	return sum
end
local ALL = travelled(Ride.LENGTH)
Ride.BOTTOM = -ALL -- where it starts, against where it ends

local function ease(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

-- height of the cage, 0 when it is up
function Ride.height(time: number): number
	return travelled(math.clamp(time, 0, Ride.LENGTH)) - ALL
end
function Ride.speed(time: number): number
	return (travelled(time + 0.02) - travelled(time - 0.02)) / 0.04
end
-- the hatch first drops clear of its frame, and then its leaves part
function Ride.hatch(time: number): (number, number)
	return ease((time - Ride.OPENING) / 0.5), ease((time - Ride.OPENING - 0.7) / (Ride.OPEN - Ride.OPENING - 0.7))
end
function Ride.gates(time: number): number
	return ease((time - Ride.GATES) / 1.1)
end

-- the way down
function Ride.leavingHeight(time: number): number
	return if time > Ride.LEAVING then Ride.BOTTOM else -28 * math.clamp((time - 1.4) / 4.4, 0, 1) ^ 2
end
function Ride.leavingHatch(time: number): (number, number)
	return 1 - ease((time - 8.4) / 0.5), 1 - ease((time - 4.8) / 3.4)
end
function Ride.leavingGates(time: number): number
	return 1 - ease(time / 1.1)
end

return Ride
