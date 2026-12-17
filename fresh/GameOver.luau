-- A lost wave ends the session. There is no retry, restore, rebuild or
-- regroup. The state is only a latch: nothing here touches a save, a backup
-- or the online slot, so camps kept from other sessions are untouched.
local GameOver = {}
-- Shown to the host when a code box is used after the loss.
GameOver.message = "Game over. This watch has fallen. Camp codes are closed for this session."
GameOver.text = "Perimeter buckled and the yard burned. This watch is over."
GameOver.notice = "No retry, no restore, no rebuild. Leave and start a new watch. Camps saved elsewhere are untouched."

function GameOver.new()
	local fallen, wave = false, 0
	local self = {}
	-- Latches once. Returns true only the first time.
	function self.fall(lost)
		if fallen then
			return false
		end
		fallen, wave = true, lost
		return true
	end
	function self.over()
		return fallen
	end
	function self.wave()
		return wave
	end
	-- Reason to refuse a wave, save or restore, or nil while the watch lives.
	function self.gate()
		return if fallen then GameOver.message else nil
	end
	return self
end

function GameOver.title(wave)
	return string.format("GAME OVER  /  WAVE %d", wave)
end

return GameOver
