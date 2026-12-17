local counter = {}
local function stock()
	return game:GetService("ServerStorage"):FindFirstChild("CounterStock")
end
local function robot(parent, pos, angle, id)
	local bank = stock()
	if not bank then
		return
	end
	local m = bank.Service:Clone()
	m.Name = "Service " .. id
	m.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	m.WorldPivot = CFrame.new()
	m:ScaleTo(1.25)
	m:PivotTo(CFrame.new(pos) * CFrame.Angles(0, math.rad(angle), 0))
	local appearance = Instance.new("Humanoid")
	appearance.RequiresNeck = false
	appearance.EvaluateStateMachine = false
	appearance.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	appearance.Parent = m
	m.Parent = parent
	local key = Instance.new("ProximityPrompt")
	key.Name = "ServiceDesk"
	key.ActionText = "Trade / Repair"
	key.ObjectText = "Wattz  " .. id
	key.KeyboardKeyCode = Enum.KeyCode.C
	key.GamepadKeyCode = Enum.KeyCode.ButtonY
	key.MaxActivationDistance = 9
	key.RequiresLineOfSight = false
	key.Parent = m.Torso
	key.Triggered:Connect(function(player)
		if counter.open then
			counter.open(player, key)
		end
	end)
end
function counter.dock(zone, site)
	local y = zone:GetAttribute("DeckY")
	if not y then
		return
	end
	for i, x in { 42, 51, 60, 83, 92, 111, 120, 129 } do
		robot(
			zone,
			Vector3.new(site.x + x, y, site.z - (if i % 3 == 0 then 24 else 20)),
			if i % 2 == 0 then 155 else 202,
			"D0" .. i
		)
	end
end
function counter.install(root, g, state, update, commerce)
	local bank = stock()
	if not bank then
		return
	end
	local rules = require(script.Parent.CounterRules)
	local event = Instance.new("RemoteEvent")
	event.Name = "ServiceCounter"
	local service = {}
	local profiles = {}
	local visits = setmetatable({}, { __mode = "k" })
	local players = game:GetService("Players")
	local function profile(player)
		local record = profiles[player.UserId]
		if not record then
			record = { bag = {}, bins = { Pistol = 0, Rifle = 0, Explosive = 0 } }
			profiles[player.UserId] = record
		end
		return record
	end
	local function count(record, kind)
		if kind == "Energy" then
			return commerce.energy()
		end
		return record.bins[kind]
	end
	local function setCount(player, record, kind, n)
		if kind == "Energy" then
			commerce.energy(n)
		else
			record.bins[kind] = n
			player:SetAttribute("Ammo" .. kind, n)
		end
	end
	local function near(p, key)
		local char = p.Character
		local h = char and char:FindFirstChildOfClass("Humanoid")
		return p.Parent == players
			and h
			and h.Health > 0
			and not h.Sit
			and key.Enabled
			and key:IsDescendantOf(root)
			and (char:GetPivot().Position - key.Parent.Position).Magnitude <= 11
	end
	local function show(p, text)
		local r = profile(p)
		local rows = {}
		for i, item in rules.items do
			local action, price = rules.quote(item, r.bag[item.key])
			rows[i] = {
				name = item.name,
				ammo = item.ammo,
				damage = item.damage,
				reach = item.reach,
				interval = item.interval,
				action = action,
				price = price,
				count = count(r, item.ammo),
				lot = rules.lots[item.ammo],
			}
		end
		event:FireClient(p, rows, state.scrap, text, visits[p].key.Parent.Position)
	end
	function counter.open(p, key)
		if not near(p, key) then
			return
		end
		visits[p] = { key = key, last = -1 }
		show(p, "Field finds cost less to repair. Purchases include ammo.")
	end
	event.OnServerEvent:Connect(function(p, i, action)
		local visit = visits[p]
		if not visit or type(i) ~= "number" or i % 1 ~= 0 or not rules.items[i] or type(action) ~= "string" then
			return
		end
		if os.clock() - visit.last < 0.35 or not near(p, visit.key) then
			return
		end
		visit.last = os.clock()
		local r, item = profile(p), rules.items[i]
		if not r.issue or not p:FindFirstChildOfClass("Backpack") then
			return
		end
		local n, msg = rules.trade(state, r.bag, item, action, count(r, item.ammo))
		if n then
			setCount(p, r, item.ammo, n)
			if action ~= "Restock" then
				r.issue(false, item)
			end
			update()
		end
		show(p, msg)
	end)
	players.PlayerRemoving:Connect(function(p)
		local r = profiles[p.UserId]
		if r and r.owner == p then
			r.issue = nil
			r.owner = nil
		end
		visits[p] = nil
	end)
	function service.find(p)
		local item = rules.find(profile(p).bag)
		if item then
			event:FireClient(p, nil, 0, "Found damaged " .. item.name .. "  /  Repair at a Wattz robot")
		end
	end
	function service.bind(p, issue)
		local r = profile(p)
		r.owner = p
		r.issue = issue
		for k, v in r.bins do
			p:SetAttribute("Ammo" .. k, v)
		end
		for _, item in rules.items do
			if r.bag[item.key] == "Ready" then
				issue(false, item)
			end
		end
	end
	function service.spend(p, item)
		local r = profile(p)
		local n = count(r, item.ammo)
		if n <= 0 or r.bag[item.key] ~= "Ready" then
			return false
		end
		setCount(p, r, item.ammo, n - 1)
		return true
	end
	-- Mechanic field patch. Lifts any empty-ish bin to a small floor, never past it.
	function service.refill(p, floor)
		local r = profile(p)
		for kind, n in r.bins do
			if n < floor then
				setCount(p, r, kind, floor)
			end
		end
	end
	function service.skin(tool, item)
		local m = bank[item.key]:Clone()
		m.WorldPivot = CFrame.new()
		m:ScaleTo(0.78)
		local handle = m.Handle
		for _, p in m:GetChildren() do
			p.Anchored = false
			p.Massless = true
			if p ~= handle then
				local joint = Instance.new("WeldConstraint")
				joint.Part0 = handle
				joint.Part1 = p
				joint.Parent = p
			end
			p.Parent = tool
		end
		m:Destroy()
		tool.Grip = CFrame.new(0, -0.18, 0.4) * handle.CFrame.Rotation:Inverse()
	end
	event.Parent = game:GetService("ReplicatedStorage")
	local pos = g.required(-11, 94)
	robot(root, pos, 0, "B01")
	return service
end
return counter
