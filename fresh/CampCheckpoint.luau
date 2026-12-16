-- Checkpoint authority follows join order. Reconnecting players rejoin at the back.
local Round = require(script.Parent.Round)
return function(players, state, checkpointUI, prompt, save, restore, refresh)
	local checkpoint = Round.save(state)
	local function snapshot()
		checkpoint = Round.save(state)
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
			checkpointUI:FireClient(player, "Paste a camp code or use the last checkpoint", checkpoint, true)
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
		local loaded = if #code <= 40 then Round.load(code) else nil
		if not loaded then
			checkpointUI:FireClient(player, "Invalid camp code", if #code <= 40 then code else "", true)
			return
		end
		Round.restore(state, loaded)
		snapshot()
		refresh()
		checkpointUI:FireClient(player, "Camp restored")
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
	return function(player)
		if not table.find(crew, player) then
			table.insert(crew, player)
		end
	end, snapshot
end
