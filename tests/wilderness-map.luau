local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local bible = luau.load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = table.clone(rb) })()
local slots = require("../fresh/Slots")(bible)
local cfg = require("../fresh/Plan")(slots)
local route = require("../cab/Route")
local pins = {
	{ id = "last_pull", name = "Last Pull", x = 1088, z = 64 },
	{ id = "deadweight", name = "Deadweight", x = -1216.45, z = -551.36 },
	{ id = "mill_road", name = "Copper Breaks Mill", x = -1332, z = 746 },
	{ id = "copper_adit", name = "Copper Breaks Adit", x = -1628, z = 744 },
	{ id = "palo_pinto_ranch", name = "Palo Pinto Ranch", x = -2048, z = -960 },
	{ id = "brazos_diner", name = "Starlight Diner", x = -4352, z = 960 },
	{ id = "phantom_diversion", name = "Phantom Wash Bypass", x = 640, z = -4224 },
	{ id = "caliche_salvage", name = "Caliche Wrecker Yard", x = 1184, z = 3392 },
}
local data = {
	districts = slots,
	roads = cfg.roads,
	wilderness = pins,
	rails = {},
	exchange = slots[1],
	dryJack = slots[2],
	ranch = slots[3],
	highway = slots[4],
	starlite = slots[5],
}
local function checkRoads(pin)
	pin.kind = "wilderness"
	for _, road in cfg.roads do
		local p = rb.Vector3.new((road.ax + road.bx) / 2, 0, (road.az + road.bz) / 2)
		for _ = 1, 90 do
			local turn = route.next(data, p, pin)
			if not turn then
				break
			end
			p = rb.Vector3.new(turn.x, 0, turn.z)
		end
		assert((p - rb.Vector3.new(pin.x, 0, pin.z)).Magnitude < 1, pin.name .. " lost at " .. tostring(p))
	end
	assert(route.next(data, rb.Vector3.new(-7900, 0, -7900), pin) == pin, "Direct bearing beyond network")
end
for _, pin in pins do
	checkRoads(pin)
end

-- Run the actual client UI setup with mock signals and stop before the HUD loop.
local function signal()
	return {
		Connect = function(self, callback)
			self.fire = callback
			return { Disconnect = function()
				self.fire = nil
			end }
		end,
	}
end
local env = table.clone(rb)
env.script = { Parent = { Route = route, FreightManifest = require("../cab/FreightManifest") } }
env.require = function(m)
	return m
end
local services = {
	Players = { LocalPlayer = {
		WaitForChild = function()
			return {}
		end,
	} },
	UserInputService = { InputBegan = signal(), GetFocusedTextBox = function() end },
	GuiService = {},
	ReplicatedStorage = {
		FindFirstChild = function(self, key)
			return self[key]
		end,
		WaitForChild = function()
			return {}
		end,
	},
	HttpService = {
		JSONDecode = function()
			return data
		end,
	},
}
env.game = {
	GetService = function(_, key)
		return services[key]
	end,
}
local buttons = {}
env.Instance = {
	new = function(kind)
		local item =
			{ AbsoluteSize = rb.Vector2.new(390, 800), GetPropertyChangedSignal = signal, Activated = signal() }
		if kind == "BindableEvent" then
			item.Event = signal()
		end
		if kind == "TextButton" then
			table.insert(buttons, item)
		end
		return item
	end,
}
local client = fs.readFile("cab/County.client.luau")
local camp = rb.Instance.new("Folder")
local survey = rb.Instance.new("StringValue")
local serverTime = 120.5
env.workspace = {
	GetServerTimeNow = function()
		return serverTime
	end,
	WaitForChild = function()
		return camp
	end,
}
services.ReplicatedStorage.WaitForChild = function()
	return survey
end
local home = rb.Vector3.zero
services.Players.LocalPlayer.Character = {
	GetPivot = function()
		return rb.CFrame.new(home)
	end,
}
local init = client:sub(1, assert(client:find("local coords =", 1, true)) - 1)
local selected, refresh, panel, header, refreshCaches, findRoute =
	luau.load(init .. "return destinations, offerRoute, panel, priority, refreshCaches, findRoute", { environment = env })()
local function get(title)
	for _, widget in buttons do
		if widget.Text == title then
			return widget
		end
	end
	error(title)
end
local layer = get("SHOW WILDERNESS")
assert(get("Boneyard").Visible and not get(pins[1].name).Visible, "County labels required")
layer.Activated.fire()
assert(not get("Boneyard").Visible, "County labels hidden in wilderness")
for _, pin in pins do
	local widget = get(pin.name)
	assert(widget.Visible, "Wilderness label hidden")
	widget.Activated.fire()
	assert(selected.selected == pin, "Wrong destination")
	local left, top = widget.Position.X.Offset, widget.Position.Y.Offset
	local w, h = widget.Size.X.Offset, widget.Size.Y.Offset
	assert(left >= 0 and left + w <= 600 and top >= 49 and top + h <= 562, "Label past bounds")
	for _, other in pins do
		if other == pin then
			continue
		end
		local pos = get(other.name).Position
		assert(math.abs(pos.X.Offset - left) >= w or math.abs(pos.Y.Offset - top) >= h, "Map label overlap")
	end
