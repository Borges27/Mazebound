--!strict
-- How a wall of the maze slides into the ground and out of it. The server says which walls slide and when (Server/Maze);
-- every player's own game moves them (Client/Sliding), so nothing is sent while they move.
local Sliding = {}

Sliding.TAG = "Sliding" -- on a wall while it slides. Its attributes: Home, where it stands when it is up; Start, server time; Rising
Sliding.TIME = 9 -- seconds from one end to the other
Sliding.DEPTH = 102 -- studs; takes the ivy on top of the wall below the ground too

local FREED, STUCK, DROP = 0.2, 0.9, 0.7 -- it breaks loose, drops a little and hangs there, and only then goes down

-- how far below its place a wall is, this many seconds after it started
function Sliding.depth(rising: boolean, elapsed: number): number
	local t = math.max(elapsed, 0)
	if rising then -- at full speed from the start: nobody can step on top in time
		return Sliding.DEPTH * (1 - math.min(t / Sliding.TIME, 1))
	end
	local going = math.clamp((t - STUCK) / (Sliding.TIME - STUCK), 0, 1)
	return DROP * math.min(t / FREED, 1) + (Sliding.DEPTH - DROP) * going ^ 1.4
end

return Sliding
