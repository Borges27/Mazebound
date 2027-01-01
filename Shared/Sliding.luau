--!strict
-- How the walls and the gates of the maze slide. The server says what slides, from where to where and since when;
-- every player's own game moves it (Client/Sliding), so nothing is sent while it moves.
local CollectionService = game:GetService("CollectionService")

local Sliding = {}

export type Kind = "Sink" | "Rise" | "Gate"

Sliding.TAG = "Sliding" -- on a part while it slides. Its attributes: From, To, Kind, and Start, in server time
Sliding.TIME = { Sink = 9, Rise = 9, Gate = 14 } :: { [string]: number } -- seconds from one end to the other
Sliding.DEPTH = 102 -- studs a wall goes down; takes the ivy on top of it below the ground too

local FREED, STUCK, DROP = 0.2, 0.9, 0.007 -- a wall breaks loose, drops a little and hangs there, and only then goes down

-- how much of its way a part has gone, this many seconds after it started
function Sliding.progress(kind: string, elapsed: number): number
	local time = Sliding.TIME[kind]
	local t = math.clamp(elapsed, 0, time)
	if kind == "Sink" then
		return DROP * math.min(t / FREED, 1) + (1 - DROP) * math.clamp((t - STUCK) / (time - STUCK), 0, 1) ^ 1.4
	elseif kind == "Rise" then
		return t / time -- at full speed from the start: nobody can step on top in time
	end
	local x = t / time
	return 0.5 * x + 0.5 * x * x * (3 - 2 * x) -- a gate is driven: it gathers speed and slows down
end

-- server only. The part itself is left where it is, and the tag too: whoever starts it says when it is over
function Sliding.start(part: BasePart, from: CFrame, to: CFrame, kind: Kind)
	part:SetAttribute("From", from)
	part:SetAttribute("To", to)
	part:SetAttribute("Kind", kind)
	part:SetAttribute("Start", workspace:GetServerTimeNow())
	CollectionService:AddTag(part, Sliding.TAG)
end

return Sliding
