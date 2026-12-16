-- Only static mesh geometry from the supplied highway pack.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local source = rb.deserializeModel(fs.readFile("build/supplied/8587855708.rbxm"))[1]
local bank = rb.Instance.new("Folder")
bank.Name = "InterstateStock"
local v = rb.Vector3.new
local function extract(name, key)
	local model = rb.Instance.new("Model")
	model.Name = "Interstate" .. name
	model:SetAttribute("PackId", "8587855708")
	local low, high = v(1e6, 1e6, 1e6), v(-1e6, -1e6, -1e6)
	local group = assert(source:FindFirstChild(key, true), key)
	for _, p in group:GetChildren() do
		if not p:IsA("MeshPart") then
			continue
		end
		for _, child in p:GetChildren() do
			if not child:IsA("SurfaceAppearance") then
				child:Destroy()
			end
		end
		p.Anchored = true
		p.CanTouch = false
		p.CanCollide = math.min(p.Size.X, p.Size.Y, p.Size.Z) > 0.32
		p.CanQuery = p.CanCollide
		p.CastShadow = p.CanCollide
		if p.CanCollide then
			p.CollisionFidelity = rb.Enum.CollisionFidelity.PreciseConvexDecomposition
		end
		for i = -1, 1, 2 do
			for j = -1, 1, 2 do
				for k = -1, 1, 2 do
					local point = p.CFrame * (p.Size * v(i, j, k) * 0.5)
					low, high = low:Min(point), high:Max(point)
				end
			end
		end
		p.Parent = model
	end
	assert(#model:GetChildren() > 0, "Missing geometry")
	local center = (low + high) * 0.5
	for _, p in model:GetChildren() do
		p.CFrame -= v(center.X, low.Y, center.Z)
	end
	model:SetAttribute("Span", high - low)
	model.Parent = bank
	print(model.Name, #model:GetChildren(), high - low)
end
extract("Cap", "end cap support")
extract("Ruin", "end cap 4 support")
extract("Bend", "highway overpass slight left turn destroyed")
extract("Fork", "ramp 2 conections")
extract("Ramp", "ramp 1")
extract("Slab", "two lanes broken")
extract("Spall", "broken highway small section")
fs.writeFile("kit/InterstateStock.rbxm", rb.serializeModel({ bank }))
