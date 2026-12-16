-- The shelter shares its name with two unrelated siblings. Select by composition.
local rb, fs = require("@lune/roblox"), require("@lune/fs")
local V, F = rb.Vector3.new, rb.CFrame
local id = "287494442"
local root = rb.deserializeModel(fs.readFile(".private/fallout16/" .. id .. ".rbxm"))[1].Model
local stock = rb.Instance.new("Folder")
stock.Name = "TradeStock"
local model = rb.Instance.new("Model")
model.Name = "TradeCamp"
model:SetAttribute("StoreId", id)
model.Parent = stock

local lo, hi = V(1e7, 1e7, 1e7), V(-1e7, -1e7, -1e7)
for _, group in root:GetChildren() do
	if group.Name ~= "Model" then
		continue
	end
	local boards, panels = {}, {}
	for _, p in group:GetDescendants() do
		if p.ClassName ~= "Part" or p:FindFirstChildWhichIsA("DataModelMesh") then
			continue
		end
		if p.Name == "Base" and p.Material == rb.Enum.Material.Wood then
			table.insert(boards, p)
		elseif p.Name == "Smooth Block Model" and p.Material == rb.Enum.Material.CorrodedMetal then
			table.insert(panels, p)
		end
	end
	if #boards ~= 37 or #panels ~= 33 then
		continue
	end
	for _, pieces in { boards, panels } do
		for _, p in pieces do
			-- Construct clean parts so no source descendants or metadata survive.
			local item = rb.Instance.new("Part")
			item.Name = if pieces == boards then "Brace" else "Sheet"
			item.CFrame, item.Size, item.Color, item.Material = p.CFrame, p.Size, p.Color, p.Material
			item.Anchored = true
			item.CanCollide, item.CanTouch, item.CanQuery = false, false, false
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
	end
end
assert(#model:GetChildren() == 70, "Expected one wood and sheet metal shelter")
local origin = V((hi.X + lo.X) / 2, lo.Y, (hi.Z + lo.Z) / 2)
for _, part in model:GetChildren() do
	part.CFrame -= origin
end
model:SetAttribute("Span", hi - lo)
model.WorldPivot = F.new()
local data = rb.serializeModel({ stock })
local check = rb.deserializeModel(data)[1].TradeCamp
assert(#check:GetDescendants() == 70)
for _, p in check:GetDescendants() do
	assert(p.ClassName == "Part" and p.Anchored and not p.CanCollide and not p.CanQuery and not p.CanTouch)
end
fs.writeFile("kit/TradeStock.rbxm", data)
print(check.Name, #check:GetChildren(), check:GetAttribute("Span"))
