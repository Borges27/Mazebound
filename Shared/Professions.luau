--!strict
-- What each profession has to do, and who covers it when nobody has it. Numbers are first values, to be balanced.
local Professions = {}

export type Task = {
	id: string, -- attribute of ReplicatedStorage.Work that counts it
	text: string,
	target: number, -- for a full lobby
	stock: { string }?, -- what the task depends on, shown next to it
}

-- slots open in this order, so the most necessary work is always covered first (CLAUDE.md, "Smaller Lobbies")
Professions.SLOTS = {
	"Runner", "Medic", "Builder", "Farmer", "Runner", "Runner", "Cook", "Maintainer",
	"Medic", "Builder", "Runner", "Farmer", "Cook", "Maintainer", "Runner",
}

-- a Runner is covered by a volunteer named by the Leader; until there is a Leader, by anyone
Professions.COVERED_BY = {
	Cook = "Farmer",
	Farmer = "Cook",
	Maintainer = "Builder",
	Builder = "Maintainer",
	Medic = "Farmer",
} :: { [string]: string }

Professions.TASKS = {
	Runner = {
		{ id = "Explore", text = "Sketch new parts of the maze", target = 16 },
		{ id = "Draw", text = "Draw your sketches on the map, in the Map Room", target = 16 },
	},
	Builder = {
		{ id = "Barricade", text = "Saw planks in the Workshop and board up the gates", target = 10, stock = { "Wood" } },
		{ id = "Fence", text = "Mend the broken rails of the animal pens", target = 3 },
	},
	Farmer = {
		{ id = "Harvest", text = "Harvest the Gardens for the Kitchen", target = 8 },
		{ id = "Water", text = "Water the bare rows from the tank", target = 6 },
	},
	Medic = {
		{ id = "Herbs", text = "Pick herbs in the wood for the Infirmary", target = 6 },
		{ id = "Medicine", text = "Prepare medicine and treat the injured", target = 3, stock = { "Herbs", "Medicine" } },
	},
	Cook = {
		{ id = "Cook", text = "Cook stew and serve it at the tables", target = 4, stock = { "Ingredients", "Firewood" } },
		{ id = "Forage", text = "Pick berries from the bushes", target = 5 },
	},
	Maintainer = {
		{ id = "Firewood", text = "Bring firewood from the fallen trunks to the Kitchen", target = 6 },
		{ id = "Timber", text = "Carry logs from the Timber Yard to the Storage", target = 5 },
	},
} :: { [string]: { Task } }

-- fewer players, less work
function Professions.target(work: Task, players: number): number
	local share = if players >= 15 then 1 elseif players >= 10 then 0.75 else 0.5
	return math.ceil(work.target * share)
end

return Professions
