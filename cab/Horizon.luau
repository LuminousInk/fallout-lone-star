--!strict
-- Distances in studs from the camera. Keep a margin below the five near
-- rings and the last terrain that this particular client can actually see.
local Horizon = {}
function Horizon.limit(weather: number, offset: number, edge: number, coverage: number): number
	return math.max(48, math.min(608 - 292 * weather, 608 - offset, edge - 16, coverage - 32))
end

function Horizon.advance(current: number, target: number, dt: number): number
	return math.min(target, current + 84 * math.max(0, dt))
end

-- Test the middle and both shoulders of the view. If a probe misses, the
-- preceding ring is the last observed continuous surface along that ray.
function Horizon.coverage(hit: (number, number) -> boolean): number
	for distance = 256, 640, 128 do
		for side = -1, 1 do
			if not hit(distance, side) then
				return distance - 128
			end
		end
	end
	return 640
end
-- The buyer's yard sits inside a broad core, fading over the approach road.
function Horizon.roadDust(dx: number, dz: number): number
	local t = math.clamp((880 - math.sqrt(dx * dx + dz * dz)) / 640, 0, 1)
	return 0.8 * t * t * (3 - 2 * t)
end
return Horizon
