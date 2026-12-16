-- Coordinates of the three clear field approaches. Negative Z is the hillside.
local lanes = {
	{ name = "South", x = 0, z = 1, range = 352, phase = 0 },
	{ name = "East", x = 1, z = 0, range = 367, phase = 2.1 },
	{ name = "West", x = -1, z = 0, range = 367, phase = 4.2 },
}
-- Leave room for the widest Ironhide at the concrete apron.
local breach = 70
local function point(lane, distance, offset)
	-- Let each group arc across the field together and straighten at the gate.
	-- Taper the bend at both edges so ranks stay ordered inside the cleared lane.
	local t = math.clamp((distance - breach) / 36, 0, 1)
	local room = math.max(0, 1 - (offset / 8) ^ 2)
	local phase = (distance - breach) / 18 + lane.phase
	local bend = (1.85 * math.sin(phase) + 0.65 * math.sin(0.57 * phase)) * t * t * (3 - 2 * t)
	local lateral = offset + room * bend
	return lane.x * distance - lane.z * lateral, lane.z * distance + lane.x * lateral
end
-- Interpolate only elevation along each runner's own curved path. The
-- two samples live on the runner, so no cache survives a wave or a restart.
local function elevation(p, required)
	local low = math.floor(p.distance / 2) * 2
	local function height(distance)
		local x, z = point(p.lane, distance, p.offset)
		return required(x, z).Y
	end
	if p.sampleAt ~= low then
		p.highY = if p.sampleAt == low + 2 then p.lowY else height(low + 2)
		p.lowY = height(low)
		p.sampleAt = low
	end
	return p.lowY + (p.highY - p.lowY) * ((p.distance - low) / 2)
end
return { lanes = lanes, point = point, breach = breach, elevation = elevation }
