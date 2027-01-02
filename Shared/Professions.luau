--!strict
-- What each profession has to do, and who covers it when nobody has it. Numbers are first values, to be balanced.
local Professions = {}

export type Task = {
	id: string, -- attribute of ReplicatedStorage.Work that counts it
	text: string,
	target: number, -- for a full lobby
	eaters: number?, -- one for every so many living players instead
	colder: boolean?, -- twice as much once the Box has stopped
	frost: string?, -- why there is nothing to do for it after the second night of frost
	stock: { string }?, -- what the task depends on, shown next to it
	steps: { { action: string, text: string } }, -- the prompts to go through, in order
	blocked: string, -- why there is nothing to do for it now
}

-- slots open in this order, so the most necessary work is always covered first (CLAUDE.md, "Smaller Lobbies")
Professions.SLOTS = {
	"Runner", "Medic", "Builder", "Farmer", "Runner", "Runner", "Cook", "Maintainer",
	"Medic", "Builder", "Runner", "Farmer", "Cook", "Maintainer", "Runner",
}

-- what a player who came back from the dead is: no profession, but a hand for all of them
Professions.GREENIE = "Greenie"

-- a Runner is covered by a volunteer named by the Leader; until there is a Leader, by anyone
Professions.COVERED_BY = {
	Cook = "Farmer",
	Farmer = "Cook",
	Maintainer = "Builder",
	Builder = "Maintainer",
	Medic = "Farmer",
} :: { [string]: string }

-- what a player is told on becoming one
Professions.PURPOSE = {
	Runner = "Learn the maze. Bring back what you see.",
	Builder = "Close the gates before the night opens them.",
	Farmer = "Everyone here eats what you grow.",
	Medic = "Keep them alive until there is a way out.",
	Cook = "Nobody runs, builds or fights on an empty stomach.",
	Maintainer = "Without firewood and timber, nothing else works.",
	Greenie = "The Box gave you back. Lend a hand wherever one is missing.",
} :: { [string]: string }

Professions.TASKS = {
	Runner = {
		{
			id = "Explore", text = "Explore the maze", target = 16,
			steps = {  },
			blocked = "",
		},
		{
			id = "Draw", text = "Draw the map", target = 16,
			steps = { { action = "Draw your sketches", text = "Draw your sketches on the map, in the Map Room" } },
			blocked = "Sketch new parts of the maze first.",
		},
	},
	Builder = {
		{
			id = "Barricade", text = "Board up the gates", target = 10, stock = { "Wood" },
			steps = { { action = "Saw planks", text = "Saw planks in the Workshop" }, { action = "Nail the planks", text = "Nail them across a gate" } },
			blocked = "No wood left in the Storage. The Maintainers bring logs.",
		},
		{
			id = "Fence", text = "Mend the pens", target = 3,
			steps = { { action = "Saw planks", text = "Saw planks in the Workshop" }, { action = "Mend the rail", text = "Mend the broken rail at the pens" } },
			blocked = "Every fence is standing.",
		},
	},
	Farmer = {
		{
			id = "Harvest", text = "Feed the Kitchen", target = 8,
			steps = { { action = "Harvest", text = "Harvest a ripe row in the Gardens" }, { action = "Store the vegetables", text = "Take the basket to the Kitchen" } },
			blocked = "Nothing is ripe. Water the bare rows.", frost = "The frost killed the Gardens.",
		},
		{
			id = "Water", text = "Water the Gardens", target = 6,
			steps = { { action = "Fill a bucket", text = "Fill a bucket at the water tank" }, { action = "Water", text = "Pour it on a bare row" } },
			blocked = "No row is bare yet.", frost = "The frost killed the Gardens.",
		},
	},
	Medic = {
		{
			id = "Herbs", text = "Gather herbs", target = 6,
			steps = { { action = "Pick herbs", text = "Pick herbs at the edge of the wood" }, { action = "Store the herbs", text = "Take them to the Infirmary" } },
			blocked = "The bushes need time to grow back.",
		},
		{
			id = "Medicine", text = "Prepare medicine", target = 3, stock = { "Herbs", "Medicine" },
			steps = { { action = "Prepare medicine", text = "Grind the herbs in the Infirmary" } },
			blocked = "Medicine takes 2 bunches of herbs.",
		},
	},
	Cook = {
		{
			id = "Cook", text = "Cook for the Glade", target = 5, eaters = 4, stock = { "Ingredients", "Firewood" },
			steps = { { action = "Cook stew", text = "Cook stew on the Kitchen fire" }, { action = "Serve the stew", text = "Serve it at a table" } },
			blocked = "Stew takes 2 ingredients and firewood.",
		},
		{
			id = "Forage", text = "Pick berries", target = 5,
			steps = { { action = "Pick berries", text = "Pick berries from the bushes" }, { action = "Store the berries", text = "Take them to the Kitchen" } },
			blocked = "The bushes need time to grow back.", frost = "The frost took the berries.",
		},
	},
	Maintainer = {
		{
			id = "Fire", text = "Wood for the night fire", target = 2, eaters = 10, colder = true, stock = { "Fuel" },
			steps = { { action = "Gather firewood", text = "Chop firewood from a fallen trunk" }, { action = "Build up the fire", text = "Stack it in the ring of stones" } },
			blocked = "",
		},
		{
			id = "Firewood", text = "Firewood for the Kitchen", target = 6,
			steps = { { action = "Gather firewood", text = "Chop firewood from a fallen trunk" }, { action = "Stack the firewood", text = "Stack it by the Kitchen fire" } },
			blocked = "",
		},
		{
			id = "Timber", text = "Stock the timber", target = 5,
			steps = { { action = "Lift a log", text = "Lift a log in the Timber Yard" }, { action = "Store the log", text = "Carry it to the Storage" } },
			blocked = "",
		},
	},
} :: { [string]: { Task } }

-- everybody's, once a day
Professions.EAT = {
	id = "Eat", text = "Eat today's meal", target = 20, eaters = 1, stock = { "Meals" },
	steps = { { action = "Eat", text = "Eat at a Kitchen table" } },
	blocked = "",
} :: Task

-- at nightfall: anybody can light it
Professions.LIGHT = {
	id = "Light", text = "Light the night fire", target = 1, stock = { "Fuel" },
	steps = { { action = "Light the fire", text = "Light it in the ring of stones" } },
	blocked = "",
} :: Task
Professions.WARM = { id = "Warm", text = "Get warm", target = 1, steps = {}, blocked = "" } :: Task

-- fewer players, less work
function Professions.target(work: Task, players: number): number
	if work.eaters then
		return math.max(1, math.ceil(players / work.eaters)) * (if work.colder and workspace:GetAttribute("BoxStopped") then 2 else 1)
	end
	local share = if players >= 15 then 1 elseif players >= 10 then 0.75 else 0.5
	return math.ceil(work.target * share)
end

return Professions
