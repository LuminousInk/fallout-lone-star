-- Execute the shipping desk client with late replication and changing input devices.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local env = table.clone(rb)
local function signal()
	local s = {}
	function s:Connect(fn)
		self.fire = fn
		return {
			Disconnect = function()
				self.fire = nil
			end,
		}
	end
	s.Once = s.Connect
	return s
end
local nodes = {}
local previewIndex, previewMoving
local function create(kind)
	local item = {
		kind = kind,
		Activated = signal(),
		GetPropertyChangedSignal = signal,
		Destroying = signal(),
		Clone = table.clone,
	}
	function item:IsDescendantOf(parent)
		return self.Parent == parent
	end
	if kind == "BindableEvent" then
		function item:Fire(index, moving)
			assert(self.Name == "PreviewSite" and self.Parent.Name == "CampLedger", "wrong preview binding")
			previewIndex, previewMoving = index, moving
		end
	end
	table.insert(nodes, item)
	return item
end
local function contains(fragment)
	for _, node in nodes do
		if node.Text and string.find(node.Text, fragment, 1, true) then
			return node
		end
	end
	return nil
end
local function find(key)
	for _, item in nodes do
		if item.Name == key or item.Text == key then
			return item
		end
	end
	error("Missing " .. key)
end
local attrs, actions = {}, {}
local event = { OnClientEvent = signal(), AttributeChanged = signal() }
function event:GetAttribute(key)
	return attrs[key]
end
function event:FireServer(...)
	table.insert(actions, { ... })
