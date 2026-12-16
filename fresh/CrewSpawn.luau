-- Manual spawning starts after the terrain and the crew HUD are ready.
return function(player, players, rescue)
	local generation = 0
	local observed, pending
	local function land(expected, site)
		-- LoadCharacterAsync fires CharacterAdded before returning. A second
		-- generation means another spawn already owns this player.
		local char = observed
		local function current()
			return player.Parent == players and generation == expected + 1 and pending ~= generation
				and char and char.Parent and player.Character == char and observed == char
		end
		if not current() then
			return
		end
		local ok, destination = pcall(rescue.land, player, site)
		if not ok or not destination or not current() then
			return
		end
		local humanoid = char:FindFirstChildOfClass("Humanoid")
		local root = char:FindFirstChild("HumanoidRootPart")
		if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
			char:PivotTo(CFrame.new(destination))
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
			humanoid.Health = humanoid.MaxHealth * 0.5
		end
	end
	local function load(expected, recovering, site)
		for attempt = 1, 3 do
			if player.Parent ~= players or generation ~= expected then
				return
			end
			local ok, reason = pcall(function()
				player:LoadCharacterAsync()
			end)
			if ok then
				if site then
					land(expected, site)
				end
				return
			end
			if player.Parent ~= players or generation ~= expected then
				return
			end
			warn("Crew spawn failed", player.UserId, reason)
			-- A service outage can outlast the two quick retries. Keep one slow
			-- retry alive until a character arrives or this player leaves.
			if recovering or attempt == 3 then
				task.delay(30, load, expected, true, site)
				return
			end
			task.wait(attempt * 2)
		end
	end
	local function respawn(current, dead)
		if current == generation and pending ~= current and player.Parent == players then
			pending = current
			if rescue and dead and player.Character == dead then
				local used = false
				local function finish(site)
					if used or (player.Character and player.Character ~= dead) then
						return
					end
					used = true
					load(current, false, site)
				end
				local ok, accepted = pcall(rescue.begin, player, dead, finish)
				if used or (ok and accepted) then
					return
				end
				used = true
			end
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
				respawn(current, char)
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
