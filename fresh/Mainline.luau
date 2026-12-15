return function(x)
	local d = math.abs(x)
	return if d < 512 then 254 - 80 * math.sin(d * math.pi / 1024) ^ 2 else 174 + 135 * (1 - math.cos((d - 512) / 680))
end