end
local salvage = pins[8]
salvage.find = "4 scrap or 1 ore"
local crate = rb.Vector3.new(1266, 20, 3395)
local tag = get(salvage.name)
assert(selected.selected == salvage and not panel.Visible, "expected active salvage route")
survey:SetAttribute("Loot_caliche_salvage", crate)
refreshCaches()
assert(salvage.quote == salvage.find and salvage.tint, "missing salvage contents")
assert(salvage.x == crate.X and salvage.z == crate.Z and tag.Text == salvage.name .. " / Ready", "missing live crate")
assert(route.next(data, rb.Vector3.new(1250, 0, 3395), salvage) == salvage, "wrong final leg")
survey:SetAttribute("Spent_caliche_salvage", true)
panel.Visible = true
selected.selected = nil
refreshCaches()
assert(tag.Text == salvage.name .. " / Empty" and tag.Visible, "crew depletion hidden")
assert(get("Last Pull").Visible, "unrelated pin changed")
tag.Activated.fire()
refreshCaches()
assert(salvage.quote == salvage.find .. " / Empty", "missing deadline should not imply ready")
survey:SetAttribute("Restock_caliche_salvage", 185)
refreshCaches()
assert(salvage.quote == salvage.find .. " / Restock 1:05", "missing restock timer")
serverTime = 180
refreshCaches()
assert(salvage.quote == salvage.find .. " / Restock 0:05", "frozen restock timer")
serverTime = 186
refreshCaches()
assert(salvage.quote == salvage.find .. " / Empty", "expired timer should wait for server")
survey:SetAttribute("Spent_caliche_salvage", false)
refreshCaches()
assert(salvage.quote == salvage.find, "stale restock countdown")
assert(tag.Text == salvage.name .. " / Ready" and selected.selected == salvage, "restock lost selection")
survey:SetAttribute("Loot_caliche_salvage", nil)
refreshCaches()
assert(tag.Text == salvage.name and salvage.x == 1184 and salvage.z == 3392, "stale crate position")
panel.Visible = true
for i, offset in { { 19, 10 }, { 65, -24 }, { 44, 10 }, { 75, 66 }, { 82, 3 } } do
	local pin = pins[i + 3]
	local pos = rb.Vector3.new(pin.x + offset[1], 0, pin.z + offset[2])
	survey:SetAttribute("Loot_" .. pin.id, pos)
	refreshCaches()
	assert(pin.x == pos.X and pin.z == pos.Z, pin.name .. " inaccurate")
	checkRoads(pin)
	survey:SetAttribute("Loot_" .. pin.id, nil)
	refreshCaches()
end
print("PASS precise crate GPS, shared depletion, restock and stream fallback")
layer.Activated.fire()
assert(get("Boneyard").Visible and not get(pins[1].name).Visible, "Restore county labels")
print("PASS wilderness layer, eight selectable labels and GPS from every road midpoint")

do
	local market = rb.Instance.new("RemoteEvent")
	services.ReplicatedStorage.CampLedger = market
	assert(findRoute.Name == "FindRoute" and findRoute.Parent, "missing Work route")
	selected.selected = slots[1]
	panel.Visible = true
	findRoute.Event.fire("mill_road")
	assert(panel.Visible and selected.selected == slots[1], "non-cache replaced route")
	survey:SetAttribute("Loot_caliche_salvage", crate)
	market:SetAttribute("find_caliche_salvage", "4 scrap / Hauler required")
	findRoute.Event.fire("caliche_salvage")
	assert(selected.selected == salvage and not panel.Visible, "Work route ignored")
	assert(salvage.x == crate.X and salvage.z == crate.Z, "Work route missed crate")
	assert(salvage.quote == "4 scrap / Hauler required", "missing blocked quote")
	market:SetAttribute("find_caliche_salvage", "4 or 7 scrap")
	survey:SetAttribute("Spent_caliche_salvage", true)
	survey:SetAttribute("Restock_caliche_salvage", serverTime + 14)
	refreshCaches()
	assert(salvage.quote == "4 or 7 scrap / Restock 0:14", "stale kit or missing countdown")
	survey:SetAttribute("Spent_caliche_salvage", false)
	survey:SetAttribute("Loot_caliche_salvage", nil)
	refreshCaches()
	assert(salvage.quote == "4 or 7 scrap" and salvage.x == 1184, "restock or stream fallback failed")
	services.ReplicatedStorage.CampLedger = nil
	refreshCaches()
	assert(salvage.quote == salvage.find, "ledger removal left stale quote")
	print("PASS Work route, live equipment check, depleted cache and ready quote")
end

-- A late joiner has no previous local selection. The district models don't
-- have to be present. Use the real survey button on both map layers.
survey:SetAttribute("Job_mission", rb.Vector3.new(-3210, 3, -2141))
survey:SetAttribute("InProgress_mission", "Mercy Run")
survey:SetAttribute("Job_wattz", rb.Vector3.new(5639, 3, -372))
survey:SetAttribute("InProgress_wattz", "Back Order")
panel.Visible = true
selected.selected = nil
camp:SetAttribute("remaining", 2)
refresh(home)
assert(header.Text == "DEFEND BONEYARD  /  2" and not selected.selected, "silent diversion")
header.Activated.fire()
assert(selected.selected == slots[1] and not panel.Visible, "late arrival route")
panel.Visible = true
camp:SetAttribute("remaining", 0)
refresh(home)
assert(header.Text == "RESUME  /  MERCY RUN", "nearest active job")
selected.selected = slots[3]
camp:SetAttribute("remaining", 3)
refresh(home)
assert(selected.selected == slots[3], "forced map change")
header.Activated.fire()
assert(not panel.Visible and selected.selected == slots[1], "field detour")
panel.Visible = true
camp:SetAttribute("remaining", 0)
refresh(home)
assert(header.Text == "RESUME  /  BACK ORDER", "forgot farther job")
header.Activated.fire()
assert(selected.selected == slots[3] and not panel.Visible, "resume interrupted route")
panel.Visible = true
refresh(home)
survey:SetAttribute("InProgress_wattz", nil)
header.Activated.fire()
assert(
	panel.Visible and selected.selected == slots[3] and header.Text == "RESUME  /  MERCY RUN",
	"stale detour changed destination"
)
print("PASS county map siege return, late join, optional resumption and concurrent completion")

