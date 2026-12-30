-- Builds ReplicatedStorage.InfectionMarks, the marks that Client/InfectionMarks copies onto an infected body.
-- Run it in Studio's command bar in Edit mode, then save the place. Game scripts cannot set a normal map, Studio can.
-- The pictures come from Art/Player/src/infection.py; UV is the rectangle of the body cage they were drawn for.
local PARTS = {
	UpperTorso = {
		uv = { Vector2.new(3.05, -3.954), Vector2.new(3.95, -2.022) },
		Skin = { 114396073843249 }, -- bare skin under the torn shirt, white to take the player's skin colour
		Infection = { 73054562271992, 129038531902314 },
		Symptoms = { 86577881882388, 92044886410461 },
		Critical = { 110828552284390, 108173907060895 },
	},
	Head = {
		uv = { Vector2.new(3.109, 0.111), Vector2.new(3.891, 0.889) },
		Symptoms = { 136239211468719, 140255239399877 },
		Critical = { 138877725312238, 112266734152435 },
	},
}

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local old = ReplicatedStorage:FindFirstChild("InfectionMarks")
if old then
	old:Destroy()
end
local folder = Instance.new("Folder")
folder.Name = "InfectionMarks"
for partName, marks in PARTS do
	local group = Instance.new("Folder")
	group.Name = partName
	for name, ids in marks do
		if name == "uv" then
			continue
		end
		local mark = Instance.new("Decal")
		mark.Name = name
		mark.TextureContent = Content.fromAssetId(ids[1])
		if ids[2] then
			mark.NormalMapContent = Content.fromAssetId(ids[2])
		end
		local fit = Instance.new("WrapTextureTransfer")
		fit.UVMinBound, fit.UVMaxBound = marks.uv[1], marks.uv[2]
		fit.Parent = mark
		mark.Parent = group
	end
	group.Parent = folder
end
folder.Parent = ReplicatedStorage
game:GetService("ChangeHistoryService"):SetWaypoint("Infection marks")
return folder
