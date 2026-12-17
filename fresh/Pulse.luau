-- Server-owned wave interactions. No client-supplied damage, origin or target.
local Pulse = {}
local interval = 0.42
-- Iron Brace grit absorbs hits before health. Only touches the clock when a
-- brace is actually active, so ordinary hits stay a plain TakeDamage.
function Pulse.hurt(h, amount)
	local grit = h:GetAttribute("Grit") or 0
	if grit > 0 and workspace:GetServerTimeNow() < (h:GetAttribute("GritUntil") or 0) then
		local soaked = math.min(grit, amount)
		h:SetAttribute("Grit", grit - soaked)
		amount -= soaked
	end
	if amount > 0 then
		h:TakeDamage(amount)
	end
end
-- Line Flare exposes an attacker. About one hit in seven lands one point harder.
function Pulse.exposed(state, now)
	if state.hp > 0 and state.exposed and now < state.exposed then
		state.marks = (state.marks or 0) + 1
		if state.marks % 7 == 0 then
			state.hp -= 1
		end
	end
end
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
-- Lock a world position once. Defenders can sidestep, break sight or interrupt.
function Pulse.cancelBurst(state, now)
	if state.warning then
		state.warning:Destroy()
		state.warning = nil
		state.nextBurst = now + 3.8
	end
end
local function barrage(bot, state, players, now)
	local origin = bot.UpperTorso.Position
	if not state.warning then
		if now < (state.nextBurst or 0) or now < state.swipe then
			return false
		end
		local point, nearest = nil, 76
		for _, player in players do
			local char = alive(player)
			if char then
				local delta = char.Head.Position - origin
				local d = delta.Magnitude
				if d <= 9 then
					return false
				end
				if d < nearest and delta.Unit:Dot(-bot:GetPivot().LookVector) > 0.6 and clear(char, bot) then
					point, nearest = char.Head.Position, d
				end
			end
		end
		if not point then
			state.nextBurst = now + 0.2
			return false
		end
		local line = Instance.new("Part")
		line.Name = "Bullhorn warning"
		line.Anchored = true
		line.CanCollide = false
		line.CanTouch = false
		line.CanQuery = false
		line.CastShadow = false
		line.Material = Enum.Material.Neon
		line.Color = Color3.fromRGB(255, 56, 18)
		line.Transparency = 0.45
		line.Size = Vector3.new(0.13, 0.13, nearest)
		line.CFrame = CFrame.lookAt((origin + point) * 0.5, point)
		line.Parent = bot
		state.warning = line
		state.mark = point
		state.fireAt = now + 1.25
		state.pulses = 0
	end
	if now < state.fireAt then
		if state.pulses > 0 and now > state.fireAt - 0.1 then
			state.warning.Transparency = 1
		end
		return true
	end
	if state.pulses == 3 then
		Pulse.cancelBurst(state, now)
		return false
	end
	state.pulses += 1
	state.fireAt = now + 0.21
	local line = state.warning
	line.Transparency = 0
	line.Color = Color3.fromRGB(255, 194, 71)
	line.Size = Vector3.new(0.35, 0.35, line.Size.Z)
	for _, player in players do
		local char, h = alive(player)
		if char and (char.Head.Position - state.mark).Magnitude <= 4 and clear(char, bot) then
			Pulse.hurt(h, 6)
		end
	end
	return true
end
function Pulse.attack(bot, state, players, now)
	if state.role == "Bullhorn" and barrage(bot, state, players, now) then
		return true
	end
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
			Pulse.hurt(h, 18)
			return
		end
	end
end
-- Both pieces of equipment share one player clock, even across a quick swap.
-- A second contact in the glove arc can interrupt a runner, never a third.
local function sweep(enemies, char, axis)
	local first, second
	local nearest, other = math.huge, math.huge
	for bot, unit in enemies do
		local delta = bot.UpperTorso.Position - char.Head.Position
		local d = delta.Magnitude
		if unit.hp <= 0 or d < 0.001 or d > 9 then
			continue
		end
		local dot = axis:Dot(delta.Unit)
		local score = d + 3 * (1 - dot)
		if dot >= 0.55 and score < other and clear(char, bot) then
			if score < nearest then
				second, other = first, nearest
				first, nearest = bot, score
			else
				second, other = bot, score
			end
		end
	end
	return first, second
end

