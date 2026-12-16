-- Server-owned wave interactions. No client-supplied damage, origin or target.
local Pulse = {}
local interval = 0.42
function Pulse.hit(state, now, distance, clear, actor)
	-- Two players can legitimately hit the same mutant in the same frame.
	if state.hp <= 0 or distance > 82 or not clear or (now < state.ready and actor == state.lastActor) then
		return false
	end
	state.lastActor = actor
	state.ready = now + 0.12
	state.hp = math.max(0, state.hp - (if distance <= 9 then 2 else 1))
	return true
end
function Pulse.contact(state, now, distance, clear)
	if state.hp <= 0 or distance > 7 or not clear or now < state.swipe then
		return false
	end
	state.swipe = now + 1.4
	return true
end
local function clear(character, bot)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character, bot }
	local eye = character.Head.Position
	return not workspace:Raycast(eye, bot.UpperTorso.Position - eye, params)
end
local function alive(player)
	local char = player.Character
	local h = char and char:FindFirstChildOfClass("Humanoid")
	if h and h.Health > 0 and char:FindFirstChild("Head") and char:FindFirstChild("HumanoidRootPart") then
		return char, h
	end
	return nil, nil
end
function Pulse.attack(bot, state, players, now)
	if now < state.swipe then
		return
	end
	for _, player in players do
		local char, h = alive(player)
		if not char then
			continue
		end
		local distance = (char.Head.Position - bot.UpperTorso.Position).Magnitude
		if distance <= 7 and Pulse.contact(state, now, distance, clear(char, bot)) then
			h:TakeDamage(18)
			return
		end
	end
end
function Pulse.equip(player, enemies, resolve, boost)
	local ready = 0
	local active
	local function give(char)
		local pack = player:WaitForChild("Backpack", 10)
		if not pack or player.Character ~= char then
			return
		end
		if active then
			active:Destroy()
		end
		local tool = Instance.new("Tool")
		active = tool
		tool.Name = "Echo Pulse"
		tool.ToolTip = "Hold click, RT or PULSE to repeat. Double effect up close."
		tool.RequiresHandle = false
		tool.CanBeDropped = false
		tool.ManualActivationOnly = true
		tool:SetAttribute("Interval", interval)
		local channel = Instance.new("RemoteEvent")
		channel.Name = "Echo"
		channel.Parent = tool
		local function cast(aim)
			local now = os.clock()
			if now < ready or active ~= tool or tool.Parent ~= char or alive(player) ~= char then
				return
			end
			ready = now + interval
			local target, distance, best = nil, 0, math.huge
			local axis = aim or char.HumanoidRootPart.CFrame.LookVector
			for bot, unit in enemies do
				local delta = bot.UpperTorso.Position - char.Head.Position
				local d = delta.Magnitude
				if unit.hp <= 0 or d > 82 or d < 0.001 then
					continue
				end
				local facing = axis:Dot(delta.Unit)
				-- A small allowance for moving actors. Explicit Tool:Activate() still
				-- uses the character's facing for the two-tap yard drill.
				local score = d + 35 * (1 - facing)
				local inside = d < 7 or facing > 0.74
				if aim then
					local lateral = axis:Cross(delta).Magnitude
					inside = facing > 0 and lateral <= 3 * (unit.scale or 1) + d * 0.05
					score = lateral + d * 0.018
				end
				if inside and score < best and clear(char, bot) then
					target, distance, best = bot, d, score
				end
			end
			if not target then
				channel:FireClient(player, "Miss")
				return
			end
			local state = enemies[target]
			if not Pulse.hit(state, now, distance, true, player) then
				channel:FireClient(player, "Miss")
				return
			end
			if state.hp > 0 and boost and boost() then
				state.hp = math.max(0, state.hp - 1)
			end
			channel:FireClient(player, if state.hp == 0 then "Down" else "Hit", state.hp)
			local ring = Instance.new("Part")
			ring.Name = "Echo"
			ring.Shape = Enum.PartType.Ball
			ring.Size = Vector3.one * 2
			ring.Anchored = true
			ring.CanCollide, ring.CanQuery, ring.CanTouch, ring.CastShadow = false, false, false, false
			ring.Material = Enum.Material.Neon
			ring.Color = if state.hp == 0 then Color3.fromRGB(116, 245, 200) else Color3.fromRGB(255, 195, 99)
			ring.Transparency = 0.45
			ring.CFrame = CFrame.new(target.UpperTorso.Position)
			ring.Parent = workspace
			game:GetService("TweenService")
				:Create(ring, TweenInfo.new(0.25), { Size = Vector3.one * 8, Transparency = 1 })
				:Play()
			game:GetService("Debris"):AddItem(ring, 0.3)
			if state.hp == 0 then
				resolve(target)
			else
				target:SetAttribute("Vitality", state.hp)
				state.stun = now + 0.45
			end
		end
		channel.OnServerEvent:Connect(function(sender, direction)
			-- Only accept the equipped owner's unit direction. This also rejects NaN.
			if sender == player and typeof(direction) == "Vector3" and math.abs(direction.Magnitude - 1) < 0.001 then
				cast(direction.Unit)
			end
		end)
		tool.Activated:Connect(function()
			cast(nil)
		end)
		tool.Parent = pack
	end
	player.CharacterRemoving:Connect(function()
		if active then
			active:Destroy()
			active = nil
		end
	end)
	player.CharacterAdded:Connect(give)
	if player.Character then
		task.spawn(give, player.Character)
	end
end
return Pulse
