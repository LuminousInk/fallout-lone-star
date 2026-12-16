-- Checkpoint authority follows join order. Reconnecting players rejoin at the back.
local Round = require(script.Parent.Round)
return function(players, state, checkpointUI, prompt, save, restore, refresh, codec)
	local codes = codec or Round
	local maxSize = if codec then 256 else 40
	local checkpoint = codes.save(state)
	-- A fresh win or manual save after a loss used to erase the crew's
	-- only way back. Retain one prior checkpoint for the server session.
	local retry, retryWave = nil, -1
	-- Take a separate snapshot before deployment. Do not replace the
	-- host's mailbox code unless the crew wins or explicitly saves.
	local function capture()
		return codes.save(state)
	end
	local function protect(before)
		local code = before or checkpoint
		local saved = codes.load(code)
		if saved and saved.wave > retryWave then
			retry, retryWave = code, saved.wave
		end
	end
	local function snapshot()
		checkpoint = codes.save(state)
		-- Saving a defeated camp at wave zero isn't a recovery. Keep the
		-- first siege's backup until restored or a wave has been won.
		if checkpoint == retry or (state.wave > 0 and state.wave >= retryWave) then
			retry, retryWave = nil, -1
		end
	end
	local crew = {}
	local function allowed(player)
		if player ~= crew[1] then
			checkpointUI:FireClient(player, "Only the host can manage checkpoints")
			return false
		end
		if state.remaining > 0 then
			checkpointUI:FireClient(player, "Finish the wave first")
			return false
		end
		return true
	end
	prompt(save, "Party checkpoint", "Save camp", function(player)
		if not allowed(player) then
			return
		end
		snapshot()
		checkpointUI:FireClient(player, "Copy this code to keep your camp", checkpoint, false)
	end, 5)
	prompt(restore, "Party checkpoint", "Restore camp", function(player)
		if allowed(player) then
			local backup = if retry ~= checkpoint then retry else nil
			checkpointUI:FireClient(player, "Paste a camp code or use the last checkpoint", checkpoint, true, backup)
		end
	end, 5)
	local last = -math.huge
	checkpointUI.OnServerEvent:Connect(function(player, code)
		if player ~= crew[1] or type(code) ~= "string" or os.clock() - last < 0.4 then
			return
		end
		local char = player.Character
		local h = char and char:FindFirstChildOfClass("Humanoid")
		last = os.clock()
		if
			not h
			or h.Health <= 0
			or h.Sit
			or h.SeatPart
			or (char:GetPivot().Position - restore:GetPivot().Position).Magnitude > 14
		then
			checkpointUI:FireClient(player, "Return to the restore box")
			return
		end
		if not allowed(player) then
			return
		end
		local loaded = if #code <= maxSize then codes.load(code) else nil
		if not loaded then
			checkpointUI:FireClient(player, "Invalid camp code", if #code <= maxSize then code else "", true)
			return
		end
		if codes.canRestore then
			local ok, reason = codes.canRestore(loaded)
			if not ok then
				checkpointUI:FireClient(player, reason, code, true)
				return
			end
		end
		codes.restore(state, loaded)
		-- Include any server-local jobs reconciled by the world restore.
		refresh()
		snapshot()
		for _, member in crew do
			checkpointUI:FireClient(member, "Camp restored")
		end
	end)
	players.PlayerRemoving:Connect(function(player)
		local index = table.find(crew, player)
		if index then
			table.remove(crew, index)
			if index == 1 then
				last = -math.huge
			end
		end
	end)
	local function join(player)
		if not table.find(crew, player) then
			table.insert(crew, player)
		end
	end
	return join, snapshot, protect, capture
end
