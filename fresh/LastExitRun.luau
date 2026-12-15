-- The server samples the occupied vehicle on actual asphalt, never HUD coordinates.
local Run = {}
local gates = {
	{ -145, 72, 17, "Climb" },
	{ -36, 72, 16, "Straight" },
	{ 112, 72, 14, "Turn right" },
	{ 214, 132, 15, "Hold right" },
	{ 152, 192, 15, "Descend" },
	{ 48, 192, 14, "Finish" },
}
local course, market, grant
local nextPay = 0
local best = math.huge
function Run.install(root, site, reward)
	course, market, grant = root, site, reward
end
function Run.cancel(car)
	if car.run or car.resultUntil then
		car.run = nil
		car.resultUntil = nil
		car.body:SetAttribute("RunStart", nil)
		car.body:SetAttribute("RunText", nil)
	end
end
function Run.step(car, p, onDeck, now)
	if not market then
		return
	end
	local x, z = p.X - market.x, p.Z - market.z
	if car.resultUntil then
		if now >= car.resultUntil then
			Run.cancel(car)
		end
		return
	end
	local run = car.run
	if run and (now - run.start > 75 or not onDeck or z < 42 or z > 226 or x < -200 or x > 245) then
		Run.cancel(car)
		return
	end
	if not onDeck or not course:FindFirstChild("TrackDeck") then
		return
	end
	local index = if run then run.next else 1
	local gate = gates[index]
	if index == 1 or index == #gates then
		if math.abs(x - gate[1]) > 1.5 or math.abs(z - gate[2]) > gate[3] then
			return
		end
	elseif (x - gate[1]) ^ 2 + (z - gate[2]) ^ 2 > gate[3] ^ 2 then
		return
	end
	if not run then
		if car.speed <= 0 or car.body:GetPivot().LookVector.X < 0.5 then
			return
		end
		run = { start = now, next = 1 }
		car.run = run
		car.body:SetAttribute("RunStart", now)
	end
	if index < #gates then
		run.next += 1
		car.body:SetAttribute("RunText", gate[4])
		return
	end
	local seconds = now - run.start
	Run.cancel(car)
	if seconds < 10 then
		return
	end
	local reward = now >= nextPay
	if reward then
		nextPay = now + 90
		grant(5)
	end
	if seconds < best then
		best = seconds
		course:SetAttribute("LastExitBest", best)
	end
	car.body:SetAttribute(
		"RunText",
		string.format(
			"%.1fs  /  %s",
			seconds,
			if reward then "+5 crew scrap" else "Best " .. string.format("%.1fs", best)
		)
	)
	car.resultUntil = now + 7
end
return Run
