-- Server-only recovery. The vehicle never carries riders through a reset.
local Recall = {}
local function empty(car)
	for _, seat in car.seats do
		if seat.Occupant then
			return false
		end
	end
	return true
end
function Recall.record(car, cf, yaw)
	if (cf.Position - car.last.cf.Position).Magnitude >= 22 then
		car.previous = car.last
		car.last = { cf = cf, yaw = yaw }
	end
end
local function clear(car, target, players)
	local cf = target.cf
	for _, player in players do
		local character = player.Character
		if character then
			local delta = cf:PointToObjectSpace(character:GetPivot().Position)
			if
				math.abs(delta.X) < car.span.X / 2 + 2
				and math.abs(delta.Z) < car.span.Z / 2 + 2
				and math.abs(delta.Y) < car.span.Y + 3
			then
				return false
			end
		end
	end
	-- Recheck the streamed road at both axles, including elevated decks.
	for _, offset in { 0, car.axle, -car.axle } do
		local p = cf.Position + cf.LookVector * offset
		local hit = car.road(p.X, p.Z, p.Y)
		if not hit or math.abs(hit.Y - p.Y) > 2 then
			return false
		end
	end
	return not workspace:GetPartBoundsInBox(cf * CFrame.new(0, car.span.Y / 2 + 0.35, 0), car.span, car.query)[1]
end
local function reset(car, target, players, now)
	if not empty(car) or not clear(car, target, players) then
		return false
	end
	car.cancel(car)
	car.body:PivotTo(target.cf)
	car.body:SetAttribute("Obstacle", nil)
	car.body:SetAttribute("RecallState", if (target.cf.Position - car.home.cf.Position).Magnitude < 2 then "home" else nil)
	car.body:SetAttribute("RecallSeconds", nil)
	car.yaw, car.speed, car.gas, car.turn, car.time = target.yaw, 0, 0, 0, now
	car.previous, car.last = nil, target
	car.emptySince = nil
	car.retry = now + 5
	return true
end
function Recall.recover(car, player, players, now)
	local char = player.Character
	local h = char and char:FindFirstChildOfClass("Humanoid")
	if not h or h.Health <= 0 or h.SeatPart or now < car.retry or not empty(car) then
		return false
	end
	local center = car.body:GetPivot().Position
	if (char:GetPivot().Position - center).Magnitude > car.radius + 1 then
		return false
	end
	car.retry = now + 1
	for _, point in { car.last, car.previous } do
		local distance = (point.cf.Position - center).Magnitude
		if distance >= 10 and distance <= 48 and reset(car, point, players, now) then
			return true
		end
	end
	return false
end
function Recall.poll(car, players, now)
	local free = empty(car)
	local center = car.body:GetPivot().Position
	local away = (center - car.home.cf.Position).Magnitude
	car.prompt.Enabled = free
		and now >= car.retry
		and (car.previous ~= nil or (center - car.last.cf.Position).Magnitude >= 10)
	if not free or away < 2 then
		car.body:SetAttribute("RecallState", if not free then "occupied" else "home")
		car.emptySince = nil
		car.body:SetAttribute("RecallSeconds", nil)
		return false, if away >= 2 then "In use" else nil
	end
	car.emptySince = car.emptySince or now
	local remaining = 60 - (now - car.emptySince)
	-- Zero means eligible but waiting for the crew or the home bay to clear.
	car.body:SetAttribute("RecallSeconds", math.max(0, math.ceil(remaining)))
	if remaining > 0 then
		car.body:SetAttribute("RecallState", nil)
		return false, string.format("Return in %ds if clear", math.ceil(remaining))
	end
	if now < car.retry then
		return false, "Keep bay clear"
	end
	for _, player in players do
		if player.Character and (player.Character:GetPivot().Position - center).Magnitude < 65 then
			car.body:SetAttribute("RecallState", "near")
			return false, "Crew near vehicle"
		end
	end
	car.retry = now + 5
	local returned = reset(car, car.home, players, now)
	if not returned then
		car.body:SetAttribute("RecallState", "blocked")
	end
	return returned, if returned then nil else "Keep bay clear"
end
return Recall