-- Driver and late passenger get independent map instances, including when
-- the governor is already aboard. The only shared input is the survey.
local updates = {}
rb.implementMethod("StringValue", "GetAttributeChangedSignal", function(_, attribute)
	assert(attribute == "GovernorStage", "unexpected crew event")
	local changed = signal()
	table.insert(updates, changed)
	return changed
end)
local function replicate(stage)
	survey:SetAttribute("GovernorStage", stage)
	for _, changed in updates do
		changed.fire()
	end
end
local controls = client:sub(
	assert(client:find("local job = label(panel", 1, true)),
	assert(client:find("local status = label(gui", 1, true)) - 1
)
local createMap = luau.load(
	init
		.. controls
		.. "return {directory=directory,pins=destinations,shop=navigate.Event,firstMarket=firstMarketRoute,refresh=offerRoute,header=priority,panel=panel,governor=job,marker=caravan,escort=escort,escortRoute=escortRoute,manifest=manifest,crew=driverNames,legend=legend,freight=freight,pickup=pickup,pickupTag=pickupTag,pickupRoute=pickupRoute,fit=fit,scale=scale,gui=gui,track=refreshPickup,update=refreshCaravan,flip=flip}",
	{ environment = env }
)
local function choose(map, button)
	map.panel.Visible = true
	map.refresh(home)
	map[button].Activated.fire()
	assert(not map.panel.Visible, "no route selected")
	return map.pins.selected
