local V = require("@lune/roblox").Vector3.new
require("./static-stock")("JeepStock", function(take)
	local jeep = take("Jeep", 8723815280, { "Model", "jeep (post-war)" }, 180)
	jeep:SetAttribute("VehicleSeat", V(-1.97, 2.72, -0.2))
	jeep:SetAttribute("SeatFR", V(2.04, 2.72, -0.2))
	jeep:SetAttribute("SeatRL", V(-1.86, 2.78, 3.93))
	jeep:SetAttribute("SeatRR", V(2.01, 2.78, 3.86))
	for _, p in jeep:GetChildren() do
		local c = p.CFrame.Position
		if c.Z < -4 and c.Y > 4 and p.Size.Magnitude > 5 then
			p.Name = "hood"
		elseif math.abs(c.X) > 3.6 and math.abs(c.Y - 1.53) < 0.04 and p.Size.Magnitude < 3 then
			p.Name = "jeep_wheel_trim"
		end
	end
end, false, "build/supplied/")
