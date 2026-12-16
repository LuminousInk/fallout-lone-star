return function(x)
	local d = math.abs(x)
	-- The west end swings south past the repair throat, then rejoins the county alignment.
	local west = if x < 0 and d < 896 then 34 * math.sin(math.pi * d / 896) ^ 2 else 0
	local z = if d < 512
		then 254 - 80 * math.sin(d * math.pi / 1024) ^ 2
		else 174 + 135 * (1 - math.cos((d - 512) / 680))
	-- Follow the low saddles west of Strawn. Both ends of each bend meet
	-- the original corridor tangentially, including at their shared knot.
	if x > -7312 and x < -5264 then
		z -= 186 * math.sin(math.pi * (x + 7312) / 2048) ^ 2
	elseif x >= -5264 and x < -4144 then
		z += 43 * math.sin(math.pi * (x + 5264) / 1120) ^ 2
	end
	return z + west
end