end
replicate("recover")
local driver = createMap()
driver.flip()
assert(driver.panel.Visible and not driver.marker.Visible, "map unavailable before commerce")
local ledger = rb.Instance.new("RemoteEvent")
services.ReplicatedStorage.CampLedger = ledger
ledger:SetAttribute("caravan", rb.Vector3.new(-320, 0, 640))
ledger:SetAttribute("day", 2)
ledger:SetAttribute("dustHub", 1)
ledger:SetAttribute("delay1", 20)
driver.update()
assert(driver.legend.Text:find("Last Exit / New caravan +20s", 1, true), "missing road delay")
assert(not driver.manifest.Visible, "partial contract displayed")
ledger:SetAttribute("freight", 1)
ledger:SetAttribute("eta", 63)
ledger:SetAttribute("trip", 125)
ledger:SetAttribute("payout", 9)
driver.update()
assert(driver.manifest.Visible and driver.manifest.Text == "CARAVAN / Last Exit / Outbound / Home 1:03 / +9 Caps", "outbound contract")
assert(driver.panel.Size.Y.Offset == 658 and driver.legend.Text:find("New caravan +20s", 1, true), "dust hid active contract")
ledger:SetAttribute("escortPoint", rb.Vector3.new(320, 0, -640))
driver.update()
assert(not driver.escort.Visible, "partial escort")
ledger:SetAttribute("escortSeconds", 21)
driver.update()
assert(driver.escort.Visible and driver.escort.Position == rb.UDim2.fromOffset(310, 285), "escort pin")
assert(driver.escortRoute.Text:find("100 studs in 21s / +2 Caps", 1, true) and driver.panel.Size.Y.Offset == 694, "escort terms")
local names = "Marisol, Teodoro, Lucinda, Dalton"
ledger:SetAttribute("crewDrivers", names)
driver.update()
assert(driver.crew.Visible and driver.crew.Text == "Crew / " .. names, "missing driver list")
assert(driver.crew.Position.Y.Offset == 694 and driver.panel.Size.Y.Offset == 722, "crew overlaps escort")
ledger:SetAttribute("crewDrivers", "")
driver.update()
assert(not driver.crew.Visible and driver.panel.Size.Y.Offset == 694, "empty driver list kept row")
driver.escortRoute.Activated.fire()
assert(not driver.panel.Visible and driver.pins.selected.name == "Escort", "escort GPS")
ledger:SetAttribute("escortSeconds", 9)
driver.flip()
assert(driver.pins.selected.quote:find("9s"), "escort countdown")
ledger:SetAttribute("escortReward", 1)
driver.update()
assert(driver.pins.selected.quote:find("+1 Cap", 1, true), "partial GPS bonus")
ledger:SetAttribute("escortReward", 0)
driver.update()
assert(driver.pins.selected.quote:find("Caps full"), "full wallet GPS")
ledger:SetAttribute("escortReward", 2)
ledger:SetAttribute("escortPoint", rb.Vector3.new(640, 0, 320))
driver.escortRoute.Activated.fire()
assert(driver.panel.Visible and not driver.pins.selected, "switched leg accepted stale GPS click")
driver.pins.selected = slots[2]
ledger:SetAttribute("escortPoint", nil)
ledger:SetAttribute("escortSeconds", nil)
driver.update()
assert(driver.pins.selected == slots[2] and driver.panel.Size.Y.Offset == 658 and not driver.escort.Visible, "escort reset")
ledger:SetAttribute("buyer1", rb.Vector3.new(1665, 0, -200))
driver.update()
local bypass = choose(driver, "freight")
assert(bypass.storm and bypass.x == 1665, "buyer before streamed marker")
ledger:SetAttribute("stormStep", 1)
ledger:SetAttribute("stormMarker", rb.Vector3.new(1642, 1, -201))
driver.update()
assert(driver.pins.selected == bypass and bypass.x == 1642 and bypass.z == -201, "streamed bypass reroute")
assert(bypass.quote:find("relay panel") and bypass.tint, "missing bypass guidance")
ledger:SetAttribute("stormStep", 2)
ledger:SetAttribute("stormMarker", rb.Vector3.new(1604, 1, -268))
driver.update()
assert(driver.pins.selected == bypass and bypass.x == 1604 and bypass.z == -268, "signal did not follow crew")
assert(bypass.quote:find("Repair") and driver.freight.Text:find("SIGNAL") and driver.legend.Text:find("Fix signal"), "missing repair guidance")
ledger:SetAttribute("truck", 1)
driver.update()
assert(not driver.pins.selected and driver.freight.Text:find("FREIGHT"), "cargo lost priority")
local loaded = choose(driver, "freight")
assert(loaded.x == 1665 and not loaded.storm and not loaded.quote, "truck routed to repair")
ledger:SetAttribute("truck", 0)
driver.update()
assert(choose(driver, "freight").x == 1604, "second stage lost after unload")
ledger:SetAttribute("day", 6)
ledger:SetAttribute("stormStep", 1)
ledger:SetAttribute("stormMarker", nil)
driver.update()
assert(not driver.pins.selected, "stale same-hub storm after day change")
local reset = choose(driver, "freight")
assert(reset.x == 1665 and reset.quote:find("relay panel"), "new day retained signal")
driver.flip()
ledger:SetAttribute("delay1", 0)
driver.update()
assert(not driver.pins.selected and not driver.freight.Visible, "cleared storm retained")
assert(driver.legend.Text:find("Escorted"), "stale delay")
ledger:SetAttribute("dustHub", 0)
driver.update()
assert(driver.legend.Text:find("CYAN"), "stale dust")
assert(driver.marker.Visible and driver.marker.Position == rb.UDim2.fromOffset(290, 325), "late caravan")
driver.flip()
driver.pins.selected = slots[2]
assert(choose(driver, "governor").key == "governor", "lost crate")
replicate("deliver")
ledger:SetAttribute("crewDrivers", names)
local passenger = createMap()
passenger.flip()
assert(passenger.marker.Visible and passenger.marker.Position == driver.marker.Position, "missing caravan on join")
assert(passenger.crew.Visible and passenger.crew.Text == "Crew / " .. names, "late join lost drivers")
assert(passenger.crew.Position.Y.Offset == 658 and passenger.panel.Size.Y.Offset == 686, "crew row without escort")
assert(passenger.manifest.Visible and passenger.manifest.Text == driver.manifest.Text, "late contract")
ledger:SetAttribute("eta", 62)
ledger:SetAttribute("buyer1", rb.Vector3.new(672, 0, -320))
ledger:SetAttribute("caravan", rb.Vector3.new(650, 0, -320))
passenger.update()
assert(passenger.manifest.Text == "CARAVAN / Last Exit / Returning / Home 1:02 / +9 Caps", "missed turnaround")
assert(passenger.marker.Position == rb.UDim2.fromOffset(321, 295), "missed odd trip buyer")
ledger:SetAttribute("eta", 61)
ledger:SetAttribute("caravan", rb.Vector3.new(640, 0, -320))
passenger.update()
assert(
	passenger.marker.Position == rb.UDim2.fromOffset(320, 295) and driver.pins.selected.key == "return",
	"caravan movement"
)
ledger:SetAttribute("caravan", nil)
passenger.update()
driver.flip()
assert(not driver.marker.Visible and not passenger.marker.Visible, "stale caravan after return")
assert(not passenger.crew.Visible and not driver.crew.Visible, "stale crew on return")
assert(not driver.manifest.Visible and not passenger.manifest.Visible and driver.panel.Size.Y.Offset == 628, "stale contract")
for _, key in { "eta", "trip", "payout", "freight" } do
	ledger:SetAttribute(key, 0)
end
print("PASS moving caravan, locked payout, independent storm quotes, late join and return")
local drop = choose(passenger, "governor")
local tracked = driver.pins.selected
assert(
	tracked.key == "return" and drop.x == 25 and drop.z == -56 and drop.x == tracked.x and drop.z == tracked.z,
	"conflicting No. 6 stops"
)
camp:SetAttribute("remaining", 2)
assert(choose(passenger, "header") == slots[1] and driver.pins.selected == tracked, "passenger disrupted driver")
camp:SetAttribute("remaining", 0)
assert(choose(passenger, "header") == slots[2], "missing crew job after siege")
replicate("online")
assert(not driver.pins.selected and passenger.pins.selected == slots[2], "generator overrode field route")
assert(driver.governor.Text:find("ONLINE") and passenger.governor.Text == driver.governor.Text, "stale delivery")
print("PASS two survey clients, late governor handoff, independent siege detour and Mercy Run retained after delivery")

