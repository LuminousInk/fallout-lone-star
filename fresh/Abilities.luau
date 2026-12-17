-- One active ability per trade. The server owns cooldowns, caps and effects;
-- the client only sends "Use". Roles stay optional and can change between waves.
local Abilities = {}
Abilities.roles = {
	Scout = { name = "Line Flare", cooldown = 22 },
	Guard = { name = "Iron Brace", cooldown = 24 },
	Mechanic = { name = "Hot Patch", cooldown = 26 },
}
Abilities.flare = { speed = 4, seconds = 5, mark = 6, radius = 45 }
Abilities.brace = { self = 30, mate = 15, mateRadius = 20, seconds = 6, radius = 9, slow = 0.4, slowSeconds = 2.5, push = 3 }
Abilities.patch = { hull = 8, range = 32, perWave = 2, bonus = 2, bonusSeconds = 20 }

-- Counters only. `clock` is injected so tests can step time.
function Abilities.core(clock)
	local ready, patches, bonus = {}, {}, {}
	local self = {}
	-- Returns ok, reason. Does not start the cooldown.
	function self.check(id, role, alive, seated)
		if not Abilities.roles[role] then
			return false, "No trade"
		elseif not alive then
			return false, "Down"
		elseif seated then
			return false, "Leave the seat first"
		elseif (ready[id] or 0) > clock() then
			return false, "Recharging"
		end
		return true
	end
	-- Starts the cooldown and returns the clock time it ends.
	function self.start(id, role)
		local at = clock() + Abilities.roles[role].cooldown
		ready[id] = at
		return at
	end
	function self.refund(id)
		ready[id] = nil
	end
	-- Grit refreshes to the larger offer. Four Guards never stack past 30.
	function self.grit(current, offered)
		return math.max(current or 0, offered)
	end
	-- Mechanic combat patches are capped per player and per wave number.
	function self.canPatch(id, wave)
		local row = patches[id]
		return not row or row.wave ~= wave or row.count < Abilities.patch.perWave
	end
	function self.patched(id, wave)
		local row = patches[id]
		if not row or row.wave ~= wave then
			row = { wave = wave, count = 0 }
			patches[id] = row
		end
		row.count += 1
	end
	function self.grantBonus(id)
		bonus[id] = clock() + Abilities.patch.bonusSeconds
	end
	-- One-shot extra scrap for the next claim inside the window.
	function self.takeBonus(id)
		local expires = bonus[id]
		bonus[id] = nil
		if expires and expires >= clock() then
			return Abilities.patch.bonus
		end
		return 0
	end
	-- Trades change only when no wave is running.
	function self.canSwitch(remaining)
		return remaining == 0
	end
	function self.leave(id)
		ready[id], patches[id], bonus[id] = nil, nil, nil
	end
	return self
end

local function alive(player)
	local char = player.Character
	local h = char and char:FindFirstChildOfClass("Humanoid")
	if h and h.Health > 0 and char:FindFirstChild("HumanoidRootPart") then
		return char, h
	end
	return nil, nil
end

-- deps: state, enemies, trade(player), depot (Vector3), update, store, target()
function Abilities.install(root, players, deps)
	local core = Abilities.core(os.clock)
	local event = Instance.new("RemoteEvent")
	event.Name = "RoleAbility"
	local state, enemies = deps.state, deps.enemies
	local function inside(origin, radius, fn)
		for bot, unit in enemies do
			local part = bot:FindFirstChild("UpperTorso")
			if part and unit.hp > 0 and (part.Position - origin).Magnitude <= radius then
				fn(bot, unit)
			end
		end
	end
	local function boost(h, amount, seconds, char)
		h.WalkSpeed += amount
		task.delay(seconds, function()
			if h.Parent == char then
				h.WalkSpeed -= amount
			end
		end)
	end
	local function flare(player, char, h)
		local rules = Abilities.flare
		boost(h, rules.speed, rules.seconds, char)
		local origin = char:GetPivot().Position
		local now = os.clock()
		inside(origin, rules.radius, function(_, unit)
			unit.exposed = now + rules.mark
		end)
		local point = deps.target()
		player:SetAttribute("FlarePoint", point)
		player:SetAttribute("FlareUntil", workspace:GetServerTimeNow() + rules.mark)
		return true
	end
	local function brace(player, char, h)
		local rules = Abilities.brace
		local origin = char:GetPivot().Position
		local until_ = workspace:GetServerTimeNow() + rules.seconds
		local function give(target, amount)
			local _, hum = alive(target)
			if not hum then
				return
			end
			local live = (hum:GetAttribute("GritUntil") or 0) > workspace:GetServerTimeNow()
			hum:SetAttribute("Grit", core.grit(if live then hum:GetAttribute("Grit") else 0, amount))
			hum:SetAttribute("GritUntil", until_)
		end
		give(player, rules.self)
		for _, other in players:GetPlayers() do
			local oc = alive(other)
			if other ~= player and oc and (oc:GetPivot().Position - origin).Magnitude <= rules.mateRadius then
				give(other, rules.mate)
			end
		end
		local now = os.clock()
		inside(origin, rules.radius, function(_, unit)
			unit.slow = now + rules.slowSeconds
			unit.distance += rules.push
		end)
		return true
	end
	local function patch(player, char)
		local rules = Abilities.patch
		local origin = char:GetPivot().Position
		if (origin - deps.depot).Magnitude <= rules.range then
			if state.hull >= 100 or state.hull <= 0 then
				return false, "Camp hull is sound"
			elseif not core.canPatch(player.UserId, state.wave) then
				return false, "Hull patches spent this wave"
			end
			core.patched(player.UserId, state.wave)
			state.hull = math.min(100, state.hull + rules.hull)
			deps.update()
			return true
		end
		if deps.store and deps.store.refill then
			deps.store.refill(player, 2)
		end
		core.grantBonus(player.UserId)
		player:SetAttribute("PatchBonusUntil", workspace:GetServerTimeNow() + rules.bonusSeconds)
		return true
	end
	event.OnServerEvent:Connect(function(player, action)
		if action ~= "Use" or player.Parent ~= players then
			return
		end
		-- No power works once the yard has fallen.
		if deps.over and deps.over() then
			event:FireClient(player, "Game over")
			return
		end
		local role = deps.trade(player)
		local char, h = alive(player)
		local ok, reason = core.check(player.UserId, role, char ~= nil, h ~= nil and (h.Sit or h.SeatPart ~= nil))
		if not ok then
			event:FireClient(player, reason)
			return
		end
		local done, why
		if role == "Scout" then
			done = flare(player, char, h)
		elseif role == "Guard" then
			done = brace(player, char, h)
		else
			done, why = patch(player, char)
		end
		if not done then
			event:FireClient(player, why or "Nothing to do")
			return
		end
		player:SetAttribute("AbilityReadyAt", workspace:GetServerTimeNow() + Abilities.roles[role].cooldown)
		core.start(player.UserId, role)
		event:FireClient(player, Abilities.roles[role].name)
	end)
	players.PlayerRemoving:Connect(function(player)
		core.leave(player.UserId)
	end)
	event.Parent = game:GetService("ReplicatedStorage")
	return { takeBonus = core.takeBonus, core = core }
end

return Abilities
