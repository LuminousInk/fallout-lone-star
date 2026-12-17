-- Breach recovery. A wiped camp waits for the host to pick Retry (the
-- pre-wave checkpoint with an emergency floor) or Rebuild (a clean wave 0).
-- Pure rules; Loop and CampCheckpoint apply the result.
local Breach = {}
Breach.floor = { hull = 60, scrap = 3 }
Breach.idle = 20
Breach.regroupSeconds = 15
Breach.regroupDistance = 220

-- Emergency floor for a retry. Never lowers what the checkpoint held, and
-- touches only the loaded values, so the save format is unchanged.
function Breach.lift(loaded)
	loaded.hull = math.max(loaded.hull, Breach.floor.hull)
	loaded.scrap = math.max(loaded.scrap, Breach.floor.scrap)
	return loaded
end

-- Players far from camp may be offered a regroup. Seated players are not.
function Breach.canRegroup(distance, seated)
	return not seated and distance > Breach.regroupDistance
end

-- One regroup per player for each recovery. Opening a new recovery clears it.
function Breach.ledger()
	local taken = setmetatable({}, { __mode = "k" })
	local self = {}
	function self.open()
		taken = setmetatable({}, { __mode = "k" })
	end
	function self.claim(player)
		if taken[player] then
			return false
		end
		taken[player] = true
		return true
	end
	return self
end

function Breach.new(clock)
	local pending, wave, hostGone, canRetry = false, 0, nil, false
	local self = {}
	function self.pending()
		return pending
	end
	function self.wave()
		return wave
	end
	-- lost: the wave number that overran the camp. retry: is a checkpoint held.
	function self.open(lost, retry)
		pending, wave, hostGone, canRetry = true, lost, nil, retry == true
	end
	-- Returns "retry" or "rebuild" for the host, nil for anyone else.
	function self.choose(choice, isHost)
		if not pending or not isHost then
			return nil
		end
		if choice == "retry" and not canRetry then
			return nil
		elseif choice ~= "retry" and choice ~= "rebuild" then
			return nil
		end
		pending, hostGone = false, nil
		return choice
	end
	-- The host left. After Breach.idle seconds the server picks Retry
	-- (or Rebuild when no checkpoint exists) so the camp never stalls.
	function self.hostLeft()
		if pending and not hostGone then
			hostGone = clock() + Breach.idle
		end
	end
	function self.hostBack()
		hostGone = nil
	end
	function self.tick()
		if pending and hostGone and clock() >= hostGone then
			pending, hostGone = false, nil
			return if canRetry then "retry" else "rebuild"
		end
		return nil
	end
	return self
end

return Breach