end
local mode = "Keyboard"
local input = {
	InputBegan = signal(),
	LastInputTypeChanged = signal(),
	GetLastInputType = function()
		return { Name = mode }
	end,
	GetFocusedTextBox = function()
		return nil
	end,
}
local playerGui = {
	FindFirstChild = function(self, key)
		return self[key]
	end,
}
local services = {
	TextService = {
		-- Conservative synthetic font metrics to exercise multi-line wrapping.
		GetTextSize = function(_, value, size, _, bounds)
			local lines = 0
			for _, line in string.split(value, "\n") do
				lines += math.max(1, math.ceil(#line * size * 0.55 / bounds.X))
			end
			return rb.Vector2.new(bounds.X, lines * (size + 3))
		end,
	},
	GuiService = {},
	Players = { LocalPlayer = {
		WaitForChild = function()
			return playerGui
		end,
	} },
	ReplicatedStorage = {
		FindFirstChild = function(self, key)
			return self[key]
		end,
		WaitForChild = function()
			return event
		end,
	},
	UserInputService = input,
}
local timers, queue = {}, {}
env.Instance = { new = create }
env.game = {
	GetService = function(_, key)
		return services[key]
	end,
}
env.task = {
	delay = function(_, fn)
		table.insert(timers, fn)
	end,
	defer = function(fn)
		table.insert(queue, fn)
	end,
	wait = coroutine.yield,
}
local clock = 80
env.workspace = { GetServerTimeNow = function()
	return clock
end }
local client = coroutine.create(luau.load(fs.readFile("cab/Ledger.client.luau"), { environment = env }))
local function tick()
	local ok, err = coroutine.resume(client)
	assert(ok, tostring(err))
end
tick()
local panel, gui = find("Panel"), find("CampLedger")
panel.AbsoluteSize = rb.Vector2.new(308, 556)
local function update(changes)
	for key, value in changes do
		attrs[key] = value
		event.AttributeChanged.fire(key)
	end
	assert(#queue == 1, "refresh wasn't batched")
	table.remove(queue)()
end
local function press(key)
	input.InputBegan.fire({ KeyCode = key }, false)
end
press(rb.Enum.KeyCode.T)
assert(panel.Visible and find("WorkPage").Visible, "missing work tab")
update({ active = 3, onWatch = 1, stops = 2, savedHull = 12, recovery = 54, eta = 114, drivers = 1 })
find("Watch  /  2 stopped  /  12 hull saved")
find("Contract watch on duty")
find("Back in 54s  /  Reassign after recovery")
find("Drivers    1 / 4   /   On the road")
find("recover").Activated.fire()
assert(actions[1][1] == "recover", "treatment input")
update({ onWatch = 0, militia = 2, ammo = 0 })
find("Out of ammo  /  Refine scrap at the workshop")
update({ ammo = 4, turret = 1, escort = 1 })
find("2 militia  /  1 sentry  /  1 escort")
find("Assign one guard per fence for +2 hull each, up to four fences.")
update({ patchReady = 4 })
find("Once per siege / +4 hull in 5s after a breach leaves 50 hull or less. +2 per staffed fence.")
-- The post-win guard repair line appears once the server publishes it.
update({ guardRepair = 3 })
find("Once per siege / +4 hull in 5s after a breach leaves 50 hull or less. +2 per staffed fence.\nAfter each win every guard mends +3 hull.")
update({ guardRepair = 0 })
-- The dispatch crew bonus is described where drivers are posted.
update({ dispatchBonus = 20 })
find("Drivers past the first add +10% freight pay, up to +30%. Now +20%.")
update({ dispatchBonus = 0 })
update({ patchSeconds = 3 })
find("Repairing fences / +4 hull in 3s")
update({ patchSeconds = 0, patchReady = 0, patchHull = 4 })
find("Fence crew restored 4 hull. Repair used for this siege.")
update({ active = 0, repair = 7, arrivals = 3, patchReady = 2 })
find("Once per siege / +2 hull in 5s after a breach leaves 50 hull or less. +2 per staffed fence.")
find("+7 hull repaired  /  +3 residents")
find("Trade").Activated.fire()
update({ support = 1 })
find("Support ready")
find("Ore").Activated.fire()
assert(not find("Send caravan").AutoButtonColor, "unquoted freight enabled")
find("Send caravan").Activated.fire()
assert(#actions == 1, "missing freight revision")
update({ freightRevision = 7 })
attrs.freightRevision = 8
event.AttributeChanged.fire("freightRevision")
find("Send caravan").Activated.fire()
assert(#actions == 1, "submitted stale ore quote")
table.remove(queue)()
find("Send caravan").Activated.fire()
assert(actions[2][1] == "oreRun" and actions[2][2] == 1 and actions[2][3] == 8, "buyer, cargo or quote changed")
do
	update({ freight = 1, eta = 0, trip = 0, truck = 2, cargo = 3, payout = 13 })
	update({ freight = 1, eta = 105, trip = 105, truck = 0, cargo = 3, payout = 13 })
	find("Last Exit Market / Ore / 13 caps locked")
	local outbound = find("Outbound / Buyer in 53s / Paid at Strawn in 105s")
	local sell, unload = find("Sell from pickup"), find("Unload at Strawn")
	assert(outbound.Parent.Visible and not sell.Parent.Visible, "automatic manifest")
	for _, button in { sell, unload, find("Send caravan"), find("Load pickup") } do
		button.Activated.fire()
	end
	assert(#actions == 2, "duplicate or manual request in transit")
	update({ escortSeconds = 26 })
	assert(not outbound.Text:find("Escort"), "marker missing")
	update({ escortPoint = rb.Vector3.new(-52.7, 0, 113.2) })
	find("Last Exit Market / Ore / 13 caps locked")
	assert(outbound.Text:find("Escort [M] / E -53 N -113 in 26s / +2 Caps shared", 1, true), "escort quote")
	update({ escortReward = 1 })
	assert(outbound.Text:find("+1 Cap shared", 1, true), "partial escort quote")
	update({ escortReward = 0 })
	assert(outbound.Text:find("Spend Caps"), "full wallet")
	update({ escortSeconds = 0, escortReward = 2 })
	update({ eta = 53 })
	find("Outbound / Buyer in 1s / Paid at Strawn in 53s")
	update({ eta = 52 })
	find("Returning / Paid at Strawn in 52s")
	update({ escortPoint = rb.Vector3.new(40, 0, -28), escortSeconds = 9 })
	assert(outbound.Text:find("Returning") and outbound.Text:find("E 40 N 28 in 9s", 1, true), "return checkpoint")
	attrs.escortPoint, attrs.escortSeconds = nil, nil
	update({ eta = 43 })
	find("Returning / Paid at Strawn in 43s")
	assert(#actions == 2, "escort display issued a request")
	update({ eta = 0, trip = 0, truck = 2 })
	assert(sell.Parent.Visible and not outbound.Parent.Visible, "manual manifest")
	sell.Activated.fire()
	assert(#actions == 2, "unknown load sent")
	update({ manifestRevision = 33, loadedPoint = rb.Vector3.new(-38.3, 6, 10.8), recallSeconds = 32 })
	assert(contains("Driver needed / Recall in 32s if clear\nPickup GPS [M] / E -38 N -11"), "stranded truck")
	attrs.manifestRevision = 34
	event.AttributeChanged.fire("manifestRevision")
	unload.Activated.fire()
	assert(#actions == 2, "stale unload")
	update({ loadedDriver = "Bea", freightRevision = 9 })
	assert(contains("Driver / Bea"), "replacement driver")
	for _, button in { sell, unload } do
		button.Activated.fire()
		local sent = table.remove(actions)
		assert(sent[1] == (if button == sell then "sell" else "cancel") and sent[3] == 34, "wrong load identity")
	end
	attrs.loadedDriver, attrs.recallSeconds, attrs.loadedPoint = nil, nil, nil
	attrs.freightRevision = 8
	update({ freight = 0, truck = 0, cargo = 0, payout = 0, eta = 114 })
	assert(not sell.Parent.Visible and outbound.Parent.Visible, "stale manual controls")
end
find("Allies").Activated.fire()
local pacts = require("../fresh/Pacts")
local function preview(order)
	local data = { allies = order, day = 4, xp = 7, cleared = 127 }
	for i in pacts.list do
		attrs["crewName" .. i] = pacts.list[i].stat .. "   " .. pacts.list[i].name
		local reason, note = pacts.preview(order, i)
		attrs["pactBlock" .. i] = reason
		attrs["pactNote" .. i] = note
	end
	update(data)
end
preview(0)
find("S   Apron Hands Local 9 / 312th Hellfighters")
find(
	"Wattz · +1 robot, +10% sales, +10% defense\nLocks out Apron Hands Local 9 · Sign Sinkhole later for +50% water sales"
)
find("Sinkhole · +2 arrivals, +25% sales, +8% defense\nLocks out Wattz Winders")
preview(7)
find("Locked by Wet Line").Activated.fire()
assert(#actions == 2, "locked pact sent")
preview(425)
local base = "Sinkhole · +2 arrivals, +25% sales, +8% defense"
local pair = "With Wattz Winders / +50% water sales\nWith Wire Law / daily jackpot"
local impact = "Last Exit / +1 Cap per purchase\n-1 hull per win"
local details = find(base .. "\nLast ally slot · Water buyout · +50% water sales")
local initialHeight = details.Size.Y.Offset
update({ pactPairs7 = pair, pactImpact7 = impact })
find(base .. "\n" .. pair .. "\nLast ally slot\n" .. impact)
assert(details.Size.Y.Offset > initialHeight, "pact costs did not expand the row")
preview(4257)
find(base .. "\n" .. pair)
preview(7)
update({ pactImpact4 = impact, pactPairs4 = pair })
find("Wattz · +1 robot, +10% sales, +10% defense")
update({ pactPairs4 = "", pactImpact4 = "", pactPairs7 = "", pactImpact7 = "" })
preview(4)
find("Sinkhole · +2 arrivals, +25% sales, +8% defense\nWater buyout · +50% water sales")
find("Propose · Water buyout").Activated.fire()
assert(actions[3][1] == "propose" and actions[3][2] == 7, "water buyout")
update({ ballot = 7, needed = 3, votes = 2 })
find("Trade").Activated.fire()
find("Allies").Activated.fire()
local list = find("AlliesPage")
assert(list.CanvasPosition.Y == details.Parent.Position.Y.Offset and list.CanvasPosition.Y > 0, "pending pact focus")
list.CanvasPosition = rb.Vector2.new(0, 21)
update({ ballotSeconds = 48 })
assert(list.CanvasPosition.Y == 21 and #actions == 3, "timer hijacked scroll or voted")
find("Vote yes   ·   2 / 3 · 48s")
do
	local original = panel.AbsoluteSize
	panel.AbsoluteSize = rb.Vector2.new(308, 264)
	input.TouchEnabled = true
	update({ pactPairs7 = pair, pactImpact7 = impact })
	find("Trade").Activated.fire()
	find("Allies").Activated.fire()
	local ballot = contains("Vote yes")
	local row = ballot.Parent
	local viewport = panel.AbsoluteSize.Y + list.Size.Y.Offset
	local top = row.Position.Y.Offset + ballot.Position.Y.Offset - list.CanvasPosition.Y
	assert(row.Size.Y.Offset > viewport and top >= 0 and top + ballot.Size.Y.Offset <= viewport, "vote off screen")
	assert(ballot.Text:find("Sinkhole") and ballot.Size.Y.Offset >= 48, "missing compact vote identity or tap area")
	list.CanvasPosition = rb.Vector2.new(0, 27)
	update({ ballotSeconds = 47 })
	assert(list.CanvasPosition.Y == 27 and #actions == 3, "compact countdown stole scroll or voted")
	panel.AbsoluteSize = original
	input.TouchEnabled = false
	update({ pactPairs7 = "", pactImpact7 = "" })
end
update({ ballotSeconds = 0 })
find("Vote yes   ·   2 / 3").Activated.fire()
assert(actions[4][1] == "vote" and actions[4][2] == 7, "pact vote")
find("Trade").Activated.fire()
update({ market = 1, place1 = "Last Exit", safety1 = 3, jackpot1 = true, buyout = true })
find("Last Exit  ·  Safety 3/4 · Jackpot +50%")
find("No visiting buyer")
update({ visitor = 6, orderHub = 1, orderCargo = 1, orderPremium = 3 })
find(attrs.crewName6 .. " / Goods to Last Exit Market / +3 caps")
update({ nextVisitor = 6, nextOrderCargo = 1, nextOrderHub = 1, nextOrderPremium = 3 })
assert(contains("Same order expected tomorrow"), "repeating buyer hidden")
update({ nextVisitor = 4, nextOrderCargo = 3, nextOrderHub = 2, nextOrderPremium = 5 })
assert(contains("Expected tomorrow / " .. attrs.crewName4 .. " / Ore to Wattz Outlet / +5 caps"), "next order missing")
update({ nextVisitor = 0, nextOrderCargo = 0, nextOrderHub = 0, nextOrderPremium = 0 })
find("Last Exit  ·  Safety 3/4 · Jackpot +50%")
find("Goods").Activated.fire()
find("Last Exit  ·  Safety 3/4 · Jackpot +50% / Includes +3 caps")
update({ visitor = 0, orderHub = 0, orderPremium = 0, dustHub = 1, delay1 = 20, safety1 = 1, jackpot1 = false })
find("Last Exit  ·  Safety 1/4 · Dust +20s by caravan. Drive or reach safety 2.")
update({ jackpotHub = 1, nextJackpotHub = 2 })
local jackpotCard = find("Jackpot   /   Last Exit Market pending").Parent
assert(jackpotCard.Visible and contains("Reach safety 3 for +50% today. Assign drivers in Work."), "missing jackpot advice")
assert(contains("Tomorrow if the same markets stay open · Wattz Outlet"), "missing conditional forecast")
update({ delay1 = 0, safety1 = 2 })
find("Last Exit  ·  Safety 2/4 · Dust · Escort clears delay")
update({ dustHub = 0, safety1 = 3, jackpot1 = true })
find("Jackpot   /   Last Exit Market +50%")
find("Tomorrow if the same markets stay open · Wattz Outlet")
update({ jackpotHub = 0, nextJackpotHub = 0 })
assert(not jackpotCard.Visible, "removed pact still projected jackpot")
find("Water").Activated.fire()
find("Water buyout · +50% in quotes · 1 scrap per drum")
find("Work").Activated.fire()
update({ active = 3, goods = 1, overdrive = true })
find("Spend 1 good · 3 gate pulses").Activated.fire()
assert(actions[5][1] == "overdrive" and actions[5][2] == nil, "overdrive payload")
update({ fueled = true, charges = 2, ammo = 0 })
find("Gate overdrive · 2 pulses left").Activated.fire()
assert(#actions == 5, "double overdrive input")
update({
	active = 0,
	population = 4,
	workers = 1,
	militia = 1,
	drivers = 1,
	injured = 1,
	robots = 2,
	shiftCost = 4,
	shiftYield = 3,
	shiftTime = 10,
	ammo = 997,
	eta = 0,
})
find("4 scrap  →  +3 goods  /  +2 ammo  ·  10s")
find("Release or recruit").Activated.fire()
assert(#actions == 5, "overbooking sent to server")
update({ injured = 0 })
find("Assign  +").Activated.fire()
assert(actions[6][1] == "workers" and actions[6][2] == 1, "wrong worker assignment")
find("Refine  ·  2/3 hands").Activated.fire()
assert(actions[7][1] == "refine" and actions[7][2] == 2, "single batch missing displayed hand limit")
update({ shift = 7, batch = 3, shiftCost = 0, shiftStage = "Sorting", shiftHands = 3 })
local receipt = find("Sorting · 3 hands  →  +3 goods  /  +2 ammo")
update({ shiftAssist = "Sorting" })
assert(not receipt.Text:find("Help at"), "assist without coordinates")
update({ shiftAssistPoint = rb.Vector3.new(-37.8, 1, 83.3) })
find("Sorting · 3 hands  →  +3 goods  /  +2 ammo\nHelp at E -38 N -83 to speed up this stage.")
find("Release · Pause line")
update({ shiftPause = "Need 1 more hand" })
find("Sorting paused · Need 1 more hand")
find("Paused · 7s").Activated.fire()
update({ shiftPause = false })
find("Working · 7s").Activated.fire()
update({ shift = 0, batch = 0, shiftBlock = "Bring 2 scrap to start" })
find("Bring 2 scrap to start")
find("Refine  ·  0/3 hands").Activated.fire()
assert(#actions == 7, "locked shift actions sent")
find("Trade").Activated.fire()
update({ caps = 5, medkits = 8, support = 0, reactor = 1 })
local priceButton = find("Engine · 24 caps\nNeed 19 more")
local narrowHeight = priceButton.Size.Y.Offset
assert(narrowHeight > 40 and priceButton.TextSize == 15, "narrow price clipped or shrunk")
assert(priceButton.Position.Y.Offset + narrowHeight <= priceButton.Parent.Size.Y.Offset, "price overlaps next row")
panel.AbsoluteSize = rb.Vector2.new(562, 612)
update({ caps = 5 })
assert(priceButton.Size.Y.Offset < narrowHeight, "wide desk kept narrow wrapping")
priceButton.Activated.fire()
find("Pulse · 24 caps\nNeed 19 more").Activated.fire()
find("Medkit · 6 caps\nNeed 1 more").Activated.fire()
find("Turret · Owned").Activated.fire()
find("Reactor · Owned").Activated.fire()
assert(#actions == 7, "unavailable purchases sent")
update({ caps = 24 })
find("Engine · 24 caps").Activated.fire()
assert(actions[8][1] == "engine" and actions[8][2] == nil, "engine payload")
update({ engine = 1, caps = 6 })
find("Engine · Fitted").Activated.fire()
find("Medkit · 6 caps").Activated.fire()
assert(actions[9][1] == "medkits" and actions[9][2] == nil, "medkit payload")
update({ medkits = 9, active = 2, onWatch = 1, caps = 24 })
find("Medkits · Full 9/9").Activated.fire()
find("Support on duty").Activated.fire()
find("Pulse · 24 caps").Activated.fire()
assert(#actions == 10 and actions[10][1] == "pulse" and actions[10][2] == nil, "stock or pulse payload")
find("Work").Activated.fire()
update({ goods = 0, ammo = 3, ammoPerGood = 6 })
find("Need 1 good for 6 ammo").Activated.fire()
update({ goods = 1, ammo = 994 })
find("No room for pack").Activated.fire()
assert(#actions == 10, "conversion sent without stock or capacity")
update({ ammo = 993 })
find("1 good  →  6 ammo").Activated.fire()
assert(#actions == 11 and actions[11][1] == "munitions" and actions[11][2] == nil, "conversion payload")
update({
	active = 0,
	population = 3,
	housing = 6,
	water = 3,
	injured = 0,
	workers = 1,
	drivers = 1,
	militia = 1,
	robots = 0,
	turret = 0,
	onWatch = 0,
	escort = 0,
	shiftYield = 1,
	shiftCost = 2,
	releaseYield = 0,
})
find("Residents 3/3  ·  6 beds  ·  3 water")
find("Need water").Activated.fire()
find("Release · Stop workshop")
find("Release · Stop watch")
find("Release · Stop caravans")
update({
	water = 6,
	population = 5,
	workers = 2,
	injured = 1,
	turret = 1,
	shiftCost = 4,
	shiftYield = 3,
	releaseYield = 1,
	ammo = 995,
})
find("Residents 5/6  ·  6 beds  ·  6 water")
find("0 unassigned  ·  1 injured  ·  Costs in scrap")
find("Release · −1 guard")
find("Release · −2 goods, −1 ammo")
update({ releaseYield = 3 })
find("Release · Same batch").Activated.fire()
assert(#actions == 12 and actions[12][1] == "workers" and actions[12][2] == -1, "release preview changed request")
update({ shift = 0, shiftCost = 4 })
find("3 batches · ≤12 scrap").Activated.fire()
assert(actions[13][1] == "queue3" and actions[13][2] == 2, "wrong order ceiling")
update({ shift = 5, shiftCost = 0, shiftQueued = 2, shiftLimit = 4, shiftStage = "Processing" })
assert(not receipt.Text:find("Help at"), "previous station advertised after stage transition")
update({ shiftAssistPoint = rb.Vector3.new(13.7, 1, -20.5), shiftAssist = "Processing" })
assert(receipt.Text:find("Help at E 14 N 21"), "processing station missing")
find("2 queued · up to 4 scrap each on start")
local cancelRepeats = find("Cancel repeats")
attrs.shift, attrs.shiftQueued, attrs.shiftCost = 0, 0, 4
event.AttributeChanged.fire("shift")
cancelRepeats.Activated.fire()
assert(#actions == 13, "stale cancel started a paid batch")
table.remove(queue)()
local refine = find("Refine  ·  2/2 hands")
attrs.workers, attrs.shiftCost = 3, 6
event.AttributeChanged.fire("shiftCost")
refine.Activated.fire()
assert(#actions == 13, "stale single batch accepted a higher price")
table.remove(queue)()
update({ workers = 2, shift = 5, shiftQueued = 2, shiftCost = 0 })
find("Cancel repeats").Activated.fire()
assert(actions[14][1] == "stopQueue" and actions[14][2] == nil, "missing cancel")
update({
	shiftQueued = 0,
	shiftStage = "Packing",
	shiftAssist = "Packing",
	shiftAssistPoint = rb.Vector3.new(-34, 2, 80),
})
assert(receipt.Text:find("Help at E %-34 N %-80"), "packing station missing")
attrs.shiftAssist = nil
update({ shift = 1 })
assert(not receipt.Text:find("Help at"), "spent assistance still listed")
find("Batch paid").Activated.fire()
assert(#actions == 14, "already canceled")
find("Allies").Activated.fire()
update({ cleared = 1, active = 0, goods = 1, hull = 96, trust1 = 2, feud1 = false })
find("1 good for +1 trust").Activated.fire()
find("2 trust for +4 hull").Activated.fire()
assert(actions[15][1] == "sendAid" and actions[15][2] == 1, "send to Webb")
assert(actions[16][1] == "callAid" and actions[16][2] == 1, "request from Webb")
assert(actions[16][3] == attrs.freightRevision and actions[16][4] == 96, "missing relief quote")
attrs.hull = 99
find("2 trust for +4 hull").Activated.fire()
assert(#actions == 16, "stale repair spent trust")
attrs.hull = 96
update({ trust1 = 3, trustMarket1 = 4, soleSponsor4 = 1, goodsDiscount4 = 1 })
assert(contains("Dead Letter Exchange / Calling for repairs ends"), "missing repair price warning")
update({ soleSponsor4 = 0 })
assert(contains("Another crew can keep the discount"), "wrong shared sponsor warning")
update({ trust1 = 2, goodsDiscount4 = 0, feud1 = true })
find("Rival pact").Activated.fire()
assert(#actions == 16, "rival aid was enabled")
playerGui.Checkpoints = {
	Enabled = true,
	IsA = function()
		return true
	end,
}
tick()
assert(not panel.Visible and not find("Open").Visible, "desk covered checkpoint")
playerGui.Checkpoints = nil
mode = "Gamepad1"
input.LastInputTypeChanged.fire()
press(rb.Enum.KeyCode.DPadUp)
assert(panel.Visible and services.GuiService.SelectedObject == find("Allies"), "gamepad focus")
press(rb.Enum.KeyCode.ButtonB)
assert(not panel.Visible and services.GuiService.SelectedObject == nil, "gamepad close")
event.OnClientEvent.fire("first")
event.OnClientEvent.fire("second")
timers[1]()
assert(find("Notice").Visible and find("Notice").Text == "second", "expired notice hid result")
timers[2]()
assert(not find("Notice").Visible, "notice did not expire")
event.OnClientEvent.fire("", true, 1)
assert(panel.Visible and find("WorkPage").Visible and find("WorkPage").CanvasPosition.Y > 0, "treatment focus")
assert(services.GuiService.SelectedObject == find("recover"), "treatment controller focus")
update({ visitor = 6, orderHub = 1, orderCargo = 3, orderPremium = 5 })
event.OnClientEvent.fire("", true, 2, 6)
assert(find("TradePage").CanvasPosition.Y > 0 and services.GuiService.SelectedObject == find("Ore"), "buyer focus")
assert(#actions == 16, "buyer auto-booked cargo")
find("Water").Activated.fire()
event.OnClientEvent.fire("", true, 2, 5)
assert(find("TradePage").CanvasPosition.Y == 0 and services.GuiService.SelectedObject == find("Trade"), "stale buyer")
update({ visitor = 0, orderHub = 0, orderCargo = 0, orderPremium = 0 })
event.OnClientEvent.fire("Garage", true, 2)
assert(
	panel.Visible and find("TradePage").Visible and services.GuiService.SelectedObject == find("Trade"),
	"garage focus"
)
update({ engine = 0, freight = 0, active = 0, caps = 24, goods = 2 })
assert(contains("Hauler for 24 caps") and contains("less roll, tighter turns on slopes"), "fleet advice")
assert(#actions == 16 and find("TradePage").CanvasPosition.Y == 0, "garage focus bought or scrolled")
find("Hauler · 24 caps").Activated.fire()
assert(actions[17][1] == "fitKit" and actions[17][2] == 2, "hauler install")
update({ engine = 2, goods = 1, caps = 5 })
find("Fleet · Hauler fitted")
assert(contains("Refine 1 more good") and contains("+12% caravan speed"), "short haul advice")
find("Goods").Activated.fire()
find("Need 2 goods").Activated.fire()
find("Suspension · 6 caps\nNeed 1 more").Activated.fire()
assert(#actions == 17, "short goods or caps")
find("Water").Activated.fire()
attrs.freightRevision = 9
event.AttributeChanged.fire("freightRevision")
find("Load pickup").Activated.fire()
assert(#actions == 17, "loaded stale water quote")
table.remove(queue)()
find("Load pickup").Activated.fire()
assert(actions[18][1] == "waterLoad" and actions[18][3] == 9, "hauler blocked water")
find("Goods").Activated.fire()
update({ goods = 2, caps = 6 })
assert(contains("Hauler fitted · Load 2 goods"), "ready load advice")
find("Load 2 goods").Activated.fire()
assert(actions[19][1] == "load" and actions[19][2] == 1 and actions[19][3] == 9, "hauler payload")
update({ freight = 1 })
find("Suspension · 6 caps\nLocked").Activated.fire()
assert(contains("Current payout is locked"), "freight lock advice")
update({ freight = 0, active = 3 })
find("Engine · 6 caps\nLocked").Activated.fire()
assert(contains("Garage reopens after the siege"), "siege lock advice")
assert(#actions == 19, "swap during delivery or siege")
update({ active = 0 })
find("Suspension · 6 caps").Activated.fire()
assert(actions[20][1] == "fitKit" and actions[20][2] == 3, "suspension swap")
update({ engine = 3 })
find("Engine · 6 caps").Activated.fire()
assert(actions[21][1] == "fitKit" and actions[21][2] == 1, "speed swap")
update({
	medStock = 0,
	watchStock = 0,
	medkits = 0,
	support = 0,
	onWatch = 0,
	caps = 24,
	engine = 0,
	reactor = 0,
	market = 1,
	goodsLabel1 = "Travel pack",
	goodsPrice1 = 9,
	goodsLeft1 = 2,
	goodsLabel2 = "Local parts",
	goodsPrice2 = 8,
	goodsLeft2 = 0,
})
find("Medkit · Sold out").Activated.fire()
find("Support · Sold out").Activated.fire()
assert(#actions == 21, "sold out purchases sent")
assert(contains("0/2 medkits · 0/1 support") and contains("Any delivery adds one medkit"), "camp restock")
assert(
	contains("Travel pack · 9 caps · 2/2 · 15 caps left · 9 short of fleet kit · 33 short of reactor"),
	"comparison"
)
assert(not contains("Local parts"), "locked counter advertised")
update({ goodsPrice1 = 8, goodsDiscount1 = 1, goodsSponsor1 = "Comanches", goodsDiscount2 = 2 })
assert(contains("Comanches trust discount included · 1 cap off"), "missing discount source")
assert(contains("Travel pack · 8 caps · 2/2 · 16 caps left"), "charged discount twice in preview")
assert(not contains("2 caps off"), "locked counter discount advertised")
update({ goodsPrice1 = 9, goodsDiscount1 = 0 })
assert(not contains("trust discount") and contains("9 caps · 2/2 · 15 caps left"), "stale discount")
update({ market = 3, medStock = 1 })
assert(contains("Trust discount included · 2 caps off"), "missing discount without sponsor")
assert(contains("Local parts · 8 caps · Sold out") and contains("Deliver here to restock"), "regional restock")
assert(contains("Medkit · 18 caps left") and not contains("Support · 9 caps left"), "medkit only")
find("Medkit · 6 caps").Activated.fire()
update({ watchStock = 1, medStock = 2, engine = 1, reactor = 1, goodsLeft2 = 1 })
assert(contains("Local parts · 8 caps · 1/2") and not contains("short of reactor"), "reactor owned")
assert(contains("Support · 9 caps left · fleet swap covered"), "swap comparison")
find("Support · 15 caps").Activated.fire()
assert(actions[22][1] == "medkits" and actions[23][1] == "support", "restocked purchase")
local selected
playerGui.CountyMap = {
	FindFirstChild = function(_, name)
		assert(name == "CounterRoute", "missing navigation binding")
		return {
			Fire = function(_, id)
				selected = id
			end,
		}
	end,
}
find("Shop GPS").Activated.fire()
assert(selected == 1 and not panel.Visible and #actions == 23, "local shop navigation")
playerGui.CountyMap = nil
press(rb.Enum.KeyCode.T)
find("Work").Activated.fire()
local cf, size = rb.CFrame.new(10, 3, -4), rb.Vector3.new(9, 8, 7)
update({
	plot1 = cf,
	size1 = size,
	plot3 = cf,
	size3 = size,
	plot6 = cf,
	size6 = size,
	water = 3,
	housing = 3,
	scrap = 3,
	active = 0,
})
find("Cabin sites · 4").Activated.fire()
assert(previewIndex == 1 and #actions == 23, "preview billed")
find("Need 1 more scrap").Activated.fire()
find("Next site").Activated.fire()
find("Unsupported").Activated.fire()
assert(previewIndex == 2 and #actions == 23, "unsupported site booked")
find("Next site").Activated.fire()
update({ scrap = 4 })
find("Build · 4 scrap").Activated.fire()
assert(not previewIndex and actions[24][1] == "housing" and actions[24][2] == 3, "cabin build")
find("Tank sites · 3").Activated.fire()
find("Build · 3 scrap").Activated.fire()
assert(not previewIndex and actions[25][1] == "water" and actions[25][2] == 6, "tank build")
update({ occupied1 = true, occupied3 = true, scrap = 0, housing = 12 })
find("Cabin sites · 4").Activated.fire()
find("Move from here").Activated.fire()
find("Next site").Activated.fire()
find("Occupied").Activated.fire()
assert(#actions == 25 and previewIndex == 3 and previewMoving, "occupied move")
update({ occupied3 = false, active = 2 })
find("Finish siege").Activated.fire()
update({ active = 0 })
find("Move here · Free").Activated.fire()
assert(not previewIndex and actions[26][1] == "moveSite" and actions[26][2] == 19, "move encoding")
find("Tank sites · 3").Activated.fire()
find("Previous").Activated.fire()
assert(previewIndex == 10, "tank wrapped into cabins")
find("Trade").Activated.fire()
assert(not previewIndex, "stale tab preview")
find("Work").Activated.fire()
find("Tank sites · 3").Activated.fire()
press(rb.Enum.KeyCode.ButtonB)
assert(not previewIndex and #actions == 26, "close preview")
press(rb.Enum.KeyCode.T)
update({ locker = 0, reserve = 0, scrap = 3, plot11 = cf, size11 = size, plot13 = cf, size13 = size })
find("Deposit").Activated.fire()
find("Locker sites · 3").Activated.fire()
find("Previous").Activated.fire()
assert(previewIndex == 13 and #actions == 26, "locker range or unbuilt reserve")
find("Build · 3 scrap").Activated.fire()
assert(not previewIndex and actions[27][1] == "locker" and actions[27][2] == 13, "locker build")
update({ locker = 13, scrap = 6 })
find("Locker site").Activated.fire()
find("Next site").Activated.fire()
find("One locker only").Activated.fire()
find("Previous").Activated.fire()
find("Move from here").Activated.fire()
find("Move here · Free").Activated.fire()
assert(actions[28][1] == "moveSite" and actions[28][2] == 13 * 16 + 11, "locker move")
update({ locker = 11, active = 2 })
find("Withdraw").Activated.fire()
find("Deposit 5").Activated.fire()
update({ reserve = 28 })
find("Shared locker · Site 11 · 28/30 scrap")
find("Deposit 2").Activated.fire()
update({ reserve = 30 })
find("Deposit").Activated.fire()
find("Withdraw 5").Activated.fire()
update({ reserve = 1 })
find("Withdraw 1").Activated.fire()
assert(
	#actions == 32
		and actions[29][1] == "deposit"
		and actions[30][1] == "deposit"
		and actions[31][1] == "withdraw"
		and actions[32][1] == "withdraw",
	"reserve transfer during siege"
)
for i = 29, 32 do
	assert(actions[i][2] == nil, "client provided a transfer amount")
end
find("Allies").Activated.fire()
update({ cleared = 3, active = 0, dressingPlan = 0, dressingVote = 0, dressingVotes = 0, needed = 2 })
local camp, ward = find("Camp · 45s"), find("Ward · 1/win")
assert(not camp.Parent.Visible, "decision before Mercy Run")
camp.Activated.fire()
assert(#actions == 32, "premature vote")
update({ cleared = 4 })
find("Mercy Run · Undecided · 0/2 votes")
assert(camp.Parent.Visible and camp.AutoButtonColor and ward.AutoButtonColor, "missing choices")
camp.Activated.fire()
update({ dressingVote = 1, dressingVotes = 1 })
find("Mercy Run · Camp · 1/2 votes")
assert(camp.AutoButtonColor and ward.AutoButtonColor, "cannot change vote")
update({ dressingVote = 0 })
find("Mercy Run · Tied 1–1 · 2 needed")
update({ dressingVotes = 2, needed = 3 })
find("Mercy Run · Tied 2–2 · 3 needed")
assert(camp.AutoButtonColor and ward.AutoButtonColor, "tie blocked vote changes")
ward.Activated.fire()
update({ dressingVote = 2, dressingVotes = 1, needed = 2 })
find("Mercy Run · Ward · 1/2 votes")
assert(
	actions[33][1] == "dressings" and actions[33][2] == 1 and actions[34][1] == "dressings" and actions[34][2] == 2,
	"dressing vote indices"
)
update({ dressingPlan = 2 })
assert(not ward.Parent.Visible and find("Mercy Run · Dressings committed").Parent.Visible, "ward vote still open")
find("San Saba ward · One injured resident returns after each win")
ward.Activated.fire()
assert(#actions == 34, "reopened decision")
update({ dressingPlan = 1, recovery = 34 })
find("Strawn camp · Recovery takes 45s instead of 75s")
find("Work").Activated.fire()
find("Back in 34s  /  Reassign after recovery\nStrawn camp · Recovery takes 45s instead of 75s")
find("Allies").Activated.fire()
local repair, priority = find("Repair line · −2s"), find("Priority freight · +8")
assert(not repair.Parent.Visible, "Back Order unlocked by Mercy Run")
update({ cleared = 12, wattzPlan = 0, wattzVote = 0, wattzVotes = 0, needed = 2 })
find("Back Order · Undecided · 0/2 votes")
repair.Activated.fire()
update({ wattzVote = 1, wattzVotes = 1 })
find("Back Order · Line · 1/2 votes")
update({ wattzVote = 0 })
find("Back Order · Tied 1–1 · 2 needed")
assert(priority.AutoButtonColor and repair.AutoButtonColor, "Wattz tie locked")
priority.Activated.fire()
assert(
	actions[35][1] == "wattzPlan" and actions[35][2] == 1 and actions[36][1] == "wattzPlan" and actions[36][2] == 2,
	"Wattz action"
)
update({ wattzPlan = 1 })
find("Repair line · New workshop shifts take 2s less, minimum 3s")
assert(not repair.Parent.Visible, "line vote reopened")
update({ wattzPlan = 2, wattzOrders = 3, market = 3 })
priority.Activated.fire()
assert(#actions == 36 and contains("Priority freight · 3/3 left"), "locked freight decision")
find("Trade").Activated.fire()
find("Water").Activated.fire()
local offer = contains("Select Goods to qualify.")
assert(offer and offer.Text:find("3/3 left"), "water advertised priority payout")
find("Goods").Activated.fire()
update({ wattzOrders = 2, engine = 2, manual1_2 = 44, auto1_2 = 19 })
find("Wattz Outlet   ·   Caravan 19 caps / 0s  ·  Pickup 44 caps")
assert(offer.Text:find("2/3 left") and offer.Text:find("Included in quotes."), "priority quote count")
update({ wattzOrders = 0 })
assert(
	offer.Text:find("Priority freight complete") and not offer.Text:find("Included in quotes."),
	"spent priority still quoted"
)
find("Allies").Activated.fire()
local rescue, parts = find("Investigate W19"), find("Fleet parts")
assert(not rescue.Parent.Visible, "Webb choice before clearance")
update({ cleared = 13, webbPlan = 0, webbVote = 0, webbVotes = 0 })
find("Ground Crew · Undecided · 0/2 votes")
rescue.Activated.fire()
update({ webbVote = 1, webbVotes = 1 })
find("Ground Crew · W19 · 1/2 votes")
parts.Activated.fire()
assert(
	actions[37][1] == "webbPlan" and actions[37][2] == 1 and actions[38][1] == "webbPlan" and actions[38][2] == 2,
	"Webb options"
)
update({ webbPlan = 1, webbWaiting = 2, population = 3, housing = 3, water = 6 })
assert(not parts.Parent.Visible and contains("W19 · 2 waiting · +2 scrap per win · Need 2 beds"), "Webb waiting")
find("Work").Activated.fire()
update({ webbWaiting = 1, population = 4, housing = 6, water = 4 })
assert(contains("W19 · 1 waiting · +1 scrap per win · Need 1 water"), "work roster arrival")
find("Allies").Activated.fire()
update({ population = 12, housing = 12, water = 12 })
find("W19 · 1 waiting · +1 scrap per win · Camp full")
update({ webbWaiting = 0 })
find("W19 · Both survivors joined Strawn")
update({ webbPlan = 2, engine = 0, kitCost = 14, caps = 13, active = 0, freight = 0 })
find("Trade").Activated.fire()
find("Fleet · Stock fitted · Webb parts")
find("Hauler · 14 caps\nNeed 1 more").Activated.fire()
assert(#actions == 38 and contains("4 caps left · 10 short of fleet kit"), "discounted savings gap")
update({ caps = 14 })
find("Engine · 14 caps").Activated.fire()
assert(actions[39][3] == 0 and actions[39][4] == 14, "installation quote")
assert(actions[39][1] == "engine" and not actions[39][2], "discounted engine")
update({ engine = 1, kitCost = 3, caps = 12 })
assert(contains("3 caps left · fleet swap covered"), "swap savings")
find("Suspension · 3 caps").Activated.fire()
assert(actions[40][3] == 1 and actions[40][4] == 3, "swap quote")
assert(actions[40][1] == "fitKit" and actions[40][2] == 3, "discounted suspension swap")
find("Allies").Activated.fire()
local caravan, warning = find("Caravan channel"), find("Siege warning")
assert(not caravan.Parent.Visible, "Phantom decision before relay clearance")
update({ cleared = 15, phantomPlan = 0, phantomVotes = 0, phantomVote = 0 })
find("Phantom relay · Undecided · 0/2 votes")
caravan.Activated.fire()
update({ phantomVote = 1, phantomVotes = 1 })
find("Phantom relay · Caravan · 1/2 votes")
update({ phantomVote = 0 })
find("Phantom relay · Tied 1–1 · 2 needed")
warning.Activated.fire()
assert(
	actions[41][1] == "phantomPlan" and actions[41][2] == 1 and actions[42][1] == "phantomPlan" and actions[42][2] == 2,
	"Phantom options"
)
update({ phantomPlan = 1, safety1 = 4 })
find("Caravan channel · +1 route safety, up to 4/4")
assert(not warning.Parent.Visible, "Phantom vote after lock")
find("Trade").Activated.fire()
assert(contains("Safety 4/4 · Jackpot +50% · Includes Phantom relay"), "relay safety cap")
update({ phantomPlan = 2 })
assert(not contains("Includes Phantom relay"), "warning still advertised as escort")
find("Allies").Activated.fire()
find("Siege warning · 8 extra seconds of forecast before the first attackers deploy")
warning.Activated.fire()
assert(#actions == 42, "locked Phantom decision resubmitted")
local works, reserve = find("Feed works"), find("No. 6 reserve")
assert(not works.Parent.Visible, "Perdido unlock before Governor")
update({ cleared = 31, perdidoPlan = 0, perdidoVote = 0, perdidoVotes = 0 })
find("Perdido Governor · Undecided · 0/2 votes")
works.Activated.fire()
update({ perdidoVote = 1, perdidoVotes = 1 })
find("Perdido Governor · Works · 1/2 votes")
reserve.Activated.fire()
assert(
	actions[43][1] == "perdidoPlan" and actions[43][2] == 1 and actions[44][1] == "perdidoPlan" and actions[44][2] == 2,
	"Perdido options"
)
update({ perdidoPlan = 1, shift = 0, workers = 2, robots = 0, shiftCost = 3 })
assert(not reserve.Parent.Visible, "Governor choice reopened")
find("Work").Activated.fire()
find("Refine  ·  2/2 hands")
assert(contains("Includes Perdido discount"), "discount missing")
find("3 batches · ≤9 scrap").Activated.fire()
assert(actions[45][1] == "queue3" and actions[45][2] == 2, "discounted ceiling")
update({ shiftCost = 1 })
find("Refine  ·  1/2 hands")
find("2 batches · ≤2 scrap").Activated.fire()
assert(actions[46][1] == "queue2" and actions[46][2] == 1, "minimum ceiling")
update({ perdidoPlan = 2, reactor = 0, shiftCost = 4 })
assert(not contains("Includes Perdido discount"), "unearned discount")
find("Allies").Activated.fire()
find("No. 6 reserve · +1 breach protection · +2 total with reactor · Minimum 1 damage")
find("Trade").Activated.fire()
update({ reactor = 1 })
find("No. 6 reserve · +2 breach protection with reactor · Minimum 1 damage")
find("Allies").Activated.fire()
local lane, circuit = find("Freight lane"), find("Race circuit")
assert(not lane.Parent.Visible, "lane vote before Last Exit repair")
update({ cleared = 63, loopPlan = 0, loopVotes = 0, loopVote = 0 })
find("Last Exit Market · Undecided · 0/2 votes")
lane.Activated.fire()
update({ loopVote = 1, loopVotes = 1 })
find("Last Exit Market · Freight · 1/2 votes")
update({ loopVote = 0 })
find("Last Exit Market · Tied 1–1 · 2 needed")
circuit.Activated.fire()
assert(
	actions[47][1] == "loopPlan" and actions[47][2] == 1 and actions[48][1] == "loopPlan" and actions[48][2] == 2,
	"Last Exit actions"
)
update({ loopPlan = 1 })
find("Freight lane · Automated caravans drive 20% faster. Dust delays stay the same.")
assert(not circuit.Parent.Visible, "Last Exit decision reopened")
find("Trade").Activated.fire()
update({ duration1 = 107, dustHub = 1, delay1 = 20, auto1_1 = 9, manual1_1 = 16 })
find("Last Exit Market   ·   Caravan 9 caps / 107s  ·  Pickup 16 caps")
local garage = contains("Base speeds")
assert(garage.Text:find("Automated caravans") and contains("Dust +20s by caravan"), "freight and dust")
update({ loopPlan = 2 })
assert(garage.Text:find("Race circuit") and not garage.Text:find("Automated caravans"), "player speed scope")
find("Allies").Activated.fire()
find("Race circuit · +10% top speed for player drivers with any kit or stock vehicle.")
lane.Activated.fire()
assert(#actions == 48, "Last Exit revote")
local contract, cistern = find("Water contract"), find("Open cistern")
assert(not contract.Parent.Visible, "Last Fare unlocked before clearance")
update({ cleared = 127, sinkholePlan = 0, sinkholeVote = 0, sinkholeVotes = 0 })
find("Last Fare · Undecided · 0/2 votes")
contract.Activated.fire()
update({ sinkholeVote = 1, sinkholeVotes = 1 })
find("Last Fare · Contract · 1/2 votes")
update({ sinkholeVote = 0 })
find("Last Fare · Tied 1–1 · 2 needed")
cistern.Activated.fire()
assert(
	actions[49][1] == "sinkholePlan"
		and actions[49][2] == 1
		and actions[50][1] == "sinkholePlan"
		and actions[50][2] == 2,
	"Last Fare choices"
)
update({ sinkholePlan = 1, buyout = false, auto2_1 = 10, manual2_1 = 15 })
assert(not contract.Parent.Visible, "Last Fare vote reopened")
find("Trade").Activated.fire()
find("Water").Activated.fire()
find("New water quotes include +4 caps per shipment · 1 scrap per drum")
find("Last Exit Market   ·   Caravan 10 caps / 107s  ·  Pickup 15 caps")
update({ buyout = true, auto2_1 = 13, manual2_1 = 20 })
find("New water quotes include Wattz +50%, then +4 caps per shipment · 1 scrap per drum")
find("Last Exit Market   ·   Caravan 13 caps / 107s  ·  Pickup 20 caps")
update({ sinkholePlan = 2, population = 6, housing = 6, water = 9, webbPlan = 1, webbWaiting = 1 })
find("Water buyout · +50% in quotes · 1 scrap per drum")
find("Work").Activated.fire()
local roster = contains("Open cistern · +1 per win alongside allies · Room for 0")
assert(roster and roster.Text:find("W19"), "cistern hid rescue requirements")
update({ population = 7, housing = 12, water = 9, webbWaiting = 0 })
assert(roster.Text:find("Room for 2"), "cistern ignored water limit")
update({ alliedArrivals = 3, housing = 9 })
assert(contains("Next win / 2 of 4 can settle / Need 2 beds / Need 2 water"), "combined intake")
assert(contains("No spare water for exports after arrival"), "lost export warning")
update({ housing = 12, water = 12, population = 11 })
assert(contains("Next win / 1 of 4 can settle / Camp full"), "capacity ceiling")
update({ alliedArrivals = 0, population = 7, housing = 12, water = 9 })
find("Allies").Activated.fire()
find("Open cistern · One extra resident per win alongside allied arrivals, if beds and water permit.")
contract.Activated.fire()
assert(#actions == 50, "Last Fare revote")
find("Work").Activated.fire()
update({ injured = 1, medkits = 0, active = 0, workers = 1, militia = 4, drivers = 0, eta = 10 })
local treat = find("Workers · No kit")
assert(treat.Parent.Visible and not treat.AutoButtonColor, "missing treatment panel or enabled without kit")
treat.Activated.fire()
update({ medkits = 1, active = 1 })
find("Workers · Defending").Activated.fire()
update({ active = 0 })
find("Militia · Full").Activated.fire()
find("Drivers · On the road").Activated.fire()
assert(#actions == 50, "blocked treatment request")
update({ militia = 3, eta = 0 })
for index, role in { "Workers", "Militia", "Drivers" } do
	find(role .. " · 1 kit").Activated.fire()
	local action = actions[50 + index]
	assert(action[1] == "recoverTo" and action[2] == index, "wrong recovery assignment")
end
update({ injured = 0 })
treat.Activated.fire()
assert(not treat.Parent.Visible and #actions == 53, "stale recovery assignment")
update({
	shift = 6, shiftShort = 2, workers = 1, drivers = 1, militia = 1, population = 4,
	onWatch = 0, escort = 0, turret = 0,
})
local free, guard, driver = find("Assign free hand"), find("Militia · Stop watch"), find("Drivers · Stop caravans")
assert(free.Parent.Visible and find("Workshop short by 2 hands"), "missing paused line transfer")
do
	local previous, count = mode, #actions
	mode = "Gamepad1"
	event.OnClientEvent.fire("", true, 1, "cover")
	assert(services.GuiService.SelectedObject == free and #actions == count, "cover prompt should prefer free hand")
	update({ population = 3 })
	assert(services.GuiService.SelectedObject == find("Work"), "focus stayed on unavailable hand")
	event.OnClientEvent.fire("", true, 1, "cover")
	assert(services.GuiService.SelectedObject == guard and #actions == count, "cover prompt focused unavailable crew")
	update({ shiftShort = 0 })
	assert(services.GuiService.SelectedObject == find("Work"), "hidden reassignment kept controller focus")
	update({ population = 4, shiftShort = 2 })
	mode = previous
end
for index, button in { free, guard, driver } do
	button.Activated.fire()
	local action = actions[53 + index]
	assert(action[1] == "coverShift" and action[2] == index, "wrong transfer source")
end
update({ eta = 20, active = 0 })
driver.Activated.fire()
update({ active = 2, eta = 0 })
guard.Activated.fire()
update({ active = 0, workers = 4 })
driver.Activated.fire()
update({ workers = 1, drivers = 0, militia = 0, population = 2, injured = 1 })
for _, button in { free, guard, driver } do
	button.Activated.fire()
end
update({ shiftShort = 0, militia = 1, population = 3 })
guard.Activated.fire()
assert(not guard.Parent.Visible and #actions == 56, "unavailable or stale transfer")
-- Field visits take precedence over an open pact vote. Each refresh leaves
-- the reader at the selected district, without spending or voting.
mode = "Gamepad1"
update({ active = 0, cleared = 127, goods = 1, ballot = 7, hull = 85, feud1 = false })
for i in pacts.list do
	update({ ["trust" .. i] = 2, ["feud" .. i] = false })
	event.OnClientEvent.fire("", true, 3, i)
	local title = find(attrs["crewName" .. i] .. " / Trust 2/3")
	assert(list.Visible and list.CanvasPosition.Y == title.Parent.Position.Y.Offset, "wrong relief district")
	assert(services.GuiService.SelectedObject == find("Allies") and #actions == 56, "unsafe field focus")
	local localOffer = find("Allies").NextSelectionDown
	assert(localOffer and localOffer.Parent == title.Parent and localOffer.Text == "1 good for +1 trust", "wrong district focus")
	assert(find("Desk").Text:find("Local relief only"), "missing field notice")
	find("Other district").Activated.fire()
	assert(#actions == 56, "another district offered relief")
end
update({ goods = 0, reliefImpact7 = "Call repairs / Water to Sinkhole bonus ends", trustMarket7 = 3 })
assert(contains("Water to Sinkhole bonus ends") and find("Allies").NextSelectionDown.Text:find("trust for"), "missing local repair consequence or focus")
update({ goods = 1 })
find("1 good for +1 trust").Activated.fire()
assert(actions[57][1] == "sendAid" and actions[57][2] == 7, "wrong field relief recipient")
event.OnClientEvent.fire("Field receipt")
press(rb.Enum.KeyCode.ButtonB)
assert(not panel.Visible and not find("Notice").Visible, "stale receipt")
press(rb.Enum.KeyCode.DPadUp)
assert(find("Desk").Text:find("Desk within") and list.CanvasPosition.Y == details.Parent.Position.Y.Offset, "vote focus after visit")
do
	local tab = find("Allies")
	local vote = tab.NextSelectionDown
	assert(vote and vote.Text:find("Vote yes"), "no controller route to ballot")
	services.GuiService.SelectedObject = vote
	update({ ballotSeconds = 14 })
	assert(services.GuiService.SelectedObject == vote, "timer moved vote focus")
	attrs.ballot = 0
	event.AttributeChanged.fire("ballot")
	vote.Activated.fire()
	table.remove(queue)()
	assert(#actions == 57 and tab.NextSelectionDown == nil and services.GuiService.SelectedObject == tab, "expired vote became proposal")
end
event.OnClientEvent.fire("", true, 3, 1)
event.OnClientEvent.fire("", true, 1)
assert(find("WorkPage").Visible and find("Desk").Text:find("Desk within"), "field context at camp")
-- Existing clients can still render the earlier count-only ledger. Once the
-- roster arrives, a click must target the actual shift the player reviewed.
do
	update({
		population = 6, injured = 1, recovery = 45, workers = 2, militia = 1, drivers = 1, medkits = 1,
		shift = 6, shiftHands = 3, shiftShort = 1, eta = 0, robots = 0,
		turret = 0, escort = 0, onWatch = 0, active = 0,
		crewRevision = 41, crewWorkers = "Marisol, Amos", crewMilitia = "Dalton",
		crewDrivers = "Pilar", crewPatient = "Tobias", crewFree = "Wren",
	})
	assert(contains("Next assignment / Wren") and contains("Marisol, Amos"), "missing free or assigned names")
	find("Treat and assign   /   Tobias")
	local function namedClick(button, action, index)
		local beforeClick = #actions
		button.Activated.fire()
		local sent = actions[beforeClick + 1]
		assert(#actions == beforeClick + 1 and sent[1] == action and sent[2] == index, "wrong assignment " .. action)
		assert(sent[3] == attrs.crewRevision, "missing roster revision for " .. action)
	end
	namedClick(find("Release Amos · −1 hand"), "workers", -1)
	namedClick(find("Release Dalton · Stop watch"), "militia", -1)
	namedClick(find("Release Pilar · Stop caravans"), "drivers", -1)
	namedClick(find("Treat Tobias · 1 kit"), "recover", nil)
	namedClick(treat, "recoverTo", 1)
	namedClick(free, "coverShift", 1)
	namedClick(find("Militia · Dalton · Stop watch"), "coverShift", 2)
	namedClick(find("Drivers · Pilar · Stop caravans"), "coverShift", 3)
	update({ eta = 15, crewRevision = 42 })
	assert(contains("On the road   /   Pilar"), "departed driver missing")
	local assign = find("Assign Wren")
	namedClick(assign, "workers", 1)
	local sentCount = #actions
	attrs.crewRevision = 43
	event.AttributeChanged.fire("crewRevision")
	assign.Activated.fire()
	assert(#actions == sentCount, "stale assignment requested before deferred refresh")
	update({ crewFree = "Ellis", population = 7 })
	namedClick(find("Assign Ellis"), "workers", 1)
end
do
	update({ watchLane = 0, watchRevision = 18, active = 0 })
	local watchRow = find("Watch priority   /   Next siege   /   Nearest").Parent
	local wide = panel.AbsoluteSize
	panel.AbsoluteSize = rb.Vector2.new(308, 556)
	local brief = "West ×3  /  Brute  /  42s  /  cover +2\nSouth ×4  /  Wrecker  /  40s  /  cover +2\nEast ×1  /  Bullhorn  /  39s  /  cover +0"
	update({ nextWave = 5, nextAttackers = 8, siegeBrief = brief, militia = 1, phantomPlan = 0 })
	local forecast = find("Wave 5  /  8 incoming").Parent
	local oldMode, count = mode, #actions
	mode = "Gamepad1"
	event.OnClientEvent.fire("", true, 1, "watch")
	assert(services.GuiService.SelectedObject == find("Nearest") and #actions == count, "pump order on open")
	mode = oldMode
	local report = assert(contains(brief .. "\nTimes estimate the first unopposed breach"))
	assert(forecast.Visible and report.Parent == forecast and report.Size.Y.Offset >= 4 * 17, "clipped forecast")
	assert(forecast.Position.Y.Offset + forecast.Size.Y.Offset + 5 == watchRow.Position.Y.Offset, "watch order")
	update({ militia = 0, siegeBrief = "West ×3  /  cover +2" })
	assert(report.Text:find("Assign militia", 1, true) and not report.Text:find("Brute"), "stale scouting details")
	update({ phantomPlan = 2, siegeBrief = brief })
	assert(report.Text:find("hull saved per breach", 1, true), "relay report missing")
	update({ siegeBrief = "" })
	assert(not forecast.Visible, "empty report")
	panel.AbsoluteSize = wide
	update({ siegeBrief = brief, phantomPlan = 0, militia = 1 })
	local before = #actions
	find("Nearest").Activated.fire()
	assert(#actions == before, "reselected current priority")
	for index, direction in { "West", "South", "East" } do
		find(direction).Activated.fire()
		local sent = actions[before + index]
		assert(sent and sent[1] == "watchLane" and sent[2] == index and sent[3] == 18, "wrong lane or revision")
	end
	update({ SouthDamage = 13, WestStops = 2 })
	assert(contains("Last defense\nWest   2 stopped   /   0 hull lost\nSouth   0 stopped   /   13 hull lost"), "lane summary missing")
	local west = find("West")
	attrs.watchRevision = 19
	event.AttributeChanged.fire("watchRevision")
	west.Activated.fire()
	assert(#actions == before + 3, "sent expired watch priority")
	update({ active = 4, watchLane = 3 })
	assert(not forecast.Visible, "old forecast during active defense")
	update({ siegeBrief = "" })
	find("Watch priority   /   This siege   /   East")
	find("Nearest").Activated.fire()
	local reset = actions[before + 4]
	assert(reset and reset[1] == "watchLane" and reset[2] == 0 and reset[3] == 19, "wrong priority reset")
end
do
	local count = #actions
	find("GPS loading").Activated.fire()
	assert(panel.Visible and contains("Checking salvage"), "unavailable route closed desk")
	local destination
	playerGui.CountyMap = {
		FindFirstChild = function(_, key)
			if key == "FindRoute" then
				return { Fire = function(_, id)
					destination = id
				end }
			end
			return nil
		end,
	}
	local survey = { Spent_brazos_diner = true, Restock_brazos_diner = 145 }
	function survey:GetAttribute(name)
		return self[name]
	end
	services.ReplicatedStorage.CountySurvey = survey
	update({ find_copper_adit = "4 scrap or 1 ore", find_brazos_diner = "4 scrap or 16s care" })
	find("4 scrap or 1 ore")
	for _, site in { "Palo Pinto Ranch", "Starlight Diner", "Phantom Wash Bypass", "Caliche Wrecker Yard", "Copper Breaks Adit" } do
		find("Next stop").Activated.fire()
		assert(contains(site) and not destination and panel.Visible, "preview changed GPS")
		if site == "Starlight Diner" then
			find("Empty   /   Restock 1:05")
			clock = 146
			tick()
			find("Empty")
			survey.Spent_brazos_diner = false
			tick()
			find("4 scrap or 16s care")
		end
	end
	find("Salvage GPS").Activated.fire()
	assert(destination == "copper_adit" and not panel.Visible and #actions == count, "wrong salvage navigation")
	playerGui.CountyMap = nil
end
do
	local before = #actions
	mode = "Gamepad1"
	press(rb.Enum.KeyCode.T)
	update({ day = 2, active = 0, caps = 0, sold = 0, freight = 0, goods = 0, market = 0,
		population = 3, injured = 1, drivers = 1, workers = 0, robots = 0, militia = 1, shift = 0,
		shiftCost = 0, shiftShort = 0, eta = 0, cargo = 0, recovery = 75, medkits = 0, crewPatient = "Tobias" })
	press(rb.Enum.KeyCode.ButtonB)
	event.OnClientEvent.fire("", true)
	local card = find("First shipment").Parent
	assert(card.Visible and find("WorkPage").CanvasPosition.Y == 0, "missing first sale at desk")
	local wide = panel.AbsoluteSize
	panel.AbsoluteSize = rb.Vector2.new(308, 254)
	input.TouchEnabled = true
	find("Review militia").Activated.fire()
	assert(find("WorkPage").CanvasPosition.Y > 0, "missing reassignment target")
	assert(contains("Tobias returns free in 75s."), "free recovery option hidden")
	update({ medkits = 1 })
	local review = find("Review treatment")
	review.Activated.fire()
	assert(services.GuiService.SelectedObject == find("Workers · 1 kit"), "wrong treatment job")
	update({ shift = 8, shiftShort = 1 })
	find("Review treatment").Activated.fire()
	assert(services.GuiService.SelectedObject == find("Workers · 1 kit"), "paid batch recovery")
	update({ workers = 1, drivers = 0, shift = 0, shiftShort = 0, goods = 1, market = 1 })
	find("Review treatment").Activated.fire()
	assert(services.GuiService.SelectedObject == find("Drivers · 1 kit"), "wrong driver recovery")
	local recoveryScroll = find("WorkPage").CanvasPosition.Y
	attrs.medkits = 0
	review.Activated.fire()
	assert(find("WorkPage").CanvasPosition.Y == recoveryScroll and #actions == before, "stale recovery navigated or spent")
	update({ shift = 8 })
	find("Review militia")
	update({ shift = 0 })
	find("Review workers").Activated.fire()
	assert(services.GuiService.SelectedObject.Text:find("Stop workshop") and #actions == before, "first driver costs a guard")
	update({ injured = 0, recovery = 0, workers = 0, drivers = 1, goods = 0, market = 0, crewPatient = "" })
	find("Show workers").Activated.fire()
	assert(services.GuiService.SelectedObject.Text:find("Assign"), "missing assignment focus")
	local assignment = services.GuiService.SelectedObject
	local work = find("WorkPage")
	local top = assignment.Parent.Position.Y.Offset + assignment.Position.Y.Offset - work.CanvasPosition.Y
	assert(assignment.Size.Y.Offset >= 48 and top >= 0 and top + assignment.Size.Y.Offset <= panel.AbsoluteSize.Y + work.Size.Y.Offset, "assignment clipped")
	assert(#actions == before, "jump assigned a worker")
	panel.AbsoluteSize = wide
	input.TouchEnabled = false
	update({ workers = 1, shiftCost = 2, scrap = 3 })
	assert(services.GuiService.SelectedObject == find("Work"), "assignment focus stranded after last hire")
	find("Show workshop").Activated.fire()
	assert(services.GuiService.SelectedObject.Text:find("Refine"), "missing controller focus on refine")
	update({ shift = 8, shiftShort = 1 })
	find("Cover shift").Activated.fire()
	assert(services.GuiService.SelectedObject.AutoButtonColor and services.GuiService.SelectedObject.Text:find("Militia"),
		"shortcut focused an unavailable free hand")
	update({ population = 4 })
	find("Cover shift").Activated.fire()
	assert(services.GuiService.SelectedObject.Text:lower():find("free hand") and #actions == before, "shortcut lost free worker")
	update({ population = 3, militia = 0, injured = 1 })
	find("Cover shift").Activated.fire()
	assert(services.GuiService.SelectedObject.Text:find("Drivers") and #actions == before, "shortcut lost driver")
	update({ militia = 1, injured = 0 })
	local navigated = 0
	playerGui.CountyMap = { FindFirstChild = function(_, key)
		if key == "FirstMarketRoute" then
			return { Fire = function()
				navigated += 1
			end }
		end
	end }
	update({ shiftShort = 0 })
	local gps = find("Last Exit GPS")
	attrs.market = 4
	gps.Activated.fire()
	assert(navigated == 0 and panel.Visible, "old taxi action ran after unlock")
	update({ market = 0 })
	gps.Activated.fire()
	assert(navigated == 1 and not panel.Visible, "first trip navigation")
	playerGui.CountyMap = nil
	press(rb.Enum.KeyCode.T)
	update({ market = 6, shift = 0, goods = 1, duration2 = 160, duration3 = 114, auto1_2 = 17, auto1_3 = 11 })
	event.OnClientEvent.fire("", true)
	find("Sinkhole · Send 1 good for 11 Caps on return in 114s.")
	find("Review caravan").Activated.fire()
	assert(find("TradePage").Visible and services.GuiService.SelectedObject.Text == "Send caravan", "wrong freight focus")
	assert(services.GuiService.SelectedObject.Parent.Position.Y.Offset == find("TradePage").CanvasPosition.Y, "wrong buyer row")
	attrs.freightRevision = 10
	event.AttributeChanged.fire("freightRevision")
	services.GuiService.SelectedObject.Activated.fire()
	assert(#actions == before, "first shipment sent a stale price")
	table.remove(queue)()
	services.GuiService.SelectedObject.Activated.fire()
	assert(actions[before + 1][1] == "dispatch" and actions[before + 1][2] == 3 and actions[before + 1][3] == 10, "first quote")
	before += 1
	press(rb.Enum.KeyCode.ButtonB)
	event.OnClientEvent.fire("", true)
	update({ active = 2 })
	assert(not card.Visible, "guide during siege")
	update({ active = 0, freight = 3 })
	assert(not card.Visible, "guide during shipment")
	update({ freight = 0, caps = 11 })
	assert(not card.Visible and #actions == before, "guidance spent resources or persisted after sale")
	print("PASS first shipment, recovery, stale GPS, fastest unlocked buyer and gamepad navigation")
end
do
	find("Work").Activated.fire()
	update({
		population = 7, injured = 1, recovery = 45, medkits = 0, medStock = 1, caps = 6,
		active = 0, workers = 1, militia = 1, drivers = 1, eta = 0, crewRevision = 74,
	})
	local care = find("Buy treatment").Parent
	local kit = find("Workers · No kit")
	assert(care.Visible and care.Parent == find("WorkPage") and care.Position.Y.Offset > kit.Parent.Position.Y.Offset,
		"paid care should appear below kit assignment")
	local paid = {}
	for i, name in { "Treat only", "Workers", "Militia", "Drivers" } do
		local button = find(name .. " · 6 Caps")
		paid[i] = button
		assert(button.Parent == care and button ~= kit and button.AutoButtonColor, "wrong paid control " .. name)
		local before = #actions
		button.Activated.fire()
		local sent = actions[before + 1]
		assert(#actions == before + 1 and sent[1] == "buyCare" and sent[2] == (if i == 1 then nil else i - 1)
			and sent[3] == 74 and sent[4] == 6, "wrong paid request " .. name)
	end
	local function blocked(buttons, reason)
		local before = #actions
		for _, button in buttons do
			assert(button.AutoButtonColor == false and button.Text:find(" · 6 Caps$"), "enabled or repriced while " .. reason)
			button.Activated.fire()
		end
		assert(#actions == before, "sent while " .. reason)
	end
	update({ caps = 5 })
	blocked(paid, "short on caps")
	update({ caps = 6, medStock = 0 })
	blocked(paid, "out of stock")
	update({ medStock = 1, active = 2 })
	blocked({ paid[2], paid[3], paid[4] }, "defending")
	assert(paid[1].AutoButtonColor, "ordinary care blocked during siege")
	update({ active = 0, eta = 18 })
	blocked({ paid[4] }, "driver away")
	for i, role in { "workers", "militia", "drivers" } do
		update({ eta = 0, [role] = 4 })
		blocked({ paid[i + 1] }, role .. " full")
		update({ [role] = 1 })
	end
	local before = #actions
	attrs.crewRevision = 75
	event.AttributeChanged.fire("crewRevision")
	paid[2].Activated.fire()
	assert(#actions == before, "stale patient charged before roster refresh")
	update({ medkits = 1 })
	assert(not care.Visible and kit.Text == "Workers · 1 kit", "paid care displaced a kit")
	attrs.medkits = 0
	event.AttributeChanged.fire("medkits")
	kit.Activated.fire()
	assert(#actions == before, "last kit vanished and the old click bought treatment")
	update({ medkits = 0 })
	attrs.medStock = 0
	event.AttributeChanged.fire("medStock")
	paid[1].Activated.fire()
	assert(#actions == before, "clinic sold out before refresh")
	update({ medStock = 1 })
	attrs.medkits = 1
	event.AttributeChanged.fire("medkits")
	paid[3].Activated.fire()
	assert(#actions == before, "charged for care after kit arrived")
	update({ medkits = 0, injured = 0, recovery = 0 })
	assert(not care.Visible, "paid row remained after recovery")
	print("PASS paid treatment, three assignments, roster revision, stock and kit races")
end
do
	find("Trade").Activated.fire()
	update({ market = 3, freight = 0, freightRevision = 11, jackpotHub = 0, nextJackpotHub = 2 })
	find("Jackpot   /   No buyer today")
	find("Tomorrow if the same markets stay open · Wattz Outlet")
	local before = #actions
	find("Water").Activated.fire()
	find("Send caravan").Activated.fire()
	find("Ore").Activated.fire()
	find("Load pickup").Activated.fire()
	assert(actions[before + 1][1] == "waterRun" and actions[before + 1][3] == 11, "water caravan quote")
	assert(actions[before + 2][1] == "oreLoad" and actions[before + 2][3] == 11, "ore pickup quote")
	print("PASS freight revision for all six shipments and conditional jackpot projection")
end
gui.Destroying.fire()
gui.Parent = nil
tick()
assert(
	not input.InputBegan.fire
		and not event.AttributeChanged.fire
		and not event.OnClientEvent.fire
		and coroutine.status(client) == "dead",
	"desk leak"
)
print(
	"Desk passed: watch, staffing, workshop assists, treatment, trade, stock, garage, plots, reserve, buyout, voting, dressings, Back Order, Webb, Phantom, Perdido, Last Exit, Last Fare, controller, checkpoint and teardown"
)