local function focus(enemies, char, aim, reach)
	local target, distance, best = nil, 0, math.huge
	local axis = aim or char.HumanoidRootPart.CFrame.LookVector
	for bot, unit in enemies do
		local delta = bot.UpperTorso.Position - char.Head.Position
		local d = delta.Magnitude
		if unit.hp <= 0 or d > (reach or 82) or d < 0.001 then
			continue
		end
		local facing = axis:Dot(delta.Unit)
		-- Explicit activation in the yard drill uses the avatar's facing.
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
	return target, distance
end

-- The owner receives reliable results. A lost cosmetic burst never changes a hit.
local burst
function Pulse.watchImpact(target, down, powered)
	if burst then
		burst:FireAllClients(target.UpperTorso.Position, down, false, powered)
	end
end
local function impact(target, state, now, melee, resolve)
	burst:FireAllClients(target.UpperTorso.Position, state.hp == 0, melee)
	if state.hp == 0 then
		resolve(target)
	else
		target:SetAttribute("Vitality", state.hp)
		state.stun = math.max(state.stun, now + (if melee then 0.7 else 0.45))
	end
end

-- The warm brass orbit and the blue cuff must be readable on other avatars.
-- Each assembly has a single hand attachment and no gameplay collision.
local function makeGear(tool, melee)
	local V, frame, rgb = Vector3.new, CFrame.new, Color3.fromRGB
	local steel, brass, oxide = rgb(54, 55, 51), rgb(180, 123, 60), rgb(125, 64, 44)
	local handle
	local function piece(name, size, offset, color, shape, glow)
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part.Color = color
		part.Shape = shape or Enum.PartType.Block
		part.Material = if glow then Enum.Material.Neon else Enum.Material.Metal
		part.Massless = true
		part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = false, false, false, false
		part.CFrame = offset
		if handle then
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1 = handle, part
			weld.Parent = part
		else
			handle = part
		end
		part.Parent = tool
	end
	local drum = Enum.PartType.Cylinder
	local cross = CFrame.Angles(0, math.pi / 2, 0)
	if melee then
		piece("Handle", V(1.04, 1.02, 1.08), frame(), steel)
		piece("Cuff", V(0.4, 1.37, 1.37), frame(0, 0, 0.45) * cross, oxide, drum)
		piece("Arc", V(0.12, 1.4, 1.4), frame(0, 0, 0.27) * cross, rgb(99, 218, 209), drum, true)
		piece("Plate", V(1.12, 0.25, 0.91), frame(0, 0.51, -0.21), brass)
		for i = -1, 1 do
			piece("Pad", V(0.31, 0.64, 0.32), frame(i * 0.38, 0.04, -0.58), oxide)
		end
	else
		piece("Handle", V(0.45, 1.06, 0.5), frame(), steel)
		piece("Cradle", V(0.62, 0.28, 1.39), frame(0, 0.54, -0.33), oxide)
		piece("Core", V(0.72, 0.72, 0.72), frame(0, 0.93, -0.56), rgb(255, 178, 66), Enum.PartType.Ball, true)
		for _, side in { -1, 1 } do
			piece("Orbit", V(0.14, 0.91, 0.91), frame(0.35 * side, 0.93, -0.56), brass, drum)
			piece("Hub", V(0.16, 0.39, 0.39), frame(0.44 * side, 0.93, -0.56), steel, drum)
		end
	end
end

