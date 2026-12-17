local rb, fs = require("@lune/roblox"), require("@lune/fs")
local id = "106738566424528"
local folder = "build/supplied/"
local pack = rb.deserializeModel(fs.readFile(folder .. id .. ".rbxm"))[1]:GetChildren()[1]
require("./static-stock")("TransitStock", function(take)
	local aid = take("Stimpak", 471840159, { "Stimpak" })
	assert(#aid:GetChildren() == 16)
	for _, piece in aid:GetChildren() do
		piece.CastShadow = false
		piece:SetAttribute("RestTransparency", piece.Transparency)
	end
	local clump = pack:FindFirstChild("L1_TrashClump03:0", true)
	take("Drift", id, { pack.Name, clump.Parent.Name })
	for key, name in
		{
			Stop = "BusStop",
			Lamp = "LightPole1",
			BannerLamp = "LightPole2banner2",
			TornLamp = "LightPole2banner",
			ShortLamp = "LightPole2",
		}
	do
		local model = take(key, id, { pack.Name, name })
		for _, p in model:GetChildren() do
			if key == "Stop" and p.Size.Magnitude > 8 then
				p.CanCollide = true
				p.CanQuery = true
				p.CollisionFidelity = rb.Enum.CollisionFidelity.PreciseConvexDecomposition
			end
		end
	end
end, false, folder)
