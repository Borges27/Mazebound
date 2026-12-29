--!strict
-- Shows the light version of the creature from far away. Both versions hang on the same bones, so every animation fits both.
-- The light meshes are named Far + the name of the full one; the hair has none and is simply left out.
local CHECK = 0.25 -- seconds between looks at the distance
local FAR, NEAR = 130, 110 -- studs from the camera; the gap stops it flickering between the two

local shown: { [Instance]: boolean } = {} -- creature -> whether the light version is showing

local function show(creature: Instance, far: boolean)
	for _, part in creature:GetChildren() do
		if part:IsA("MeshPart") then
			local light = string.sub(part.Name, 1, 3) == "Far"
			part.Transparency = if light == far then 0 else 1
		end
	end
end

while true do
	-- streaming takes the creature away and brings it back in pieces, so it is looked up and set again each time
	local creature = workspace:FindFirstChild("Creature")
	local root = creature and creature:FindFirstChild("RootPart") :: BasePart?
	if creature and root and creature:FindFirstChild("FarBody") then
		local distance = (workspace.CurrentCamera.CFrame.Position - root.Position).Magnitude
		local far = distance > (if shown[creature] then NEAR else FAR)
		shown[creature] = far
		show(creature, far)
	end
	task.wait(CHECK)
end
