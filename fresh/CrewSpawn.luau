-- Manual spawning starts after the terrain and the crew HUD are ready.
return function(player, players)
	local generation = 0
	local observed, pending
	local function load(expected, recovering)
		for attempt = 1, 3 do
			if player.Parent ~= players or generation ~= expected then
				return
			end
			local ok, reason = pcall(function()
				player:LoadCharacterAsync()
			end)
			if ok or player.Parent ~= players or generation ~= expected then
				return
			end
			warn("Crew spawn failed", player.UserId, reason)
			-- A service outage can outlast the two quick retries. Keep one slow
			-- retry alive until a character arrives or this player leaves.
			if recovering or attempt == 3 then
				task.delay(30, load, expected, true)
				return
			end
			task.wait(attempt * 2)
		end
	end
	local function respawn(current)
		if current == generation and pending ~= current and player.Parent == players then
			pending = current
			task.delay(players.RespawnTime, load, current)
		end
	end
	local function observe(char)
		if player.Character ~= char or observed == char then
			return
		end
		observed = char
		generation += 1
		local current = generation
		local humanoid = char:WaitForChild("Humanoid", 10)
		if current ~= generation or player.Parent ~= players or player.Character ~= char then
			return
		end
		if not humanoid or humanoid.Health <= 0 then
			respawn(current)
		else
			humanoid.Died:Once(function()
				respawn(current)
			end)
		end
	end
	player.CharacterAdded:Connect(observe)
	player.CharacterRemoving:Connect(function(char)
		if char == observed then
			observed = nil
			respawn(generation)
		end
	end)
	if player.Character then
		observe(player.Character)
	else
		load(0)
	end
end
