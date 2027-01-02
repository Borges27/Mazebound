--!strict
-- What hunger does, and what a player may still eat today. CLAUDE.md, section 20.3. Server/Meals owns the attributes of the Player:
--   Hunger - "Hungry" or "Weak", "Starved" when it killed them; nothing while fed
--   Served - took today's meal, at the table or as a ration
--   Ate    - ate today
--   Ration - has a meal in the pocket
local Hunger = {}

-- by dawns in a row without a meal. One more than these kills. First values, to be balanced
Hunger.LEVELS = {
	{ name = "Hungry", move = 1, work = 1 },
	{ name = "Weak", move = 0.8, work = 0.7 },
}

function Hunger.level(player: Player): number
	for level, entry in Hunger.LEVELS do
		if player:GetAttribute("Hunger") == entry.name then
			return level
		end
	end
	return 0
end

-- how fast they walk, and how fast they work
function Hunger.move(player: Player): number
	local entry = Hunger.LEVELS[Hunger.level(player)]
	return if entry then entry.move else 1
end
function Hunger.work(player: Player): number
	local entry = Hunger.LEVELS[Hunger.level(player)]
	return if entry then entry.work else 1
end

-- the three things to do with a meal
local MAY: { [string]: (Player) -> boolean } = {
	Eat = function(player)
		return not player:GetAttribute("Served") and not player:GetAttribute("Ate")
	end,
	Take = function(player)
		return not player:GetAttribute("Served") and not player:GetAttribute("Ration")
	end,
	EatRation = function(player)
		return player:GetAttribute("Ration") == true and not player:GetAttribute("Ate")
	end,
}
function Hunger.may(player: Player, what: string): boolean
	return MAY[what](player)
end

return Hunger
