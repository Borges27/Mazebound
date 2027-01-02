--!strict
-- How long a Runner can sprint, and who may. CLAUDE.md, section 4.1. Server/Sprint owns the attributes of the Player:
--   Stamina   - 0 to 1; nothing while they have no body
--   Sprinting - true while they do
--   Winded    - true from the moment it ran out until RESTED: no sprinting meanwhile
local Cold = require(script.Parent.Cold)
local Hunger = require(script.Parent.Hunger)

local Stamina = {}

-- first values, to be balanced
Stamina.FASTER = 1.5 -- times the walking speed: 24 studs a second instead of 16
Stamina.LASTS = 14 -- seconds of sprint
Stamina.STANDING, Stamina.WALKING = 14, 22 -- seconds to get all of it back
Stamina.PAUSE = 1 -- before it starts to come back
Stamina.RESTED = 0.35
Stamina.MOVING = 4 -- studs a second; under this nobody is running

-- how much faster they tire, and slower they recover, by level
local HUNGRY = { 1.3, 1.6 }
local CHILLED = { 1.2, 1.4, 1.7 }

function Stamina.strain(player: Player): number
	return (HUNGRY[Hunger.level(player)] or 1) * (CHILLED[Cold.level(player)] or 1)
end

-- Runners and whoever covers them, with their hands free, on legs that still obey
function Stamina.may(player: Player): boolean
	local stage = player:GetAttribute("InfectionStage")
	return player:GetAttribute("Duty_Runner") ~= nil
		and player:GetAttribute("Condition") ~= "Dead"
		and not player:GetAttribute("Carrying")
		and not player:GetAttribute("Winded")
		and stage ~= "Symptoms"
		and stage ~= "Critical"
end

return Stamina
