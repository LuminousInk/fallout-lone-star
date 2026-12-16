-- Try the fallen player's position and one ring of nearby alternatives.
-- Vehicle exits supply door offsets instead. Neither path alters geometry.
local V = Vector3.new
local offsets = {
	V(0, 0, 0), V(5, 0, 0), V(-5, 0, 0), V(0, 0, 5), V(0, 0, -5),
	V(4, 0, 4), V(-4, 0, 4), V(4, 0, -4), V(-4, 0, -4),
}
local corners = { V(-1.5, 0, -1.5), V(-1.5, 0, 1.5), V(1.5, 0, -1.5), V(1.5, 0, 1.5) }
local down = V(0, -10, 0)
local body = V(3.2, 6, 3.2)

local function support(origin, rays)
	local hit = workspace:Raycast(origin, down, rays)
	if not hit or hit.Material == Enum.Material.Water or hit.Normal.Y < 0.9 then
		return nil
	end
	if hit.Instance ~= workspace.Terrain then
		local model = hit.Instance:FindFirstAncestorOfClass("Model")
		if model and model:FindFirstChildOfClass("Humanoid") then
			return nil
		end
	end
	return hit.Position.Y
end

local function check(point, offset, rays, box)
	local top = point + offset + V(0, 1, 0)
	local y = support(top, rays)
	if not y then
		return nil
	end
	local low, high = y, y
	for _, corner in corners do
		local h = support(top + corner, rays)
		if not h then
			return nil
		end
		low, high = math.min(low, h), math.max(high, h)
		if high - low > 1.2 then
			return nil
		end
	end
	local root = V(top.X, high + 3.25, top.Z)
	if math.abs(root.Y - point.Y) > 5 then
		return nil
	end
	-- Reject wall crossings and check the whole body, including queryable
	-- noncolliding limbs. Part overlap alone cannot detect voxel terrain.
	if (root - point).Magnitude > 0.01 and workspace:Raycast(point, root - point, rays) then
		return nil
	end
	if workspace:GetPartBoundsInBox(CFrame.new(root), body, box)[1] then
		return nil
	end
	for _, corner in corners do
		if workspace:Raycast(root, corner, rays) then
			return nil
		end
	end
	if workspace:Blockcast(CFrame.new(root - V(0, 2.9, 0)), V(3.2, 0.2, 3.2), V(0, 5.8, 0), rays) then
		return nil
	end
	return root
end

return function(point: Vector3, ignore: { Instance }, candidates: { Vector3 }?): Vector3?
	if typeof(point) ~= "Vector3" or not (point.Magnitude < math.huge) then
		return nil
	end
	local rays, box = RaycastParams.new(), OverlapParams.new()
	rays.FilterType = Enum.RaycastFilterType.Exclude
	rays.FilterDescendantsInstances = ignore
	rays.RespectCanCollide = true
	rays.IgnoreWater = false
	box.FilterType = Enum.RaycastFilterType.Exclude
	box.FilterDescendantsInstances = ignore
	box.MaxParts = 1
	for _, offset in candidates or offsets do
		local root = check(point, offset, rays, box)
		if root then
			return root
		end
	end
	return nil
end
