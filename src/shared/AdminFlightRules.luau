--!strict
-- Pure rules for owner-only admin flight. No Roblox services are used here so
-- the server and headless tests load the same code. The server validates every
-- request; a client's claim about ownership, speed or direction is never trusted.
local Rules = {}

Rules.OWNER_USER_ID = 37486049
Rules.MIN_SPEED = 10
Rules.MAX_SPEED = 160
Rules.DEFAULT_SPEED = 60
Rules.SPEED_STEP = 10
Rules.LANDING_DESCENT = 30 -- studs per second while settling
Rules.LANDING_SCAN = 2000 -- studs searched below the root for ground
Rules.LANDING_CLEARANCE = 3 -- studs above ground at touchdown
Rules.DAY_CLOCK = 12 -- Lighting.ClockTime held while owner debug day is on
Rules.ACTIONS = { Toggle = true, Speed = true, Move = true, Day = true }

local function finite(n: any): boolean
	return type(n) == "number" and n == n and n > -math.huge and n < math.huge
end
Rules.finite = finite

function Rules.isOwner(userId: any): boolean
	return userId == Rules.OWNER_USER_ID
end

function Rules.clampSpeed(n: number): number
	return math.clamp(n, Rules.MIN_SPEED, Rules.MAX_SPEED)
end

-- Speed buttons move in fixed steps and never leave the allowed range.
function Rules.nextSpeed(current: number, direction: number): number
	local step = if direction < 0 then -Rules.SPEED_STEP else Rules.SPEED_STEP
	return Rules.clampSpeed(current + step)
end

-- Returns ok, reason, cleaned. `cleaned` contains only validated fields.
function Rules.validate(userId: any, action: any, data: any): (boolean, string?, { [string]: any }?)
	if not Rules.isOwner(userId) then
		return false, "not-owner"
	end
	if type(action) ~= "string" or Rules.ACTIONS[action] == nil then
		return false, "unknown-action"
	end
	if action == "Toggle" or action == "Day" then
		return true, nil, {}
	elseif action == "Speed" then
		if type(data) ~= "table" or not finite(data.speed) then
			return false, "bad-speed"
		end
		return true, nil, { speed = Rules.clampSpeed(data.speed) }
	else -- Move
		if type(data) ~= "table" or not finite(data.x) or not finite(data.z) then
			return false, "bad-vector"
		end
		local x, z = data.x :: number, data.z :: number
		local lift = 0
		if data.lift ~= nil then
			if not finite(data.lift) then
				return false, "bad-lift"
			end
			lift = math.clamp(data.lift :: number, -1, 1)
		end
		-- Horizontal input is a unit direction at most, so diagonals are not faster.
		local length = math.sqrt(x * x + z * z)
		if length > 1 then
			x, z = x / length, z / length
		end
		return true, nil, { x = x, z = z, lift = lift }
	end
end

-- One settle step toward the ground under a grounded root.
-- Returns the new height and whether touchdown happened on this step.
function Rules.landingStep(rootY: number, groundY: number, dt: number): (number, boolean)
	local floorY = groundY + Rules.LANDING_CLEARANCE
	if rootY - floorY <= Rules.LANDING_DESCENT * dt then
		return floorY, true
	end
	return rootY - Rules.LANDING_DESCENT * dt, false
end

return Rules
