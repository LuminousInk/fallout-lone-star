local rb, fs = require("@lune/roblox"), require("@lune/fs")
local id = "4890871181"
local car = rb.deserializeModel(fs.readFile(".private/fallout16/" .. id .. ".rbxm"))[1]
require("./static-stock")("MonacoStock", function(take)
	local body = take("Apocalyptic Monaco", id, { "Apocalyptic Monaco" })
	-- Match the original glass to recover the importer's floor-relative origin.
	local glass = car:FindFirstChild("windows", true)
	local origin
	for _, p in body:GetChildren() do
		if (p.Size - glass.Size).Magnitude < 0.001 then
			origin = glass.CFrame.Position - p.CFrame.Position
			p.Name = "windows"
		end
	end
	assert(origin, "missing window reference")
	local drive = car:FindFirstChildWhichIsA("VehicleSeat", true)
	for _, p in car:GetDescendants() do
		if p == drive or p:IsA("Seat") then
			local pos = p.CFrame.Position - origin
			local key = if p == drive
				then "VehicleSeat"
				elseif pos.Z < drive.CFrame.Z - origin.Z + 2 then "SeatFR"
				elseif pos.X < 0 then "SeatRL"
				else "SeatRR"
			body:SetAttribute(key, pos)
			print(key, pos)
		end
	end
	for _, key in { "VehicleSeat", "SeatFR", "SeatRL", "SeatRR" } do
		assert(body:GetAttribute(key))
	end
	for _, p in body:GetChildren() do
		if p.Size.Z > 20 and p.Size.Y > 5 then
			p.Name = "hood"
		end
	end
end)
