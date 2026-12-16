-- Unscripted, native geometry only. Skip loose splinters and tiny trim.
require("./static-stock")("BlockStock", function(take)
	take("Walkup", 6194772244, {}, 0, 3)
	take("Warehouse", 910808872, {}, 0, 2)
	take("Lookout", 71104329, {})
	take("Shelving", 302914779, {})
	take("LeanTo", 506878544, {}, 0, 2)
end, true)
