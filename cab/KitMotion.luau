-- Mirror the GLB greeting across the body so the unencumbered right hand
-- waves. Roblox forward is -Z and the watch stays on the left wrist.
local V = Vector3.new
local identity = CFrame.new()
local function fade(a, b, x)
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

local function armWeight(x, y)
	if y < 0.685 then
		-- Follow the sleeve's inner edge, excluding the thigh holster.
		local edge
		if y < 0.505 then
			edge = 0.226 - 0.006 * math.clamp((y - 0.46) / 0.045, 0, 1)
		elseif y < 0.56 then
			edge = 0.22 - 0.053 * (y - 0.505) / 0.055
		elseif y < 0.64 then
			edge = 0.167 - 0.025 * (y - 0.56) / 0.08
		else
			edge = 0.142 - 0.049 * (y - 0.64) / 0.045
		end
		return if x > edge or (x > 0.205 and y < 0.55) then 1 else 0
	end
	return fade(0.065, 0.116, x) * (1 - fade(0.748, 0.791, y))
end

local function pivot(center, rotation)
	return CFrame.new(center) * rotation * CFrame.new(-center)
end

local shoulder, elbow = V(0.103, 0.734, -0.012), V(0.181, 0.626, -0.006)
local radius, wrist = V(0.183, 0.625, -0.006), V(0.227, 0.556, 0.009)
local function twist(axis, angle)
	return CFrame.fromAxisAngle(axis.Unit, math.rad(angle))
end

return function(mesh, vertex, raw, scale)
	local arm = {}
	local height = 0.99981689
	local unit = height / 32000
	local fromBind = V(1, 1, -1) * (scale / unit)
	local center = V(0, 16000 * scale, 0)
	for i = 0, buffer.readu16(raw, 0) - 1 do
		local pos = 4 + i * 9
		local x = buffer.readi16(raw, pos) * unit
		local y = buffer.readi16(raw, pos + 2) * unit
		if x <= 0.065 or y <= 0.45 or y >= 0.791 then
			continue
		end
		local weight = armWeight(x, y)
		if weight == 0 then
			continue
		end
		local z = -buffer.readi16(raw, pos + 4) * unit
		local point = V(x, y, z)
		local hand = 1 - fade(0.552, 0.586, y)
		local lower = 1 - fade(0.598, 0.657, y)
		local roll = (lower - hand) * (1 - fade(0.601, 0.627, y))
		table.insert(arm, {
			id = vertex[i],
			point = point,
			rest = V(x / unit, y / unit - 16000, -z / unit) * scale,
			weight = weight,
			upper = 1 - lower,
			elbow = lower - hand - roll,
			roll = roll,
			hand = hand,
		})
	end
	local start, posed, ready = nil, false, true
	return function(now, distance)
		if distance > 26 then
			ready = true
		elseif distance <= 18 and ready and not start then
			ready, start = false, now
		end
		if not start then
			return
		end
		local t = now - start
		if distance >= 90 or t >= 2.7 then
			if posed then
				for _, p in arm do
					mesh:SetPosition(p.id, p.rest)
				end
			end
			start, posed = nil, false
			return
		end
		local a = fade(0.05, 0.75, t) * (1 - fade(1.96, 2.7, t))
		if a <= 0 then
			return
		end
		posed = true
		local upper = pivot(shoulder, twist(V(0, 0, 1), 48 * a) * twist(V(1, 0, 0), -14 * a))
		local bend = twist(V(0, 0, 1), a * (100 + 4 * math.sin(8 * t))) * twist(wrist - elbow, -32 * a)
		local fore = upper * pivot(elbow, bend)
		local roll = fore * pivot(radius, twist(wrist - radius, -42 * a))
		local palm = roll * pivot(wrist, twist(V(0, 0, 1), a * (12 + 12 * math.sin(8 * t + 0.4)))
			* twist(V(0.023, -0.076, 0.014), -19 * a))
		for _, p in arm do
			local v = p.point
			-- Rotate the sleeve around the elbow. Blending endpoint positions
			-- alone collapses the outside of the bend at full extension.
			local target
			if p.hand == 1 then
				target = palm * v
			elseif p.upper == 1 then
				target = upper * v
			elseif p.upper > 0 then
				local rotation = identity:Lerp(bend, 1 - p.upper)
				target = upper * (elbow + rotation * (v - elbow)) + (roll * v - fore * v) * p.roll
			else
				target = (fore * v) * p.elbow + (roll * v) * p.roll + (palm * v) * p.hand
			end
			mesh:SetPosition(p.id, v:Lerp(target, p.weight) * fromBind - center)
		end
	end
end
