-- Fit each span once, when the terrain on both sides has been written.
local V = Vector3.new
return function(network, ground)
	local spans, queue = {}, {}
	for _, p in network:GetDescendants() do
		local id = p:GetAttribute("TrackSpan")
		if not id then
			continue
		end
		local span = spans[id] or { parts = {} }
		spans[id] = span
		if p.Name == "Ballast" then
			span.bed = p
		end
		table.insert(span.parts, p)
	end
	-- Wait for both sides of voxel seams. A ray cast on the edge of the
	-- first tile alone hits its rounded lip before the next tile fills in.
	for _, span in spans do
		local bed = span.bed
		local pos = bed.Position
		local extent = bed.CFrame.LookVector:Abs() * (bed.Size.Z / 2) + Vector3.new(8, 0, 8)
		span.pending = 0
		for x = math.max(-64, math.floor((pos.X - extent.X) / 128)), math.min(63, math.floor((pos.X + extent.X) / 128)) do
			for z = math.max(-64, math.floor((pos.Z - extent.Z) / 128)), math.min(63, math.floor((pos.Z + extent.Z) / 128)) do
				local k = x * 256 + z
				queue[k] = queue[k] or {}
				table.insert(queue[k], span)
				span.pending += 1
			end
		end
	end
	local function fit(span)
		local bed = span.bed
		local old = bed.CFrame * CFrame.new(0, 0.62, 0)
		local half = old.LookVector * ((bed.Size.Z - 0.36) / 2)
		local side = old.RightVector * 3.1
		local function endpoint(v)
			local top = -math.huge
			for i = -1, 1 do
				local point = v + side * i
				local x, z = math.clamp(point.X, -8191, 8191), math.clamp(point.Z, -8191, 8191)
				local hit = ground.sample(x, z)
				if not hit then
					if (span.retries or 0) < 3 then
						span.retries = (span.retries or 0) + 1
						task.delay(0.08, fit, span)
					else
						warn("Missing rail ground", x, z)
					end
					return nil
				end
				top = math.max(top, hit.Y)
			end
			return V(v.X, top + 0.48, v.Z)
		end
		local a = endpoint(old.Position - half)
		if not a then
			return
		end
		local b = endpoint(old.Position + half)
		if not b then
			return
		end
		local frame = CFrame.lookAt((a + b) / 2, b)
		local length = (b - a).Magnitude
		local ratio = length / (2 * half.Magnitude)
		for _, part in span.parts do
			local localCF = old:ToObjectSpace(part.CFrame)
			if part.Name == "Ballast" or part.Name == "Rail" then
				local size = part.Size
				part.Size = V(size.X, size.Y, length + (if part == bed then 0.36 else 0.64))
			end
			part.CFrame = frame * (localCF + V(0, 0, localCF.Z * (ratio - 1)))
		end
	end
	return function(cx, cz)
		local k = cx * 256 + cz
		local items = queue[k]
		if not items then
			return
		end
		queue[k] = nil
		for _, span in items do
			span.pending -= 1
			if span.pending == 0 then
				fit(span)
			end
		end
	end
end