ledger:SetAttribute("freight", 2)
ledger:SetAttribute("buyer2", rb.Vector3.new(4212, 0, 3950))
ledger:SetAttribute("radius2", 36)
ledger:SetAttribute("truck", 1)
driver.update()
passenger.update()
local other = passenger.pins.selected
local shipment = choose(driver, "freight")
assert(
	shipment.x == 4212 and shipment.z == 3950 and shipment.radius == 36 and shipment.name == "Wattz",
	"wrong buyer route"
)
assert(other == passenger.pins.selected, "passenger forced onto freight route")
local scout = createMap()
ledger:SetAttribute("manifestRevision", 31)
ledger:SetAttribute("loadedPoint", rb.Vector3.new(320, 40, -640))
ledger:SetAttribute("loadedDriver", "Marta")
driver.update()
scout.update()
assert(passenger.pins.selected == other and driver.pins.selected == shipment, "pickup stole navigation")
assert(scout.pickup.Visible and scout.pickup.Position == rb.UDim2.fromOffset(310, 285), "pickup position")
assert(scout.pickupRoute.Text == "Pickup 1 GPS / E 320 N 640\nDriver / Marta", "pickup driver")
scout.flip()
assert(scout.panel.Visible and scout.pickupRoute.Visible, "missing pickup on open")
for _, window in { rb.Vector2.new(320, 680), rb.Vector2.new(720, 320), rb.Vector2.new(1120, 920) } do
	scout.gui.AbsoluteSize = window
	scout.fit()
	local scale = scout.scale.Scale
	local top, height = scout.pickupRoute.Position.Y.Offset, scout.pickupRoute.Size.Y.Offset
	assert(top >= scout.freight.Position.Y.Offset + scout.freight.Size.Y.Offset, "overlapping buyer GPS")
	assert(top + height <= scout.panel.Size.Y.Offset and scout.panel.Size.Y.Offset * scale <= window.Y * 0.87, "GPS clipped")
	assert(height * scale >= 44, "pickup tap target shrank below 44 pixels")
	local d = scout.directory
	if window.X < 1000 then
		assert(d.frame.Visible and d.layer.Size.Y.Offset >= 44, "missing compact route controls")
		local frame = d.frame
		if window.X > window.Y then
			assert(scout.panel.Position.X.Offset + 300 * scale <= frame.Position.X.Offset, "chart overlaps sidebar")
		else
			assert(scout.panel.Position.Y.Offset + scout.panel.Size.Y.Offset * scale / 2 <= frame.Position.Y.Offset, "chart overlaps lower routes")
		end
		local n = 0
		for _, entry in d.stops do
			if entry.row and entry.row.Visible then
				assert(entry.row.Size.Y.Offset >= 44 and entry.row.Text == entry.source.Text, "stop tap target")
				n += 1
			end
		end
		assert(n == #slots + 5 and d.list.CanvasSize.Y.Offset >= n * 56, "missing county stops")
	else
		assert(not d.frame.Visible, "desktop map obscured")
	end
end
scout.flip()
do
	local compact = createMap()
	compact.gui.AbsoluteSize = rb.Vector2.new(640, 300)
	compact.fit()
	compact.flip()
	local d = compact.directory
	d.layer.Activated.fire()
	assert(d.layer.Text == "SHOW COUNTY" and not d.stops[1].row.Visible, "layer failed to switch")
	local entry = d.stops[#d.stops]
	assert(entry.row.Visible and entry.site == pins[#pins], "missing wilderness tap target")
	entry.row.Activated.fire()
	assert(compact.pins.selected == entry.site and not d.frame.Visible and not compact.panel.Visible, "wrong GPS stop")
	d.stops[1].row.Activated.fire()
	assert(compact.pins.selected == entry.site, "hidden route changed GPS")
end
ledger:SetAttribute("loadedPoint", rb.Vector3.new(0, 0, -8192))
scout.flip()
assert(scout.panel.Visible and scout.pickupRoute.Visible and scout.pickup.Position.Y.Offset == 49, "stale pickup on reopen")
assert(scout.pickup.Position.Y.Offset - 5 + scout.pickupTag.Position.Y.Offset >= 49, "pickup covered map shortcuts")
local recovery = choose(scout, "pickupRoute")
assert(not recovery.hub and recovery.buyerHub, "pickup inherited buyer driveway")
ledger:SetAttribute("loadedPoint", rb.Vector3.new(500, 0, 90))
ledger:SetAttribute("loadedDriver", nil)
ledger:SetAttribute("recallSeconds", 20)
ledger:SetAttribute("freightRevision", 42)
scout.track(ledger)
assert(scout.pins.selected == recovery and recovery.x == 500 and recovery.z == 90, "lost moving target")
assert(recovery.quote == "Recall to Strawn in 20s if clear" and scout.pickupRoute.Text:find("E 500 N %-90"), "abandoned pickup")
ledger:SetAttribute("recallSeconds", 0)
scout.track(ledger)
assert(recovery.quote:find("Clear Strawn bay"), "occupied recall pad")
home = rb.Vector3.new(564, 0, 90)
scout.track(ledger)
assert(recovery.quote:find("move 65 studs"), "nearby driver blocking recall")
home = rb.Vector3.new(565, 0, 90)
scout.track(ledger)
assert(recovery.quote:find("Clear Strawn bay"), "driver cleared pickup radius")
home = rb.Vector3.zero
ledger:SetAttribute("recallSeconds", nil)
ledger:SetAttribute("loadedPoint", home)
scout.track(ledger)
assert(recovery.quote == "No driver / Recall inactive", "returned pickup")
scout.panel.Visible = true
ledger:SetAttribute("manifestRevision", 32)
scout.pickupRoute.Activated.fire()
assert(not scout.pins.selected and scout.panel.Visible, "stale GPS click accepted for replacement load")
local replacement = choose(scout, "pickupRoute")
assert(replacement ~= recovery and driver.pins.selected == shipment, "replacement disrupted buyer")
ledger:SetAttribute("truck", 2)
scout.update()
assert(not scout.pins.selected, "truck switch retained recovery GPS")
local otherTruck = choose(scout, "pickupRoute")
ledger:SetAttribute("recallSeconds", 7)
scout.track(ledger)
assert(otherTruck.quote:find("Perdido"), "second truck has wrong home")
ledger:SetAttribute("recallSeconds", nil)
ledger:SetAttribute("recallState", "occupied")
scout.track(ledger)
assert(otherTruck.quote:find("Passenger aboard"), "occupied truck shown as parked")
ledger:SetAttribute("recallSeconds", 0)
ledger:SetAttribute("loadedPoint", rb.Vector3.new(3986, 22, 923))
ledger:SetAttribute("recallState", "blocked")
scout.track(ledger)
assert(otherTruck.quote:find("Clear Perdido bay / Retrying"), "bay obstacle not explained")
ledger:SetAttribute("recallSeconds", nil)
ledger:SetAttribute("recallState", "home")
local bay = rb.Vector3.new(slots[5].x - 46, 20, slots[5].z - 37)
ledger:SetAttribute("loadedPoint", bay)
scout.track(ledger)
assert(otherTruck.quote == "Parked at Perdido / Cargo aboard", "unclear loaded return")
assert(scout.pins.selected == otherTruck and otherTruck.x == bay.X and otherTruck.z == bay.Z, "lost Perdido return GPS")
ledger:SetAttribute("truck", 0)
scout.update()
assert(not scout.pins.selected and not scout.pickup.Visible and not scout.pickupRoute.Visible, "sale retained pickup")
assert(scout.panel.Size.Y.Offset == 628, "empty truck kept pickup row")
driver.update()
assert(not driver.freight.Visible and not driver.pins.selected, "delivered route retained")
ledger:SetAttribute("truck", 2)
driver.update()
scout.update()
choose(scout, "pickupRoute")
driver.panel.Visible = true
ledger:SetAttribute("freight", 0)
scout.track(ledger)
assert(not scout.pins.selected, "cancelled pickup still tracked")
ledger:SetAttribute("loadedPoint", nil)
driver.freight.Activated.fire()
assert(not driver.pins.selected and driver.panel.Visible, "stale freight selected")
print("PASS opt-in pickup directions, passenger independence, sale and stale route removal")
ledger:SetAttribute("market", 2)
driver.shop.fire(1)
assert(not driver.pins.selected, "locked shop")
driver.shop.fire(2)
local counter = driver.pins.selected
assert(counter and counter.hub == 2 and counter.x == 4212 and not driver.panel.Visible, "unstreamed counter")
ledger:SetAttribute("goodsLabel2", "12 ammo")
ledger:SetAttribute("goodsPrice2", 7)
driver.update()
assert(counter.quote == nil, "partial replication invented stock")
ledger:SetAttribute("goodsLeft2", 2)
driver.update()
assert(counter.quote == "12 ammo / 7 Caps / 2 left", "stale initial quote")
ledger:SetAttribute("goodsPrice2", 6)
ledger:SetAttribute("goodsDiscount2", 1)
ledger:SetAttribute("goodsLeft2", 1)
driver.update()
assert(counter.quote == "12 ammo / 6 Caps (-1) / 1 left", "missed repricing or partner sale")
ledger:SetAttribute("goodsLeft2", 0)
driver.update()
assert(counter.quote == "12 ammo / SOLD OUT" and driver.pins.selected == counter, "lost sold out route")
ledger:SetAttribute("goodsLeft2", 2)
ledger:SetAttribute("counter2", rb.Vector3.new(4240, 4, 3927))
driver.update()
assert(counter.quote == "12 ammo / 6 Caps (-1) / 2 left", "missed restock")
assert(counter.x == 4240 and counter.z == 3927 and passenger.pins.selected == other, "late counter position")
ledger:SetAttribute("market", 0)
driver.update()
assert(not driver.pins.selected, "stale counter after restore")
driver.panel.Visible = true
print("PASS shop GPS, streaming, relock and independent player selection")

-- No district geometry or marker exists when the restored camp first boots.
survey:SetAttribute("InProgress_mission", nil)
survey:SetAttribute("Job_mission", nil)
survey:SetAttribute("Job_wattz", nil)
ledger:SetAttribute("Resume_wattz", true)
local restored = createMap()
assert(choose(restored, "header") == slots[3], "restored district hidden before streaming")
camp:SetAttribute("remaining", 4)
assert(choose(restored, "header") == slots[1], "saved job overrode siege")
camp:SetAttribute("remaining", 0)
survey:SetAttribute("InProgress_wattz", "Back Order")
survey:SetAttribute("Job_wattz", rb.Vector3.new(slots[3].x + 135, 10, slots[3].z - 20))
assert(
	choose(restored, "header") == slots[3] and restored.header.Text == "RESUME  /  BACK ORDER",
	"no precise handover"
)
survey:SetAttribute("Job_wattz", nil)
survey:SetAttribute("InProgress_wattz", nil)
ledger:SetAttribute("Resume_wattz", nil)
restored.refresh(home)
assert(not restored.header.AutoButtonColor, "completed route still offered")
print("PASS restored district directions through late assembly, siege interruption and completion")

ledger:SetAttribute("day", 1)
ledger:SetAttribute("caps", 0)
restored.refresh(home)
assert(not restored.header.AutoButtonColor, "partial ledger suggested trade")
ledger:SetAttribute("sold", 0)
restored.refresh(home)
assert(restored.pins.selected == slots[3], "first trade diverted a player")
assert(choose(restored, "header") == slots[8], "missing first market route")
ledger:SetAttribute("Resume_wattz", true)
assert(choose(restored, "header") == slots[3], "trade displaced unfinished work")
ledger:SetAttribute("Resume_wattz", nil)
restored.panel.Visible = true
restored.refresh(home)
ledger:SetAttribute("market", 1)
restored.header.Activated.fire()
assert(restored.panel.Visible and restored.pins.selected == slots[3], "stale taxi offer")
local desk = choose(restored, "header")
assert(desk.key == "roundhouse" and desk ~= slots[1], "missing dedicated trade desk route")
local gps = require("../cab/Route")
local at = gps.arrival(rb.Vector3.new(-30, 0, 77), false, true)
assert(at.x == -41 and at.z == 74 and gps.arrival(rb.Vector3.new(-30, 0, 77), false).name == "Workshop", "wrong desk or default arrival")
camp:SetAttribute("remaining", 2)
assert(choose(restored, "header") == slots[1], "trade displaced siege")
camp:SetAttribute("remaining", 0)
for day = 2, 3 do
	ledger:SetAttribute("day", day)
	ledger:SetAttribute("market", 0)
	assert(choose(restored, "header") == slots[8], "lost first trade after siege")
	for _, mask in { 1, 2, 4, 8, 6 } do
		ledger:SetAttribute("market", mask)
		assert(choose(restored, "header") == desk, "missing desk after opening market " .. mask)
	end
end
for key, value in { freight = 1, caps = 3, day = 4, sold = 1 } do
	assert(choose(restored, "header") == desk, "lost desk before " .. key)
	local prior = ledger:GetAttribute(key)
	ledger:SetAttribute(key, value)
	restored.refresh(home)
	assert(not restored.header.AutoButtonColor and not restored.pins.selected, "stale desk after " .. key)
	ledger:SetAttribute(key, prior)
end
restored.panel.Visible = true
restored.pins.selected = slots[3]
ledger:SetAttribute("market", 0)
restored.refresh(home)
ledger:SetAttribute("Resume_loop", true)
restored.header.Activated.fire()
assert(restored.panel.Visible and restored.pins.selected == slots[3], "taxi click accepted a different job at Last Exit")
ledger:SetAttribute("Resume_loop", nil)
local shortcut = restored.firstMarket
assert(shortcut.Name == "FirstMarketRoute" and shortcut.Parent.Name == "CountyMap", "missing desk shortcut")
ledger:SetAttribute("day", 4)
for key, value in { market = 4, freight = 2, active = 1 } do
	ledger:SetAttribute(key, value)
	shortcut.Event.fire()
	assert(restored.panel.Visible and restored.pins.selected == slots[3], "stale desk request during " .. key)
	ledger:SetAttribute(key, 0)
end
camp:SetAttribute("remaining", 1)
shortcut.Event.fire()
assert(restored.panel.Visible and restored.pins.selected == slots[3], "desk overrode siege")
camp:SetAttribute("remaining", 0)
shortcut.Event.fire()
assert(not restored.panel.Visible and restored.pins.selected == slots[8], "missing explicit taxi directions")
print("PASS first market through day three, all buyers, stale taxi, job priority, payout and desk shortcut")

-- Run the actual HUD iteration on demand. Only the outer timer is replaced.
do
	local prompts = { Enabled = true, PromptShown = signal(), PromptHidden = signal() }
	services.ProximityPromptService = prompts
	local new = env.Instance.new
	env.Instance.new = function(kind)
		local widget = new(kind)
		widget.FindFirstChildOfClass = function()
			return nil
		end
		function widget:IsDescendantOf(root)
			local node = self.Parent
			while node do
				if node == root then
					return true
				end
				node = node.Parent
			end
			return false
		end
		widget.Visible = true
		widget.Destroying = signal()
		widget.Destroying.Once = widget.Destroying.Connect
		return widget
	end
	local h = {}
	services.Players.LocalPlayer.FindFirstChild = function() end
	services.Players.LocalPlayer.Character.FindFirstChildOfClass = function()
		return h
	end
	local source = client:gsub("while gui%.Parent do", "local function step()")
	source = source:gsub("task%.wait%(0%.2%)%s*end%s*$", "end\nreturn step, destinations, guide, status, gui, flip, escortRoute, directory")
	local step, targets, guide, status, gui, flipMap, escortRoute, directory = luau.load(source, { environment = env })()
	local body = rb.Instance.new("Model")
	local cab = rb.Instance.new("VehicleSeat")
	cab.Name, cab.MaxSpeed, cab.CFrame, cab.Parent = "Cab", 40, rb.CFrame.identity, body
	body:SetAttribute("FleetUpgrade", "Hauler")
	local rear = rb.Instance.new("Seat")
	rear.Name, rear.Parent = "Passenger", body
	rear.CFrame = rb.CFrame.lookAt(rb.Vector3.new(6, 0, 12), rb.Vector3.new(5, 0, 13))
	targets.selected = { name = "Nearby", x = 20, z = 0 }
	h.SeatPart = cab
	step()
	local turn = guide.Text
	assert(turn:find("\n", 1, true) and guide.Size.Y.Offset == 52, "narrow GPS legibility")
	assert(guide.Visible and turn:find("RIGHT   20 studs", 1, true), "cab turn")
	assert(status.Visible and status.Text:find("HAULER MAX 40", 1, true), "driver dashboard")
	h.SeatPart = rear
	step()
	assert(guide.Text == turn and not prompts.Enabled and status.Text:find("PASSENGER"), "rear seat disagreed")
	body:SetAttribute("RunText", "Gate 2")
	body:SetAttribute("RunStart", serverTime - 3)
	step()
	assert(status.Text:find("PASSENGER") and status.Text:find("3.0s  /  Gate 2", 1, true), "lost race timer")
	body:SetAttribute("Obstacle", "Slope")
	step()
	assert(status.Text:find("PASSENGER") and status.Text:find("Rough ground"), "lost slope warning")
	body:SetAttribute("Obstacle", nil)
	body:SetAttribute("RunText", nil)
	cab.Parent = nil
	step()
	assert(guide.Text:find("TURN BACK") and status.Visible, "no passenger guidance before cab streams")
	rear.Parent = nil
	step()
	assert(not status.Visible and prompts.Enabled and guide.Text:find("E   20 studs", 1, true), "seat streamed out")
	cab.Parent, rear.Parent = body, body
	step()
	assert(not prompts.Enabled and guide.Text == turn, "reboard")
	-- The driver can be inside the escort radius while a passenger is outside.
	-- Commerce pays against character positions, including when seated.
	ledger:SetAttribute("caravan", rb.Vector3.zero)
	ledger:SetAttribute("escortPoint", rb.Vector3.new(0, 0, -95))
	ledger:SetAttribute("escortSeconds", 12)
	flipMap()
	escortRoute.Activated.fire()
	home = rb.Vector3.new(0, 0, 6)
	step()
	assert(guide.Text:find("Escort") and not guide.Text:find("WAIT HERE"), "passenger outside payout radius")
	home = rb.Vector3.new(0, 0, 5)
	step()
	assert(guide.Text:find("WAIT HERE") and guide.Text:find("100 studs"), "passenger at payout boundary")
	ledger:SetAttribute("manifestRevision", 52)
	ledger:SetAttribute("escortLeg", 1)
	step()
	assert(targets.selected == nil, "restore kept old route")
	flipMap()
	escortRoute.Activated.fire()
	step()
	assert(guide.Text:find("FACE HOME"), "turnaround cue")
	ledger:SetAttribute("escortPoint", rb.Vector3.new(0, 0, 455))
	ledger:SetAttribute("escortLeg", 2)
	step()
	assert(targets.selected and targets.selected.z == 455 and targets.selected.leg == 2, "second pass GPS")
	ledger:SetAttribute("manifestRevision", 53)
	step()
	assert(not targets.selected, "different trip stole GPS")
	home = rb.Vector3.zero
	local pad, selection = services.UserInputService, services.GuiService
	pad.PreferredInput = rb.Enum.PreferredInput.Gamepad
	gui.AbsoluteSize = rb.Vector2.new(1280, 720)
	local function press(code, used)
		pad.InputBegan.fire({ KeyCode = rb.Enum.KeyCode[code] }, used)
	end
	h.SeatPart = nil
	step()
	local locker = { GamepadKeyCode = rb.Enum.KeyCode.DPadDown }
	prompts.PromptShown.fire(locker)
	press("DPadDown", false)
	assert(not directory.frame.Visible, "map stole locker input")
	prompts.PromptHidden.fire(locker)
	press("DPadDown", true)
	assert(not directory.frame.Visible, "consumed shortcut")
	press("DPadDown", false)
	step()
	assert(directory.frame.Visible and selection.SelectedObject == directory.layer and not prompts.Enabled, "missing controller focus")
	local row = directory.layer.NextSelectionDown
	local seen = 0
	while row and row ~= directory.exit and seen < 80 do
		assert(row.Visible and row.NextSelectionUp.NextSelectionDown == row, "broken route traversal")
		row = row.NextSelectionDown
		seen += 1
	end
	assert(row == directory.exit and seen >= #slots + 5, "inaccessible routes")
	press("ButtonB", true)
	step()
	assert(not directory.frame.Visible and not selection.SelectedObject and prompts.Enabled, "back stranded focus")
	local save = { Enabled = true }
	services.Players.LocalPlayer.FindFirstChild = function()
		return { FindFirstChild = function(_, name)
			return if name == "Checkpoints" then save else nil
		end }
	end
	step()
	press("DPadDown", false)
	assert(not prompts.Enabled and not directory.frame.Visible, "save picker lost shortcut priority")
	save.Enabled = false
	h.SeatPart = cab
	press("DPadDown", false)
	directory.layer.Activated.fire()
	local last = directory.exit.NextSelectionUp
	selection.SelectedObject = last
	last.Activated.fire()
	step()
	assert(targets.selected == pins[#pins] and not selection.SelectedObject and not prompts.Enabled, "driving route handoff")
	press("DPadDown", false)
	pad.PreferredInput = rb.Enum.PreferredInput.KeyboardAndMouse
	step()
	assert(not selection.SelectedObject and not directory.frame.Visible, "gamepad unplug left selection")
	press("M", false)
	gui.Destroying.fire()
	assert(prompts.Enabled, "boarding prompts not restored")
	body:Destroy()
	print("PASS driver and passenger turns, obstacle and race priority, partial vehicle streaming and exit")
end
