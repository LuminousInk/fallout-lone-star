--!nonstrict
-- Owner-only admin flight rules. The server calls the same functions on every request.
local Rules = require("../src/shared/AdminFlightRules")
local OWNER = 37486049
local ACTIONS = { "Toggle", "Speed", "Move", "Day" }
local DATA = { Toggle = {}, Speed = { speed = 60 }, Move = { x = 1, z = 0, lift = 0 }, Day = {} }
local function near(a, b) return math.abs(a - b) < 1e-6 end

-- Every non-owner is denied on every action, including look-alike IDs.
for _, id in { nil, 0, 1, OWNER - 1, OWNER + 1, "37486049", 37486049.5, true } do
	for _, action in ACTIONS do
		local ok, reason = Rules.validate(id, action, DATA[action])
		assert(not ok and reason == "not-owner", "non-owner allowed " .. tostring(id) .. " " .. action)
	end
end

-- The owner passes every valid action.
for _, action in ACTIONS do
	local ok = Rules.validate(OWNER, action, DATA[action])
	assert(ok, "owner denied " .. action)
end

-- Unknown or non-string actions never reach a handler.
for _, action in { "Kick", "toggle", "", 7, nil, "__index" } do
	local ok, reason = Rules.validate(OWNER, action, {})
	assert(not ok and reason == "unknown-action", "unknown action accepted " .. tostring(action))
end

-- Speed is clamped to the allowed range and rejects non-numbers.
assert(select(3, Rules.validate(OWNER, "Speed", { speed = 1 })).speed == Rules.MIN_SPEED)
assert(select(3, Rules.validate(OWNER, "Speed", { speed = 9999 })).speed == Rules.MAX_SPEED)
assert(select(3, Rules.validate(OWNER, "Speed", { speed = 88.5 })).speed == 88.5)
for _, bad in { 0 / 0, math.huge, -math.huge, "60", nil } do
	local ok, reason = Rules.validate(OWNER, "Speed", { speed = bad })
	assert(not ok and reason == "bad-speed", "bad speed accepted " .. tostring(bad))
end
assert(not Rules.validate(OWNER, "Speed", nil))

-- Speed steps stop at the edges.
assert(Rules.nextSpeed(60, 1) == 70 and Rules.nextSpeed(60, -1) == 50)
assert(Rules.nextSpeed(Rules.MAX_SPEED, 1) == Rules.MAX_SPEED)
assert(Rules.nextSpeed(Rules.MIN_SPEED, -1) == Rules.MIN_SPEED)

-- Movement: NaN and missing fields are rejected, diagonals are normalized, lift is clamped.
local _, _, m = Rules.validate(OWNER, "Move", { x = 1, z = 1, lift = 0 })
assert(near(math.sqrt(m.x * m.x + m.z * m.z), 1), "diagonal not normalized")
local _, _, half = Rules.validate(OWNER, "Move", { x = 0.5, z = 0, lift = 0 })
assert(near(half.x, 0.5), "small input altered")
assert(select(3, Rules.validate(OWNER, "Move", { x = 0, z = 0, lift = 5 })).lift == 1)
assert(select(3, Rules.validate(OWNER, "Move", { x = 0, z = 0, lift = -5 })).lift == -1)
assert(select(3, Rules.validate(OWNER, "Move", { x = 0, z = 0 })).lift == 0, "missing lift should default to zero")
for _, bad in { { x = 0 / 0, z = 0 }, { x = 0, z = math.huge }, { x = "1", z = 0 }, { x = 0 }, {} } do
	local ok, reason = Rules.validate(OWNER, "Move", bad)
	assert(not ok and reason == "bad-vector", "bad vector accepted")
end
local ok, reason = Rules.validate(OWNER, "Move", { x = 0, z = 0, lift = 0 / 0 })
assert(not ok and reason == "bad-lift", "NaN lift accepted")
assert(not Rules.validate(OWNER, "Move", "north"))

-- Safe landing: settle down at a fixed rate, touch down at clearance, never pass the floor.
local y, touched = Rules.landingStep(50, 0, 1 / 60)
assert(not touched and near(y, 50 - Rules.LANDING_DESCENT / 60), "descent wrong")
y, touched = Rules.landingStep(Rules.LANDING_CLEARANCE + 0.1, 0, 1 / 30)
assert(touched and y == Rules.LANDING_CLEARANCE, "no touchdown at clearance")
y, touched = Rules.landingStep(-40, 0, 1 / 30)
assert(touched and y == Rules.LANDING_CLEARANCE, "below ground should snap up to clearance")
local groundY = 12
local height = 200
local steps = 0
while true do
	local nextY, done = Rules.landingStep(height, groundY, 1 / 30)
	steps += 1
	height = nextY
	if done then break end
	assert(steps < 10000, "landing never finished")
end
assert(height == groundY + Rules.LANDING_CLEARANCE, "landing ended off the floor")

print("PASS admin flight: owner-only validation, speed range, move clamps, safe landing")
