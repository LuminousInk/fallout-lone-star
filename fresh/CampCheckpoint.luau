-- Checkpoint authority follows join order. Reconnecting players rejoin at the back.
local Round = require(script.Parent.Round)
return function(players, state, checkpointUI, prompt, save, restore, refresh, codec, archive, gate)
	local codes = codec or Round
	local maxSize = if codec then 256 else 40
	local checkpoint = codes.save(state)
	local generation, offer = 0, nil
	local function invalidate()
		generation += 1
		offer = nil
	end
	-- A fresh win or manual save after a loss used to erase the crew's
	-- only way back. Retain one prior checkpoint for the server session.
	local retry, retryWave = nil, -1
	-- Take a separate snapshot before deployment. Do not replace the
	-- host's relay panel code unless the crew wins or explicitly saves.
	local function capture()
		invalidate()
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
		invalidate()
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
		-- A breached camp must pick Retry or Rebuild before any code leaves it.
		local hold = if gate then gate() else nil
		if hold then
			checkpointUI:FireClient(player, hold)
			return false
		end
		if state.remaining > 0 then
			checkpointUI:FireClient(player, "Finish the wave first")
			return false
		end
		return true
	end
	local function nearby(player, box, radius)
		local char = player.Character
		local h = char and char:FindFirstChildOfClass("Humanoid")
		return h and h.Health > 0 and not h.Sit and not h.SeatPart
			and (char:GetPivot().Position - box:GetPivot().Position).Magnitude <= radius
	end
	-- Only the host sees the personal slot. A read may finish after a handoff,
	-- a new relay panel request or a wave start. Never deliver the stale dialog.
	local busy = {}
	local function open(player, loading)
		invalidate()
		local token = generation
		local cloud
		local message = if loading then "Paste a camp code or use the last checkpoint" else "Copy this code to keep your camp"
		local backup = if loading and retry ~= checkpoint then retry else nil
		if busy[player] then
			message = "Online backup busy. You can still copy a code."
		elseif archive then
			-- A slow service must not lock players out of the local clipboard or
			-- pre-loss slot. Drop late results rather than replacing edited text.
			busy[player] = token
			task.delay(3, function()
				if busy[player] == token and generation == token and crew[1] == player then
					invalidate()
					checkpointUI:FireClient(player, "Online backup delayed. Keep your code.", checkpoint, loading, backup)
				end
			end)
			local revision, code = archive.read(player.UserId)
			busy[player] = nil
			if token ~= generation or crew[1] ~= player or state.remaining > 0 then
				return
			end
			local saved = if code then codes.load(code) else nil
			if not revision or (code and not saved) then
				message = "Online backup unavailable. Keep a copy of your code."
			elseif not loading or saved then
				cloud = {
					mode = if loading then "load" else "save",
					token = token,
					wave = saved and saved.wave,
					code = if loading then code else nil,
				}
				if not loading then
					offer = { token = token, revision = revision, code = checkpoint }
				end
			end
		end
		checkpointUI:FireClient(player, message, checkpoint, loading, backup, cloud)
	end
	prompt(save, "Party checkpoint", "Save camp", function(player)
		if not allowed(player) then
			return
		end
		snapshot()
		open(player, false)
	end, 5)
	prompt(restore, "Party checkpoint", "Restore camp", function(player)
		if allowed(player) then
			open(player, true)
		end
	end, 5)
	local last = -math.huge
	checkpointUI.OnServerEvent:Connect(function(player, code, token)
		if player ~= crew[1] then
			return
		end
		if token ~= nil then
			if code ~= nil or not offer or token ~= offer.token then
				return
			end
			local pending = offer
			offer = nil
			last = os.clock()
			local text = "Return to the save box after the wave."
			if state.remaining == 0 and nearby(player, save, 7) then
				busy[player] = token
				local result = archive.write(player.UserId, pending.revision, pending.code)
				busy[player] = nil
				if result == "saved" then
					text = "Camp backed up online."
				elseif result == "conflict" then
					text = "Online save changed. Reopen the relay panel to review it."
				else
					text = "Backup unconfirmed. Keep a copy of your code."
				end
			end
			if crew[1] == player and token == generation then
				checkpointUI:FireClient(player, "Online status", nil, nil, nil, {
					mode = "status", token = token, text = text,
				})
			end
			return
		end
		if type(code) ~= "string" or os.clock() - last < 0.4 then
			return
		end
		last = os.clock()
		invalidate()
		if not nearby(player, restore, 14) then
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
				invalidate()
				last = -math.huge
				if crew[1] then
					checkpointUI:FireClient(crew[1], "You now manage camp saves. Your online slot is separate.", nil, nil, nil, { mode = "handoff" })
				end
			end
		end
	end)
	local function join(player)
		if not table.find(crew, player) then
			table.insert(crew, player)
		end
	end
	-- Breach recovery. Applies the retained pre-loss checkpoint through the same
	-- validated restore as the depot box. `lift` may raise values (emergency floor).
	local function recover(lift)
		local code = retry
		local loaded = if code then codes.load(code) else nil
		if not loaded then
			return false
		end
		if codes.canRestore and not codes.canRestore(loaded) then
			return false
		end
		if lift then
			lift(loaded)
		end
		invalidate()
		codes.restore(state, loaded)
		refresh()
		snapshot()
		-- The lifted camp is the new baseline; the old backup is spent.
		retry, retryWave = nil, -1
		for _, member in crew do
			checkpointUI:FireClient(member, "Camp restored")
		end
		return true
	end
	local function host()
		return crew[1]
	end
	return join, snapshot, protect, capture, recover, host
end
