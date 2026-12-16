-- Pose an untouched Salvage.Scrapper in Pickup coordinates before truck scaling.
-- The source faces +Z. Each child inherits the rotation around its parent's joint.
local function bend(parent, pivot, pitch, yaw)
	return parent * CFrame.new(pivot) * CFrame.fromOrientation(math.rad(pitch), math.rad(yaw or 0), 0) * CFrame.new(-pivot)
end

local glances = { 0, -14, 17, 7 }
return function(model, seat, index)
	local driver = index == 1
	local hip = Vector3.new(0, 2.98, 0)
	local base = CFrame.new(seat + Vector3.new(0, 0.36, 0)) * CFrame.Angles(0, math.pi, 0) * CFrame.new(-hip)
	local torso = bend(base, hip, if driver then 3 else 9)
	local function place(name, transform)
		local part = model[name]
		part.Anchored = true
		part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
		part.CFrame = transform * part.CFrame
	end

	place("LowerTorso", base)
	place("UpperTorso", torso)
	place("Head", bend(torso, Vector3.new(0, 5.12, 0), if driver then -3 else -7, glances[index]))
	for _, side in { "Left", "Right" } do
		local sign = if side == "Left" then 1 else -1
		local thigh = bend(base, hip, -89)
		local knee = Vector3.new(0, 1.65, 0.04)
		local shin = bend(thigh, knee, if driver and sign == -1 then 65 else 79)
		place(side .. "UpperLeg", thigh)
		place(side .. "LowerLeg", shin)
		place(side .. "Foot", bend(shin, Vector3.new(0, 0.34, 0.05), if driver and sign == -1 then 16 else 10))

		local upper = bend(torso, Vector3.new(0, 4.91, 0), if driver then -43 else -16)
		local elbow = Vector3.new(sign * 0.82, 3.80, 0)
		local lower = bend(upper, elbow, if driver then -68 else -65, -sign * (if driver then 12 else 20))
		local hand = bend(lower, Vector3.new(0, 2.88, 0), if driver then 9 else -12)
		place(side .. "UpperArm", upper)
		place(side .. "LowerArm", lower)
		place(side .. "Hand", hand)
	end
end
