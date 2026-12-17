-- One charter per server, one trade per player. No repeat grants on respawn.
local Founders = {}
local classes = { Scout = { 3, 0 }, Guard = { 0, 25 }, Mechanic = { 0, 0 } }
local groups = {
	Settlers = { 0, 0, 2 },
	Raiders = { 2, 0, 0 },
	Pilgrims = { 0, 15, 0 },
	Traders = { 1, 0, 1 },
	Soldiers = { 0, 8, 1 },
}
function Founders.new()
	local cohort, trades = nil, {}
	local function choose(id, trade, group)
		if trades[id] or not classes[trade] or not groups[group] then
			return
		end
		trades[id] = trade
		local grant = if cohort then 0 else groups[group][3]
		cohort = cohort or group
		return cohort, grant
	end
	local function stats(id)
		local role = classes[trades[id]]
		if not role then
			return
		end
		local team = groups[cohort]
		return role[1] + team[1], role[2] + team[2], if trades[id] == "Mechanic" then 1 else 0, trades[id]
	end
	return choose, stats
end
function Founders.install(root, players, state, grant, workshop, build)
	local choose, stats = Founders.new()
	local event = Instance.new("RemoteEvent")
	event.Name = "CrewCharter"
	local function dress(player, char)
		if not char then
			return
		end
		local speed, hp = stats(player.UserId)
		if not speed then
			return
		end
		local h = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 10)
		if not h or player.Character ~= char or h.Health <= 0 or h:GetAttribute("TradeApplied") then
			return
		end
		h:SetAttribute("TradeApplied", true)
		local ratio = h.Health / h.MaxHealth
		h.WalkSpeed += speed
		h.MaxHealth += hp
		h.Health = h.MaxHealth * ratio
	end
	local function join(player)
		player.CharacterAdded:Connect(function(char)
			dress(player, char)
		end)
		local _, _, _, trade = stats(player.UserId)
		if trade then
			player:SetAttribute("Trade", trade)
			task.spawn(dress, player, player.Character)
		end
	end
	players.PlayerAdded:Connect(join)
	for _, p in players:GetPlayers() do
		join(p)
	end
	local last = setmetatable({}, { __mode = "k" })
	event.OnServerEvent:Connect(function(player, action, a, b)
		if player.Parent ~= players then
			return
		end
		if action == "Join" then
			if type(a) ~= "string" or type(b) ~= "string" then
				return
			end
			local group, bonus = choose(player.UserId, a, b)
			if not group then
				return
			end
			root:SetAttribute("Charter", group)
			player:SetAttribute("Trade", a)
			if bonus > 0 and state.wave == 0 and state.barricades == 0 and state.scrap == 0 then
				grant(bonus)
			end
			task.spawn(dress, player, player.Character)
		elseif action == "Build" then
			local now = os.clock()
			if last[player] and now - last[player] < 0.35 then
				return
			end
			last[player] = now
			local char = player.Character
			local h = char and char:FindFirstChildOfClass("Humanoid")
			if not h or h.Health <= 0 or h.Sit or h.SeatPart or not workshop.Parent or not workshop.Enabled then
				return
			end
			if (char:GetPivot().Position - workshop.Parent.Position).Magnitude > workshop.MaxActivationDistance + 2 then
				return
			end
			if type(a) ~= "number" or a % 1 ~= 0 or a < 1 or a > 4 then
				return
			end
			event:FireClient(player, build(a, b))
		end
	end)
	local shared = game:GetService("ReplicatedStorage")
	local stock = game:GetService("ServerStorage"):FindFirstChild("RegisterStock")
	if stock then
		stock.Parent = shared
	end
	event.Parent = shared
	return function(player)
		local _, _, extra = stats(player.UserId)
		return extra or 0
	end
end
return Founders
