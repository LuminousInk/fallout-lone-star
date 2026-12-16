-- Manual spawning starts after the terrain and the crew HUD are ready.
return function(player, players)
	local generation = 0
	local function load(expected)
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
			if attempt < 3 then
				task.wait(attempt * 2)
			end
		end
	end
	local function observe(char)
		generation += 1
		local current = generation
		local humanoid = char:WaitForChild("Humanoid", 10)
		if current ~= generation or player.Parent ~= players or player.Character ~= char then
			return
		end
		local function respawn()
			task.delay(players.RespawnTime, load, current)
		end
		if not humanoid or humanoid.Health <= 0 then
			respawn()
		else
			humanoid.Died:Once(respawn)
		end
	end
	player.CharacterAdded:Connect(observe)
	if player.Character then
		observe(player.Character)
	else
		load(0)
	end
end
