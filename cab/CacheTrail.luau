-- Probe outward from the cache. Both approach and retreat follow the same
-- strip of walkable ground so a fleeing animal cannot cut through a wreck.
local trail = {}

function trail.find(center, radius, sample)
	for i = 0, 7 do
		local angle = i * math.pi / 4
		local axis = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local path = {}
		for j = 0, 14 do
			local hit = sample(center + axis * (radius + j))
			if not hit or (j > 0 and math.abs(hit.Y - path[j].Y) > 0.55) then
				break
			end
			table.insert(path, hit)
		end
		if #path == 15 then
			return path
		end
	end
end

function trail.step(state, dt, startled)
	state.flee = state.flee or startled
	local clip = if state.flee then 3 elseif state.distance > 0 then 2 else 1
	state.distance = math.clamp(state.distance + dt * (if state.flee then 11 else -2.8), 0, 14)
	local index = math.min(13, math.floor(state.distance))
	local a, b = state.path[index + 1], state.path[index + 2]
	local pos = a:Lerp(b, state.distance - index)
	-- The baked nose points along local positive Z.
	local back = if state.flee then a - b else b - a
	return CFrame.lookAt(pos, pos + back), clip, state.flee and state.distance == 14
end

return trail
