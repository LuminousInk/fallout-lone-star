-- Persisted site numbers. Keep the first three of each row in original build order.
local sites = {
	{ 31, 90, 90 },
	{ 34, 111, 90 },
	{ 36, 132, 90 },
	{ 42, 177, 90 },
	{ 70, 177, 90 },
	{ -84, 108, -8 },
	{ -76, 108, -8 },
	{ -68, 109, -8 },
	{ -74, 120, -8 },
	{ -74, 132, -8 },
	-- One reserve locker at the depot, south lane or cabin row.
	{ -43, 79, -90 },
	{ -31, 131, 0 },
	{ 21, 137, 0 },
}

local function ground(g, x, z)
	local hit, normal, material = g.sample(x, z)
	if not hit or normal.Y < 0.9 or material == Enum.Material.Water or material == Enum.Material.Asphalt then
		return nil
	end
	return hit, normal
end

-- Match Ground.put's surveyed building footing and normal-aligned scatter.
-- Reject unsupported approaches as well as missing or unstable corners.
function sites.sample(g, i)
	if type(i) ~= "number" or not sites[i] then
		return nil
	end
	local x, z, yaw = table.unpack(sites[i])
	local pos, normal = ground(g, x, z)
	if not pos then
		return nil
	end
	local stock = game:GetService("ServerStorage").Salvage
	local cabin = i <= 5
	local size = if cabin
		then stock.Shed:GetAttribute("Span") * 0.86
		elseif i <= 10 then stock.Cistern:GetAttribute("Span") * 0.89
		else stock.Crate:GetAttribute("Span") * 0.86
	local basis = CFrame.new(pos) * CFrame.Angles(0, math.rad(yaw), 0)
	local low, high = pos.Y, pos.Y
	for dx = -1, 1 do
		for dz = -1, 1 do
			if dx == 0 and dz == 0 then
				continue
			end
			local corner = basis * Vector3.new(dx * size.X * 0.49, 0, dz * size.Z * 0.49)
			local p = ground(g, corner.X, corner.Z)
			if not p then
				return nil
			end
			low, high = math.min(low, p.Y), math.max(high, p.Y)
		end
	end
	if high - low > (if cabin then 1.5 else 0.65) then
		return nil
	end
	local approach = basis * Vector3.new(if cabin then 3 else 0, 0, -size.Z / 2 - 2)
	local entry = ground(g, approach.X, approach.Z)
	if not entry or math.abs(entry.Y - high) > 1.5 then
		return nil
	end
	if cabin then
		basis = basis + Vector3.new(0, high - pos.Y + 0.04, 0)
	else
		local right = basis.LookVector:Cross(normal).Unit
		basis = CFrame.fromMatrix(pos - normal * math.min(0.22, size.Y * 0.045), right, normal)
	end
	return basis, size
end

function sites.clear(basis, size, i)
	if type(i) ~= "number" or not sites[i] or not basis or not size then
		return false
	end
	-- Cab frames stay queryable even when the vehicle bodywork is decorative.
	local function empty(cf, span)
		for _, part in workspace:GetPartBoundsInBox(cf, span) do
			if part ~= workspace.Terrain then
				return false
			end
		end
		return true
	end
	return empty(basis * CFrame.new(0, size.Y / 2, 0), size)
		and empty(basis * CFrame.new(if i <= 5 then 3 else 0, 3, -size.Z / 2 - 2), Vector3.new(4, 6, 4))
end

return sites
