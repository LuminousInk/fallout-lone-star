-- Studio solo client, disposable local build. Begin on foot at Strawn desk
-- with Last Exit open, one good, no active shipment, and the stock pickup parked.
local run = game:GetService("RunService")
assert(game.PlaceId == 0 and run:IsStudio(), "Local Studio only")
local p = game.Players.LocalPlayer
local c = p.Character
local h = c.Humanoid
local seat = workspace.Strawn.roundhouse.Pickup.Cab
local key = assert(seat:FindFirstChildOfClass("ProximityPrompt"), "missing driver prompt")
local ledger = game.ReplicatedStorage.CampLedger
local data = game:GetService("HttpService"):JSONDecode(game.ReplicatedStorage.CountySurvey.Value)
local route = require(p.PlayerScripts.Cab.Route)
local function get(k)
	return ledger:GetAttribute(k)
end
local function distance(point)
	local delta = c:GetPivot().Position - point
	return Vector2.new(delta.X, delta.Z).Magnitude
end
assert(
	get("freight") == 0 and get("goods") == 1 and not h.SeatPart and distance(Vector3.new(-37, 0, 74)) < 10,
	"wrong start"
)
local path = game:GetService("PathfindingService"):CreatePath({ AgentRadius = 2, WaypointSpacing = 36 })
path:ComputeAsync(c:GetPivot().Position, seat.Position)
assert(path.Status == Enum.PathStatus.Success, "no path to pickup")
local payout, caps = get("auto1_1"), get("caps")
local start = os.clock()
local history = {}
local function log(message)
	table.insert(history, string.format("%.1fs %s", os.clock() - start, message))
	p:SetAttribute("EscortLog", table.concat(history, " / "))
end
for _, wp in path:GetWaypoints() do
	if distance(seat.Position) < 6 then
		break
	end
	if wp.Action == Enum.PathWaypointAction.Jump then
		h.Jump = true
	end
	h:MoveTo(wp.Position)
	if not h.MoveToFinished:Wait() then
		break
	end
end
if distance(seat.Position) > 7 then
	log("walk blocked " .. tostring(c:GetPivot().Position))
	return p:GetAttribute("EscortLog")
end
h:MoveTo(c:GetPivot().Position)
task.wait(0.4)
key:InputHoldBegin()
task.wait(0.3)
key:InputHoldEnd()
task.wait(0.3)
assert(h.SeatPart == seat, "failed boarding at " .. tostring(c:GetPivot().Position))
log("boarded")
start = os.clock()
ledger:FireServer("dispatch", 1, get("freightRevision"))
task.wait(0.5)
assert(get("escortPoint") and get("freight") == 1, "dispatch failed")
log("dispatch " .. get("trip") .. "s, first in " .. get("escortSeconds"))

-- Open M and select Escort both stops once after departure to include
-- the live guide text in each arrival record. Steering uses the road graph.
local function readGuide()
	for _, label in p.PlayerGui.CountyMap:GetChildren() do
		if label:IsA("TextButton") and label.Visible and label.Text:find("Escort", 1, true) then
			return label.Text
		end
	end
	return "No escort selected"
end
local steering = "EscortDrive"
local function drive()
	for leg = 1, 2 do
		local point = assert(get("escortPoint"), "pass expired")
		local pin = { x = point.X, z = point.Z, name = "Escort", kind = "wilderness" }
		local arrival, stopped, last, moved = nil, nil, seat.Position, os.clock()
		run:BindToRenderStep(steering, Enum.RenderPriority.Last.Value, function()
			local pos = seat.Position
			if p.PlayerGui.CountyMap.SurveyPanel.Visible then
				moved = os.clock()
				seat.SteerFloat, seat.ThrottleFloat = 0, 0
				return
			end
			if distance(point) < 84 then
				seat.ThrottleFloat, seat.SteerFloat = 0, 0
				if not arrival then
					arrival = get("escortSeconds")
					log("in range with " .. tostring(arrival) .. "s left")
					moved = os.clock()
				end
				-- Turn for Strawn at low speed while the caravan approaches.
				-- Reverse the middle third of the turn to stay between buildings.
				if leg == 1 then
					local elapsed = os.clock() - moved
					if (elapsed >= 1 and elapsed < 1.95) or (elapsed >= 4.05 and elapsed < 5.24) then
						seat.ThrottleFloat, seat.SteerFloat = 0.30, 1
					elseif elapsed >= 2.45 and elapsed < 3.52 then
						seat.ThrottleFloat, seat.SteerFloat = -0.30, -1
					end
				end
				return
			end
			if (pos - last).Magnitude > 1 then
				last, moved = pos, os.clock()
			elseif os.clock() - moved > 4 then
				stopped = seat.Parent:GetAttribute("Obstacle") or "stalled"
			end
			local nextPoint = route.next(data, pos, pin) or pin
			local delta = seat.CFrame:VectorToObjectSpace(Vector3.new(nextPoint.x - pos.X, 0, nextPoint.z - pos.Z))
			local angle = math.atan2(delta.X, -delta.Z)
			seat.SteerFloat = math.clamp(angle * 3, -1, 1)
			seat.ThrottleFloat = if math.abs(angle) > 0.48
				then 0.45
				elseif math.abs(pos.X) < 295 and math.abs(pos.Z) < 310 then 0.62
				else 1
		end)
		local sampled = false
		repeat
			task.wait(0.1)
			if arrival and not sampled and get("escortSeconds") and arrival - get("escortSeconds") >= 1 then
				log(readGuide())
				sampled = true
			end
		until get("escortPoint") ~= point or stopped or h.SeatPart ~= seat or os.clock() - start > 135
		run:UnbindFromRenderStep(steering)
		seat.ThrottleFloat, seat.SteerFloat = 0, 0
		task.wait(0.4)
		log(
			string.format(
				"pass %d gap %.1f, +%d Caps at %.0f %.0f",
				leg,
				distance(point),
				get("caps") - caps,
				seat.Position.X,
				seat.Position.Z
			)
		)
		if stopped or h.SeatPart ~= seat or os.clock() - start > 135 then
			log(stopped or "interrupted")
			return
		end
	end
	repeat
		task.wait(0.2)
	until get("freight") == 0 or os.clock() - start > 145
	task.wait(0.4)
	log("paid " .. (get("caps") - caps) .. " expected " .. (payout + 4))
end
local ok, err = pcall(drive)
if not ok then
	run:UnbindFromRenderStep(steering)
	seat.ThrottleFloat, seat.SteerFloat = 0, 0
	log(tostring(err))
end
return p:GetAttribute("EscortLog")
