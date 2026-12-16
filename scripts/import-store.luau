-- Offline import. Only geometry and paint survive. Never execute a store script.
local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local V = rb.Vector3.new
local manifest = require("@lune/serde").decode("json", fs.readFile("build/store.json"))
-- Acquired in the Creator Store and exported unparented from an isolated
-- Studio session. Only these inspected, script-free sources are eligible.
local localStock = {
	[115112553794888] = true,
	[127967694779150] = true,
	[8561543679] = true,
	[16703737576] = true,
	[8764267622] = true,
	[11090194940] = true,
	[9215374244] = true,
	[8027653806] = true,
	[9213436305] = true,
}
local countyStock = {
	[2778622343] = true,
	[8178175195] = true,
	[475503981] = true,
	[11164381023] = true,
	[11651897148] = true,
	[13955261499] = true,
	[8130199601] = true,
	[18929036939] = true,
	[13776550029] = true,
	[390052645] = true,
	[18507598434] = true,
	[12308956771] = true,
	[15192621369] = true,
}
local all = {}
local out = rb.Instance.new("Folder")
out.Name = "Salvage"
local function take(name, id, index, path)
	local acquired = localStock[id] or countyStock[id]
	if acquired and not all[id] then
		local folder = if countyStock[id] then ".private/county-salvage/" else ".private/creator-store-20261215/"
		local roots = rb.deserializeModel(fs.readFile(folder .. id .. ".rbxm"))
		assert(#roots == 1 and roots[1]:IsA("Model"), name)
		for _, instance in roots[1]:GetDescendants() do
			assert(not instance:IsA("LuaSourceContainer"), "Unexpected store script in " .. name)
		end
		all[id] = roots
	end
	if not all[id] then
		local info = manifest[tostring(id)]
		assert(info.fiatProduct.isFree and info.fiatProduct.published and info.creator.id == 1)
		all[id] = rb.deserializeModel(fs.readFile("build/creator/" .. id .. ".rbxm"))
	end
	local m = all[id][index or 1]
	for _, key in path or {} do
		m = assert(m:FindFirstChild(key, acquired == true), key)
	end
	local model = rb.Instance.new("Model")
	model.Name = name
	model:SetAttribute("StoreId", tostring(id))
	model.Parent = out
	local lo, hi = V(1e6, 1e6, 1e6), V(-1e6, -1e6, -1e6)
	local list = m:GetDescendants()
	table.insert(list, m)
	-- The plumbing and broken facade are separate meshes. Preserve their
	-- authored relative transforms and take just one building from the block.
	if name == "Tenement" then
		for _, p in m.Parent:GetChildren() do
			if
				p:IsA("MeshPart")
				and p.Name == "favela2.001"
				and (m.CFrame.Position - p.CFrame.Position).Magnitude < 3
			then
				table.insert(list, p)
				break
			end
		end
		assert(#list == #m:GetDescendants() + 2, "Tenement fittings missing")
	end
	for _, p in list do
		if
			not (p:IsA("Part") or p:IsA("MeshPart") or p:IsA("WedgePart") or p:IsA("UnionOperation"))
			or (p.Transparency >= 1 and name ~= "Litter")
		then
			continue
		end
		if name == "Saloon" then
			local group = p.Parent
			while group ~= m and group.Parent ~= m do
				group = group.Parent
			end
			if
				group.Name == "Chair"
				or group.Name == "Stool"
				or group.Name == "Lantern"
				or group.Name == "Table"
				or group.Name == "Upright Piano"
				or group.Name == "Door"
			then
				continue
			end
		end
		local item = p:Clone()
		for _, child in item:GetChildren() do
			if child:IsA("DataModelMesh") or child:IsA("SurfaceAppearance") or child:IsA("Decal") then
				child:ClearAllChildren()
			else
				child:Destroy()
			end
		end
		item.Anchored = true
		item.CanCollide = false
		item.CanQuery = false
		item.CanTouch = false
		item.CastShadow = item.Size.Magnitude >= 5
		item.Parent = model
		for i = -1, 1, 2 do
			for j = -1, 1, 2 do
				for k = -1, 1, 2 do
					local v = item.CFrame * (V(i, j, k) * item.Size * 0.5)
					lo = lo:Min(v)
					hi = hi:Max(v)
				end
			end
		end
	end
	local span = hi - lo
	assert(span.Y > 0 and span.Magnitude < 300, name)
	local origin = V((hi.X + lo.X) / 2, lo.Y, (hi.Z + lo.Z) / 2)
	for _, p in model:GetChildren() do
		p.CFrame = p.CFrame - origin
	end
	if name == "Buggy" or name == "Pickup" then
		for _, p in list do
			if p:IsA("VehicleSeat") or p:IsA("Seat") then
				model:SetAttribute(p.Name, p.CFrame.Position - origin)
				print(name, p.Name, p.CFrame.Position - origin, p.CFrame.LookVector)
			end
		end
	end
	model.WorldPivot = rb.CFrame.new()
	model:SetAttribute("Span", span)
	print(name, #model:GetChildren(), math.round(span.X), math.round(span.Y), math.round(span.Z))
end
take("Oxide", 2778622343)
take("Stripped", 8178175195)
take("Husk", 475503981)
take("Masonry", 11164381023)
take("Boiler", 11651897148)
take("OilBarrel", 13955261499)
take("Tire", 8130199601)
take("HeaderTank", 18929036939)
take("DryElm", 13776550029)
take("Tumble", 390052645)
take("Tin", 18507598434, 1, { "ScrapSheet" })
take("Valve", 12308956771, 1, { "Valve" })
take("Horsehead", 15192621369)
take("Tenement", 127967694779150, 1, { "favela2.002" })
take("Cistern", 115112553794888, 1, { "Meshes/caixadagua" })
take("Meter", 115112553794888, 1, { "Realistic power box" })
take("Litter", 8561543679)
take("FireDrum", 11090194940)
take("Wreck", 8027653806)
take("Bus", 9215374244)
take("Hulk", 9213436305)
take("Couch", 16703737576, 1, { "Old Couch" })
take("Cargo", 8764267622, 1, { "Military Crate" })
take("Mutant", 3924238625)
take("Saloon", 286794498)
take("Pickup", 6418225759, 2)
take("Buggy", 6418221666)
take("Scrapper", 3924229481, 1, { "RobotBlack" })
take("Sentry", 3924232032, 1, { "RO-01 Red" })
take("Drum", 23153987)
take("Fence", 56449052)
take("Shed", 10840661513, 1, { "Shed", "Furniture_Backyard_Shed" })
take("Crate", 10981024261, 1, { "Crates and Boxes", "CargoCrate4x4" })
take("Pump", 10981024261, 1, { "Energy_Condenser" })
for name, key in
	{
		Pole = "Telephone_Pole_01_A",
		Bench = "MetalBench_01_A",
		Stop = "Bus_Stop_01_A",
		Mail = "Mailbox_01_A",
		Lamp = "StreetLightPole_01_A",
		Bin = "Garbage_Bin_01",
		Hydrant = "FireHydrant_01_B",
		NewsRack = "Newspaper_Stand_01_B",
		AirUnit = "AC_Unit_01_A",
		StreetSignal = "Crosswalk_Indicator_01_A",
		StreetBarrel = "StreeBarrel_01_A",
	}
do
	take(name, 6370681139, 1, { key })
end
for name, index in { Taxi = 233, Van = 304, Sedan = 278, Shop = 62, Warning = 16, Sign = 14 } do
	take(name, 6933556508, index)
end
for name, index in { Oak = 10, Snag = 9, Stump = 97, Rock = 95, Shale = 53, Brush = 1, Log = 79 } do
	take(name, 6933438443, index)
end
for name, index in { Scree = 68, Gravel = 77, Outcrop = 37, Fall = 11, Branch = 19, Talus = 50 } do
	take(name, 6933438443, index)
end
local data = rb.serializeModel({ out })
local check = rb.deserializeModel(data)[1]
for _, p in check:GetDescendants() do
	assert(not p:IsA("LuaSourceContainer") and not p:IsA("RemoteEvent") and not p:IsA("TouchTransmitter"))
	if p:IsA("BasePart") then
		assert(p.Anchored and not p.CanTouch and not p.CanQuery)
	end
end
print("verified", #check:GetChildren(), #data)
fs.writeFile("kit/Salvage.rbxm", data)
