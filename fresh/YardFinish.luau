-- Finish the local yard kit once. Preserve glass, animated surfaces, mesh
-- textures, collision, the running rails and any material set by the artist.
local mat = Enum.Material
local finishes = {}
local function register(material, names)
	for _, name in names do
		finishes[name] = material
	end
end
register(
	mat.Concrete,
	{
		"Shop slab",
		"Pier",
		"Buttress",
		"Coping",
		"Rear apron",
		"Concrete apron",
		"Floor",
		"Footing",
		"Foundation",
		"Counterweight",
		"Keystone",
		"Bridge curb",
		"Truss pier",
		"Reinforced roof",
		"Lintel",
	}
)
register(mat.Brick, { "Wall", "Back wall", "Rear", "Rear wall", "End wall", "Side" })
register(mat.WoodPlanks, { "Pallet", "Crated spares", "Timber shell", "Timber load", "Flat deck", "Lookout deck" })
register(mat.Wood, { "Telegraph pole", "Crossarm" })
register(mat.DiamondPlate, { "Running board", "Service deck", "Catwalk", "Transfer bridge", "Landing", "Inner plate" })
register(
	mat.CorrodedMetal,
	{
		"Box",
		"ISO container",
		"Sliding door",
		"Welded doors",
		"Tank",
		"Hopper floor",
		"Hopper end",
		"Hopper side",
		"Rain cap",
		"Pipe stock",
		"Roof pitch",
		"Roof",
		"Scale canopy",
		"Drum",
		"Flue",
		"Flue crown",
		"Underframe",
		"Boiler",
		"Cooling stack",
		"Pilot",
		"Heat exchanger",
	}
)
local skip = {}
for _, name in
	{
		"Glass",
		"Window",
		"High window",
		"Windshield",
		"Glazing",
		"Clerestory",
		"Rooflight",
		"Flooded well",
		"Monitor",
		"Reactor face",
		"Cab port",
	}
do
	skip[name] = true
end

return function(yard)
	local count = 0
	for _, group in yard:GetChildren() do
		if group.Name == "Rail network" then
			continue
		end
		for _, part in group:GetDescendants() do
			if
				not part:IsA("Part")
				or part.Transparency > 0
				or skip[part.Name]
				or part:FindFirstChildOfClass("SpecialMesh")
			then
				continue
			end
			if part.Material ~= mat.SmoothPlastic and part.Material ~= mat.Plastic then
				continue
			end
			local finish = finishes[part.Name] or mat.Metal
			local p = part.Position
			local wear = 0.5 + 0.5 * math.noise(p.X / 31, p.Y / 12, p.Z / 27)
			local tint = Color3.fromRGB(79, 66, 53)
			if finish == mat.Brick then
				tint = Color3.fromRGB(103, 62, 44)
			elseif finish == mat.Concrete then
				tint = Color3.fromRGB(106, 98, 86)
			elseif finish == mat.Metal then
				tint = Color3.fromRGB(48, 47, 44)
			end
			part.Material = finish
			part.Color = part.Color:Lerp(tint, 0.23 + 0.34 * wear)
			count += 1
			if count % 160 == 0 then
				task.wait()
			end
		end
	end
	yard:SetAttribute("WeatheredParts", count)
end
