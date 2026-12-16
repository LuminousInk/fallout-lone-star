-- Build the local-only dressing kit from offline Creator Store originals.
-- Neither the source models nor any original code enter the place.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local V, F = rb.Vector3.new, rb.CFrame
local stock = rb.Instance.new("Folder")
stock.Name = "RoadStock"
local function take(name, id, path, yaw, minLength)
	local root = rb.deserializeModel(fs.readFile(".private/fallout16/" .. id .. ".rbxm"))[1]
	local src = root
	for _, key in path do
		src = assert(src:FindFirstChild(key), name .. " / " .. key)
	end
	local model = rb.Instance.new("Model")
	model.Name = name
	model:SetAttribute("StoreId", tostring(id))
	local rotation = F.Angles(0, math.rad(yaw or 0), 0)
	local lo, hi = V(1e7, 1e7, 1e7), V(-1e7, -1e7, -1e7)
	local parts = src:GetDescendants()
	table.insert(parts, src)
	for _, p in parts do
		if not p:IsA("BasePart") or p.Transparency >= 0.98 or p.Size.Magnitude < (minLength or 0) then
			continue
		end
		local item
		if
			p.ClassName == "Part"
			or p.ClassName == "MeshPart"
			or p.ClassName == "WedgePart"
			or p.ClassName == "UnionOperation"
			or p.ClassName == "CornerWedgePart"
		then
			item = p:Clone()
			for _, child in item:GetChildren() do
				if child:IsA("DataModelMesh") or child:IsA("SurfaceAppearance") then
					child:ClearAllChildren()
					for _, tag in child:GetTags() do
						child:RemoveTag(tag)
					end
				else
					child:Destroy()
				end
			end
		else
			item = rb.Instance.new("Part")
			item.Size, item.Color, item.Material = p.Size, p.Color, p.Material
		end
		for _, tag in item:GetTags() do
			item:RemoveTag(tag)
		end
		for key in item:GetAttributes() do
			item:SetAttribute(key, nil)
		end
		item.CFrame = rotation * p.CFrame
		item.Name = "Salvage"
		item.Anchored = true
		item.CanCollide, item.CanTouch, item.CanQuery = false, false, false
		item.CastShadow = item.Size.Magnitude >= 4
		item.Parent = model
		for x = -1, 1, 2 do
			for y = -1, 1, 2 do
				for z = -1, 1, 2 do
					local q = item.CFrame * (item.Size * V(x, y, z) * 0.5)
					lo, hi = lo:Min(q), hi:Max(q)
				end
			end
		end
	end
	local span = hi - lo
	assert(span.Y > 0 and span.Magnitude < 130, name)
	local origin = V((hi.X + lo.X) * 0.5, lo.Y, (hi.Z + lo.Z) * 0.5)
	for _, part in model:GetChildren() do
		part.CFrame -= origin
	end
	model:SetAttribute("Span", span)
	model.WorldPivot = F.new()
	model.Parent = stock
	print(name, #model:GetChildren(), math.round(span.X), math.round(span.Y), math.round(span.Z))
	root:Destroy()
end

take("Flatbed", 5676809254, {}, 90)
take("Trailer", 5681398922, {})
take("Jeep", 8723815280, { "Model", "jeep (post-war)" }, 0, 1.6)
take("Billboard", 541789156, {}, 90, 1.3)
take("Steam", 10215182604, { "Nuked Post-War Olton Hall" }, 0, 1.2)
take("Passenger", 10215182604, { "Nuked Post-War Passenger Car" }, 0, 1.35)
take("BenchSeat", 14964398708, { "Fallout random pack", "Model", "Economy Seat" })
take("Workbench", 694956988, {})
take("Table", 3313274813, { "Junkie General Store", "Table With Decorations", "Table" })
take("Chair", 3313274813, { "Junkie General Store", "Chair" })
take("Generator", 118117382562837, { "Generator1" })
take("Crates", 438727575, { "MeshPart" })
take("Tires", 8723815280, { "Model", "jeep (post-war)", "Wheels", "FL" })
take("Toolbox", 1025224738, { "Ammuntion Box" })

local data = rb.serializeModel({ stock })
local check = rb.deserializeModel(data)[1]
for _, v in check:GetDescendants() do
	assert(v:IsA("Model") or v:IsA("BasePart") or v:IsA("DataModelMesh") or v:IsA("SurfaceAppearance"), v.ClassName)
	assert(not v:IsA("LuaSourceContainer") and not v:IsA("Seat") and not v:IsA("VehicleSeat"), v.ClassName)
end
fs.writeFile("kit/RoadStock.rbxm", data)
