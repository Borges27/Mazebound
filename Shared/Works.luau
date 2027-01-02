--!strict
-- How each kind of work looks and sounds. A prompt names its work in the attribute "Work"; the animations are in
-- ReplicatedStorage.WorkAnimations. The strikes come from the markers inside them, so sound and chips land with the blow.
export type Mark = {
	sound: number, -- asset
	parts: { NumberRange }, -- the pieces of the recording that hold one blow each
	volume: number,
	pitch: number?,
	chips: { color: Color3, count: number, size: number, material: Enum.Material, speed: number? }?,
	shake: number?,
}
export type Work = {
	animation: string,
	focus: Vector3, -- where the work is, from the player: right, -, forward (negative z)
	exact: boolean?, -- at the spot itself, not at the nearest side of the thing
	tool: string?, -- in the right hand (Shared/Props)
	left: string?, -- in the left hand
	holds: string?, -- in both, against the chest
	piece: string?, -- held in place at the spot while it is worked on
	free: boolean?, -- what is carried is out of the hands meanwhile
	tilt: string?, -- how what is carried moves
	marks: { [string]: Mark },
}

local R = NumberRange.new
local rgb = Color3.fromRGB
local WOOD, GRASS, GROUND = Enum.Material.Wood, Enum.Material.Grass, Enum.Material.Ground

local CHIP = { color = rgb(196, 160, 108), count = 7, size = 0.16, material = WOOD, speed = 13 }
local LEAF = { color = rgb(92, 116, 58), count = 4, size = 0.14, material = GRASS, speed = 6 }
local DUST = { color = rgb(206, 174, 124), count = 4, size = 0.06, material = WOOD, speed = 5 }
local rustle: Mark = { sound = 9113581598, parts = { R(0.5, 1), R(1.1, 1.5) }, volume = 2.4, chips = LEAF }
local grind: Mark = { sound = 9119071691, parts = { R(0.05, 0.55), R(0.5, 1) }, volume = 0.5, pitch = 1.25 }

local Works: { [string]: Work } = {
	Chop = {
		animation = "Work_Chop", tool = "Axe", focus = Vector3.new(0.15, 0, -2.9),
		marks = { Hit = { sound = 9120892235, parts = { R(1.38, 1.8) }, volume = 1.1, pitch = 0.95, chips = CHIP, shake = 0.09 } },
	},
	Saw = {
		animation = "Work_Saw", tool = "Saw", focus = Vector3.new(0.35, 0, -2.5),
		marks = {
			Push = { sound = 9114769979, parts = { R(0.5, 1.08) }, volume = 0.7, chips = DUST },
			Pull = { sound = 9114769979, parts = { R(1.45, 1.85) }, volume = 0.4, pitch = 1.08 },
		},
	},
	Hammer = {
		animation = "Work_Hammer", tool = "Hammer", focus = Vector3.new(-0.2, 0, -2.6), exact = true, free = true, piece = "Planks",
		marks = { Hit = { sound = 175233098, parts = { R(0, 0.3), R(0.38, 0.65), R(0.86, 1.15), R(1.36, 1.65) }, volume = 0.7, chips = { color = rgb(150, 118, 78), count = 3, size = 0.08, material = WOOD, speed = 7 }, shake = 0.05 } },
	},
	Harvest = {
		animation = "Work_Harvest", focus = Vector3.new(0, 0, -1.9),
		marks = { Pick = { sound = 9116333867, parts = { R(0.28, 0.65), R(1.78, 2.05) }, volume = 0.6, pitch = 0.85, chips = { color = rgb(84, 62, 44), count = 6, size = 0.13, material = GROUND, speed = 7 } } },
	},
	Pick = { animation = "Work_Pick", focus = Vector3.new(0, 0, -1.7), marks = { Pick = rustle } },
	Stir = {
		animation = "Work_Stir", tool = "Ladle", focus = Vector3.new(0.35, 0, -2.45), exact = true,
		marks = { Stir = { sound = 9125619398, parts = { R(1.4, 2.1), R(2.3, 2.9) }, volume = 0.35, pitch = 0.75 } },
	},
	Grind = {
		animation = "Work_Grind", tool = "Pestle", focus = Vector3.new(0.16, 0, -1.95), exact = true,
		marks = { Grind = grind, Knock = { sound = 9118629121, parts = { R(0, 0.25) }, volume = 0.45, pitch = 1.3 } },
	},
	Draw = {
		animation = "Work_Draw", tool = "Charcoal", focus = Vector3.new(0, 0, -1.6),
		marks = { Line = { sound = 9119071691, parts = { R(0.05, 0.35), R(0.45, 0.75) }, volume = 0.16, pitch = 2.1 } },
	},
	Eat = {
		animation = "Work_Eat", tool = "Spoon", left = "Bowl", focus = Vector3.new(0, 0, -2.4),
		marks = {
			Scoop = { sound = 9113559434, parts = { R(0.45, 0.6) }, volume = 0.08, pitch = 1.9 },
			Bite = { sound = 95249450082163, parts = { R(0.75, 1.4), R(1.55, 2.1) }, volume = 1.6 },
		},
	},
	Treat = {
		animation = "Work_Treat", tool = "Bandage", focus = Vector3.new(0, 0, -2.5), exact = true,
		marks = {
			Wrap = { sound = 9113835659, parts = { R(0.25, 0.65) }, volume = 0.5, pitch = 0.7 },
			Tight = { sound = 9113827551, parts = { R(0, 0.35) }, volume = 0.45, pitch = 0.9 },
		},
	},
	Lift = {
		animation = "Work_Lift", focus = Vector3.new(0, 0, -2.3), exact = true,
		marks = { Heave = { sound = 9120871244, parts = { R(0.4, 0.75) }, volume = 0.3, pitch = 0.7, chips = { color = rgb(92, 74, 54), count = 4, size = 0.1, material = WOOD, speed = 4 } } },
	},
	Pour = {
		animation = "Work_Lean", tilt = "Pour", focus = Vector3.new(0, 0, -2.4),
		marks = { Pour = { sound = 9125619398, parts = { R(0.55, 1.7), R(1.35, 2.5) }, volume = 0.9 } },
	},
	Fill = {
		animation = "Work_Lean", holds = "Water", tilt = "Fill", focus = Vector3.new(0, 0, -2.1),
		marks = { Pour = { sound = 9125619398, parts = { R(0.55, 1.9) }, volume = 0.9, pitch = 0.85 } },
	},
	Light = {
		animation = "Work_Lean", tool = "Stick", focus = Vector3.new(0, 0, -2.3),
		marks = { Pour = { sound = 150367086, parts = { R(0, 0.9) }, volume = 0.6 } },
	},
	Place = { animation = "Work_Lean", tilt = "Place", focus = Vector3.new(0, 0, -2.3), marks = {} },
}

return Works
