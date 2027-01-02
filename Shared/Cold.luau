--!strict
-- What the cold does, and when. CLAUDE.md, section 16. Server/Warmth owns the attributes of the Player:
--   Cold    - "Cold", "Very cold" or "Freezing", "Frozen" when it killed them; nothing while warm
--   Shelter - "Fire" beside the night fire, "Roof" under a roof of the Glade; nothing in the open
-- and workspace.Frost: how many nights of frost there have been since the Box stopped.
local Cold = {}

-- first values, to be balanced
Cold.LEVELS = {
	{ name = "Cold", move = 1 },
	{ name = "Very cold", move = 0.85 },
	{ name = "Freezing", move = 0.7 }, -- and it takes health
}
Cold.DUSK, Cold.DAWN = 19.2, 6.5 -- hours between which it is cold, and the night fire needs wood

function Cold.isNight(hour: number): boolean
	return hour >= Cold.DUSK or hour < Cold.DAWN
end

-- what part of a night has gone by, in these hours of the clock
function Cold.share(hours: number): number
	return hours / (Cold.DAWN + 24 - Cold.DUSK)
end

function Cold.level(player: Player): number
	for level, entry in Cold.LEVELS do
		if player:GetAttribute("Cold") == entry.name then
			return level
		end
	end
	return 0
end

function Cold.move(player: Player): number
	local entry = Cold.LEVELS[Cold.level(player)]
	return if entry then entry.move else 1
end

return Cold
