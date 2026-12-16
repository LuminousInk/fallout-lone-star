-- Server-owned wave interactions. No client-supplied damage, origin or target.
local Pulse = {}
function Pulse.hit(state, now, distance, clear)
	if state.hp <= 0 or distance > 82 or not clear or now < state.ready then
		return false
	end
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
function Pulse.equip(player, enemies, resolve)
	local ready = 0
	local function give(char)
		local pack = player:WaitForChild("Backpack", 10)
		if not pack or player.Character ~= char then
			return
		end
		local tool = Instance.new("Tool")
		tool.Name = "Echo Pulse"
		tool.ToolTip = "Face a mutant and tap twice. One pulse up close."
		tool.RequiresHandle = false
		tool.CanBeDropped = false
		tool.Activated:Connect(function()
			local now = os.clock()
			if ready > now or tool.Parent ~= char or alive(player) ~= char then
				return
			end
			ready = now + 0.48
			local target, distance, best = nil, 0, math.huge
			for bot in enemies do
				local delta = bot.UpperTorso.Position - char.Head.Position
				local d = delta.Magnitude
				local facing = char.HumanoidRootPart.CFrame.LookVector:Dot(delta.Unit)
				local score = d + 35 * (1 - facing)
				if d <= 82 and (d < 7 or facing > 0.74) and score < best and clear(char, bot) then
					target, distance, best = bot, d, score
				end
			end
			if not target then
				return
			end
			local state = enemies[target]
			if not Pulse.hit(state, now, distance, true) then
				return
			end
			local ring = Instance.new("Part")
			ring.Name = "Echo"
			ring.Shape = Enum.PartType.Ball
			ring.Size = Vector3.one * 2
			ring.Anchored = true
			ring.CanCollide, ring.CanQuery, ring.CanTouch, ring.CastShadow = false, false, false, false
			ring.Material = Enum.Material.Neon
			ring.Color = Color3.fromRGB(255, 195, 99)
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
		end)
		tool.Parent = pack
	end
	player.CharacterAdded:Connect(give)
	if player.Character then
		task.spawn(give, player.Character)
	end
end
return Pulse
