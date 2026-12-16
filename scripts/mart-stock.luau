local rb, fs = require("@lune/roblox"), require("@lune/fs")
local pack = rb.deserializeModel(fs.readFile("build/supplied/10011663148.rbxm"))[1]
local folder = rb.Instance.new("Folder")
folder.Name = "MartStock"
local V = rb.Vector3.new
local function stock(key, name, scale)
	local source = assert(pack:FindFirstChild(name, true), name)
	local m = rb.Instance.new("Model")
	m.Name = key
	m.Parent = folder
	local lo, hi = V(1e5, 1e5, 1e5), V(-1e5, -1e5, -1e5)
	local parts = source:GetDescendants()
	table.insert(parts, source)
	for _, p in parts do
		if p.ClassName ~= "MeshPart" and p.ClassName ~= "Part" then
			continue
		end
		local item = p:Clone()
		item:ClearAllChildren()
		item.Anchored = true
		item.CanTouch = false
		item.CanCollide = key ~= "MartSign" and item.Size.Magnitude * scale > 4
		item.CanQuery = item.CanCollide
		item.CastShadow = item.Size.Magnitude * scale > 4
		item.Parent = m
		for i = -1, 1, 2 do
			for j = -1, 1, 2 do
				for k = -1, 1, 2 do
					local pt = item.CFrame * (item.Size * V(i, j, k) * 0.5)
					lo, hi = lo:Min(pt), hi:Max(pt)
				end
			end
		end
	end
	local c = (lo + hi) * 0.5
	for _, item in m:GetChildren() do
		item.CFrame = item.CFrame.Rotation + (item.CFrame.Position - V(c.X, lo.Y, c.Z)) * scale
		item.Size *= scale
	end
	m:SetAttribute("Span", (hi - lo) * scale)
	m:SetAttribute("PackId", "10011663148")
	print(key, #m:GetChildren(), (hi - lo) * scale)
end
stock("MartSign", "SuperDuperMartSign", 0.59)
stock("MartCounter", "Counter", 0.86)
stock("MartShelf", "Shelf_Grocery_TwoSided_Broken02:0", 0.81)
stock("MartRack", "MagazineRack:0", 1)
stock("MartBasket", "ShoppingBasket:0", 1)
stock("MartCrate", "Beercrate_Moveable:0", 1)
stock("MartWarning", "SignWetFloor:0", 1)
require("./mart-hall")(folder)
fs.writeFile("kit/MartStock.rbxm", rb.serializeModel({ folder }))
