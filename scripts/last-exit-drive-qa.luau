-- Execute on the Studio client in a local QA copy after boarding the starter buggy or loaded pickup.
-- Set returning after unlocking the counter and boarding again at Last Exit.
local returning = false
assert(game.PlaceId == 0 and game:GetService("RunService"):IsStudio(), "Local Studio only")
local player = game.Players.LocalPlayer
local route = require(player.PlayerScripts.Cab.Route)
local data = game:GetService("HttpService"):JSONDecode(game.ReplicatedStorage.CountySurvey.Value)
local ledger = game.ReplicatedStorage.CampLedger
local freight = ledger:GetAttribute("freight") == 1
local market = data.districts[8]
local goal = if returning then data.districts[1] elseif freight then {
	hub = 1, kind = "wilderness", x = market.x + 45, z = market.z + 32,
} else market
local seat = assert(player.Character.Humanoid.SeatPart, "board the buggy")
assert(seat.Name == "Cab", "driver required")
if not freight and not returning then
	player.PlayerGui.CountyMap.FirstMarketRoute:Fire()
end
local started, moved = os.clock(), os.clock()
local last = seat.Position
local span = 0
local reason, target
local run = game:GetService("RunService")
local function guide()
	if seat.Occupant ~= player.Character.Humanoid then
		reason = "driver lost"
		return
	end
	local p = seat.Position
	local parking = if returning then route.arrival(p, true, true) else route.marketArrival(p, goal, true)
	if not returning and freight and (p.X - goal.x) ^ 2 + (p.Z - goal.z) ^ 2 < 45 ^ 2 then
		parking = goal
	end
	target = parking or route.next(data, p, goal)
	if not target then
		reason = "route lost"
		return
	end
	local offset = Vector3.new(target.x - p.X, 0, target.z - p.Z)
	local delta = seat.CFrame:VectorToObjectSpace(offset)
	local angle = math.atan2(delta.X, -delta.Z)
	local distance = (p - last).Magnitude
	if distance > 1 then
		span += distance
		last, moved = p, os.clock()
	end
	if parking and (not returning or parking.park) and offset.Magnitude < 8 then
		reason = "parked"
	elseif os.clock() - moved > 4 then
		reason = seat.Parent:GetAttribute("Obstacle") or "stalled"
	else
		seat.SteerFloat = math.clamp(angle * 3, -1, 1)
		seat.ThrottleFloat = if parking and (not returning or parking.park) then 0.34 elseif math.abs(angle) > 0.45 then 0.45
			elseif freight and math.abs(p.X) < 300 and p.Z < 390 then 0.44 else 0.88
	end
end
run:BindToRenderStep("RoadCheck", Enum.RenderPriority.Last.Value, guide)
repeat
	task.wait(0.1)
until reason or os.clock() - started > 105
run:UnbindFromRenderStep("RoadCheck")
seat.SteerFloat, seat.ThrottleFloat = 0, 0
task.wait(1)
return string.format("%s | %.1fs | %.0f studs | position %s | bearing %.0f %.0f", reason or "timeout",
	os.clock() - started, span, tostring(seat.Position), target and target.x or 0, target and target.z or 0)
