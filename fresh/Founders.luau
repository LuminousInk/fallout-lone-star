-- One charter per server, one trade per player. No repeat grants on respawn.
-- A trade may change only between waves at the workshop, never the group.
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
	local function choose(id, trade, group, swap)
		if not classes[trade] or not groups[group] then
			return
		end
		if trades[id] and (not swap or trades[id] == trade) then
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
	return choose, stats, function()
		return cohort
	end
end
function Founders.install(root, players, state, grant, workshop, build, onFound, closed)
	local choose, stats, founded = Founders.new()
	local Doctrine = require(script.Parent.Doctrine)
	root:SetAttribute("CampFounded", false)
	local event = Instance.new("RemoteEvent")
	event.Name = "CrewCharter"
	-- retrain swaps the previous trade's bonus for the new one on a living avatar.
	local function dress(player, char, retrain)
		if not char then
			return
		end
		local speed, hp = stats(player.UserId)
		if not speed then
			return
		end
		local h = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 10)
		if not h or player.Character ~= char or h.Health <= 0 then
			return
		end
		if h:GetAttribute("TradeApplied") and not retrain then
			return
		end
		local ratio = h.Health / h.MaxHealth
		h.WalkSpeed += speed - (h:GetAttribute("TradeSpeed") or 0)
		h.MaxHealth += hp - (h:GetAttribute("TradeHealth") or 0)
		h.Health = h.MaxHealth * ratio
		h:SetAttribute("TradeApplied", true)
		h:SetAttribute("TradeSpeed", speed)
		h:SetAttribute("TradeHealth", hp)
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
		-- A fallen yard takes no new trade, swap or build.
		if player.Parent ~= players or (closed and closed()) then
			return
		end
		if action == "Join" then
			if type(a) ~= "string" or type(b) ~= "string" then
				return
			end
			local first = founded() == nil
			local group, bonus = choose(player.UserId, a, b)
			if not group then
				return
			end
			-- The first valid packet founds the camp. Later packets keep only
			-- their own trade and the charter already on file.
			root:SetAttribute("Charter", group)
			root:SetAttribute("FoundingGroup", group)
			root:SetAttribute("CampFounded", true)
			player:SetAttribute("Trade", a)
			if first then
				require(script.Parent.Pacts).setCharter(Doctrine.effects(group))
			end
			if bonus > 0 and state.wave == 0 and state.barricades == 0 and state.scrap == 0 then
				grant(bonus)
			elseif first and onFound then
				onFound(group)
			end
			event:FireClient(player, if first then "Charter filed: " .. group else "Charter on file: " .. group)
			task.spawn(dress, player, player.Character)
		elseif action == "Role" then
			-- Between waves and at the workshop only. The group never changes.
			local now = os.clock()
			if last[player] and now - last[player] < 0.35 then
				return
			end
			last[player] = now
			local group = founded()
			local char = player.Character
			local h = char and char:FindFirstChildOfClass("Humanoid")
			if not group or type(a) ~= "string" or state.remaining > 0 or not h or h.Health <= 0 or h.Sit or h.SeatPart then
				return
			end
			if not workshop.Parent or (char:GetPivot().Position - workshop.Parent.Position).Magnitude > workshop.MaxActivationDistance + 2 then
				return
			end
			if choose(player.UserId, a, group, true) then
				player:SetAttribute("Trade", a)
				event:FireClient(player, "Trade changed: " .. a)
				task.spawn(dress, player, char, true)
			end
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
	local api = {
		group = founded,
		trade = function(player)
			local _, _, _, trade = stats(player.UserId)
			return trade
		end,
	}
	return function(player)
		local _, _, extra = stats(player.UserId)
		return extra or 0
	end,
		api
end
return Founders