function Pulse.equip(player, enemies, resolve, boost, store)
	if not burst then
		burst = Instance.new("UnreliableRemoteEvent")
		burst.Name = "WaveImpact"
		burst.Parent = game:GetService("ReplicatedStorage")
	end
	local ready = 0
	local tools = {}
	local active, issued
	local function remove()
		issued = nil
		for _, tool in tools do
			tool:Destroy()
		end
		table.clear(tools)
	end
	local function give(char, pack)
		if not pack or issued == pack or player.Character ~= char then
			return
		end
		remove()
		issued = pack
		local function issue(melee, item)
			local tool = Instance.new("Tool")
			table.insert(tools, tool)
			local cadence = if item then item.interval elseif melee then 0.84 else interval
			tool.Name = if item then item.name elseif melee then "Flux Glove" else "Echo Pulse"
			tool.ToolTip = if melee
				then "Hold click, RT or SWEEP. Stagger two nearby mutants."
				else "Hold click, RT or PULSE to repeat. Double effect up close."
			tool.RequiresHandle = true
			tool.CanBeDropped = false
			tool.ManualActivationOnly = true
			tool:SetAttribute("Interval", cadence)
			if item then
				tool:SetAttribute("AmmoType", item.ammo)
				tool:SetAttribute("Reach", item.reach)
				tool:SetAttribute("Damage", item.damage)
				tool.ToolTip = string.format("%s  /  %d damage  /  %d studs  /  %.2fs",item.ammo,item.damage,item.reach,item.interval)
				store.skin(tool,item)
			else
				makeGear(tool, melee)
			end
			local channel = Instance.new("RemoteEvent")
			channel.Name = "Echo"
			channel.Parent = tool
			local function cast(aim)
				local now = os.clock()
				if now < ready or tool.Parent ~= char or alive(player) ~= char then
					return
				end
				ready = now + cadence
				if not melee then tool:SetAttribute("ShotTime", workspace:GetServerTimeNow()) end
				local target, distance, second
				if melee then
					target, second = sweep(enemies, char, aim or char.HumanoidRootPart.CFrame.LookVector)
					tool.Grip = CFrame.new(0.28, 0.08, 0.68) * CFrame.Angles(-0.25, 0.64, -0.16)
					game:GetService("TweenService"):Create(tool, TweenInfo.new(0.31), { Grip = CFrame.identity }):Play()
				else
					if item and not store.spend(player,item) then
						channel:FireClient(player,"Empty")
						return
					end
					target, distance = focus(enemies, char, aim, item and item.reach)
				end
				if not target then
					channel:FireClient(player, "Miss")
					return
				end
				local state = enemies[target]
				if melee then
					state.hp = math.max(0, state.hp - 3)
				elseif item then
					state.hp = math.max(0, state.hp - item.damage)
					if item.splash then
						local nearby = {}
						for other, unit in enemies do
							if other ~= target and unit.hp > 0 and (other.UpperTorso.Position-target.UpperTorso.Position).Magnitude <= item.splash and clear(char,other) then
								table.insert(nearby,other)
							end
						end
						for _,other in nearby do
							local unit = enemies[other]
							if unit then
								unit.hp = math.max(0,unit.hp - math.floor(item.damage/2))
								if unit.hp == 0 then
									unit.finisher = player
								end
								impact(other,unit,now,false,resolve)
							end
						end
					end
				elseif not Pulse.hit(state, now, distance, true, player) then
					channel:FireClient(player, "Miss")
					return
				elseif state.hp > 0 and boost and boost() then
					state.hp = math.max(0, state.hp - 1)
				end
				Pulse.exposed(state, now)
				-- Kill credit goes to the player whose hit took the last point.
				if state.hp == 0 then
					state.finisher = player
				end
				channel:FireClient(player, if state.hp == 0 then "Down" else "Hit", state.hp, if second then 2 else 1)
				impact(target, state, now, melee, resolve)
				if second and enemies[second] then
					local other = enemies[second]
					other.hp = math.max(0, other.hp - 1)
					if other.hp == 0 then
						other.finisher = player
					end
					impact(second, other, now, true, resolve)
				end
			end
			channel.OnServerEvent:Connect(function(sender, direction)
				if
					sender == player
					and typeof(direction) == "Vector3"
					and math.abs(direction.Magnitude - 1) < 0.001
				then
					cast(direction.Unit)
				end
			end)
			tool.Activated:Connect(function()
				cast(nil)
			end)
			tool.Parent = pack
		end
		issue(false)
		issue(true)
		if store then
			store.bind(player, issue)
		end
	end
	-- Character and Backpack may arrive in either order. A replacement bag
	-- needs fresh tools even when the character itself has not changed.
	local function observe(char)
		if player.Character == char and active ~= char then
			remove()
			active = char
			give(char, player:FindFirstChildOfClass("Backpack"))
		end
	end
	player.ChildAdded:Connect(function(child)
		if active and child:IsA("Backpack") and child == player:FindFirstChildOfClass("Backpack") then
			give(active, child)
		end
	end)
	player.CharacterRemoving:Connect(function(char)
		if active == char then
			active = nil
			remove()
		end
	end)
	player.CharacterAdded:Connect(observe)
	if player.Character then
		observe(player.Character)
	end
end
return Pulse
