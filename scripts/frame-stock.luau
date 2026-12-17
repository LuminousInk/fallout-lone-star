require("./static-stock")("FrameStock", function(take)
	local rack = take("ServiceStand", 3748881717, {}, 180)
	assert(#rack:GetChildren() == 85, "missing garage stand parts")
end, false, "build/supplied/")
