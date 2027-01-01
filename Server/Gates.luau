--!strict
-- Opens and closes the gates of the Glade: two leaves each, that slide into the wall. Each leaf keeps both its places.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Sliding = require(ReplicatedStorage.Shared.Sliding)

local SQUEEZE = 0.78 -- share of the time after which nobody fits between the leaves any more
local DEEP = 14 -- studs from the middle of the gateway to clear of it
local GLADE = { "NorthDoor", "SouthDoor", "WestDoor", "EastDoor" }

local Gates = {}

local latest: { [BasePart]: number } = {} -- a gate that turns round halfway leaves its first way unfinished

local function leaves(gate: string): { BasePart }
	local model = workspace.Map.Doors[gate]
	return { model.Left, model.Right }
end

local function move(gate: string, to: "Open" | "Closed")
	for _, leaf in leaves(gate) do
		local target = leaf:GetAttribute(to) :: CFrame
		if leaf.CFrame:FuzzyEq(target, 0.01) then
			continue
		end
		CollectionService:RemoveTag(leaf, Sliding.TAG)
		local turn = (latest[leaf] or 0) + 1
		latest[leaf] = turn
		Sliding.start(leaf, leaf.CFrame, target, "Gate")
		task.delay(Sliding.TIME.Gate, function()
			if latest[leaf] == turn then
				CollectionService:RemoveTag(leaf, Sliding.TAG)
				leaf:PivotTo(target)
			end
		end)
	end
end

function Gates.open(gate: string)
	move(gate, "Open")
end

-- whoever is still between the leaves is pushed out, to the side they are closer to
local function clear(gate: string)
	local left, right = table.unpack(leaves(gate))
	local middle = ((left:GetAttribute("Closed") :: CFrame).Position + (right:GetAttribute("Closed") :: CFrame).Position) / 2
	local inward = (-middle * Vector3.new(1, 0, 1)).Unit
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if not character then
			continue
		end
		local from = (character:GetPivot().Position - middle) * Vector3.new(1, 0, 1)
		local depth = from:Dot(inward)
		if math.abs(depth) < DEEP - 4 and (from - inward * depth).Magnitude < 20 then
			character:PivotTo(character:GetPivot() + inward * ((if depth < -1 then -DEEP else DEEP) - depth))
		end
	end
end

function Gates.close(gate: string)
	move(gate, "Closed")
	local turns = latest[leaves(gate)[1]]
	task.delay(Sliding.TIME.Gate * SQUEEZE, function()
		if latest[leaves(gate)[1]] == turns then
			clear(gate)
		end
	end)
end

-- all four shut, at once
function Gates.reset()
	for _, gate in GLADE do
		for _, leaf in leaves(gate) do
			latest[leaf] = (latest[leaf] or 0) + 1
			CollectionService:RemoveTag(leaf, Sliding.TAG)
			leaf:PivotTo(leaf:GetAttribute("Closed") :: CFrame)
		end
	end
end

return Gates
