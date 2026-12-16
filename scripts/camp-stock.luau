-- Only native Roblox geometry. Discard decals, linked meshes and effects.
require("./static-stock")("CampStock", function(take)
	take("PatchHut", 8152603685, { "FallOutShack" })
	take("Cookfire", 1246570062, { "Model", "Cooking station" })
	take("ViceBench", 1246570062, { "Model", "Workbench" })
end, true)
