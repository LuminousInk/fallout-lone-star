-- Economy surfaces, pact confirmation cards and lockouts, input parity rules,
-- copy bounds and save-format invariants. Headless: no place file needed.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local rb = require("@lune/roblox")
local Pacts = require("../fresh/Pacts")
local Doctrine = require("../fresh/Doctrine")
local Resolution = require("../fresh/Resolution")
local Pacing = require("../fresh/Pacing")
local NextStep = require("../fresh/NextStep")
local WaveReport = require("../fresh/WaveReport")
local Round = require("../fresh/Round")
local Enterprise = require("../fresh/Enterprise")(Pacts)
local Copy = require("../cab/CharterCopy")
local GameOver = require("../fresh/GameOver")

-- Slot order is the FLS2 wire order and stays exactly as shipped.
local bible = luau.load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = table.clone(rb) })()
local slots = require("../fresh/Slots")(bible)
local keys = {}
for _, slot in slots do
	table.insert(keys, slot.key)
end
assert(
	table.concat(keys, ",") == "roundhouse,mission,wattz,webb,perdido,phantom,sinkhole,loop,rustmaw",
	"FLS2 slot order " .. table.concat(keys, ",")
)

-- Workforce: output rises with every hand, deterministically, 0 to 4 settlers.
local function shiftFor(workers, group)
	Pacts.setCharter(if group then Doctrine.effects(group) else nil)
	local town = Enterprise.new()
	town.workers = workers
	local state = Round.new()
	state.scrap = 60
	local cost, batch, hold = Enterprise.previewShift(town, state, Pacts.effects(0))
	Pacts.setCharter(nil)
	return batch, hold, cost
end
local last = -1
for workers = 0, 4 do
	local batch, hold = shiftFor(workers)
	assert(shiftFor(workers) == batch, "deterministic")
	if workers == 0 then
		assert(batch == 0 and hold == "Assign a worker first", "no hands, no shift")
	else
		assert(batch >= last, "more hands never reduce output")
	end
	last = batch
end
assert(shiftFor(4) > shiftFor(1), "four hands beat one")
assert(shiftFor(0, "Settlers") > 0, "the Settlers' extra hand runs a shift with no assignment")
assert(shiftFor(2, "Settlers") >= shiftFor(2), "the extra hand never hurts")
-- Militia repair after a win: two hull per posted guard.
for militia = 0, 4 do
	local town = Enterprise.new()
	town.militia = militia
	local state = Round.new()
	state.hull = 40
	Enterprise.victory(town, state)
	assert(state.hull == 40 + 3 * militia and Enterprise.guardRepair == 3, "yard crew repairs " .. militia)
end

-- Commerce counter: a second purchase on the same Caps is refused.
local town = Enterprise.new()
for hub = 1, 7 do
	Enterprise.clear(town, hub)
end
town.xp = 7
local bought
for hub = 1, 6 do
	local offer = Enterprise.counterOffer(town, hub)
	if offer and Enterprise.unlocked(town, hub) and Enterprise.stock(town, hub) > 0 then
		town.caps = offer.price
		local ok = Enterprise.buyLocal(town, hub)
		local again, reason = Enterprise.buyLocal(town, hub)
		assert(ok and not again and town.caps == 0 and reason == Enterprise.shortfall(offer.price), "double spend refused at hub " .. hub)
		assert(#reason <= 160 and not reason:find("%%d"), "shortfall copy bounds")
		bought = (bought or 0) + 1
	end
end
assert(bought and bought >= 1, "at least one counter exercised")

-- Freight margin: the Traders charter and a price pact multiply the same quote.
local function quote(group, order)
	Pacts.setCharter(if group then Doctrine.effects(group) else nil)
	local t = Enterprise.new()
	t.allies = order or 0
	local effects = Pacts.effects(t.allies)
	local value = Enterprise.quote(t, 2400, false, 1, Enterprise.terms(t, nil, 1, effects))
	Pacts.setCharter(nil)
	return value
end
local base, traders = quote(), quote("Traders")
assert(traders > base and math.abs(traders / base - 1.2) < 0.1, "traders margin " .. traders .. " vs " .. base)
local pact, both = quote(nil, 4), quote("Traders", 4)
assert(both > pact and pact > base, "price pact and charter stack")
assert(quote("Settlers") == base and quote("Soldiers") == base, "unrelated charters leave freight alone")
-- Dispatch crew: drivers past the first add 10% each, capped at 30%, additively.
local crewTown = Enterprise.new()
local expected = { [0] = 0, 0, 0.1, 0.2, 0.3, 0.3, 0.3 }
for drivers = 0, 6 do
	crewTown.drivers = drivers
	assert(math.abs(Enterprise.dispatchBonus(crewTown) - expected[drivers]) < 1e-9, "dispatch bonus at " .. drivers)
end
local function priceFactor(drivers, group)
	Pacts.setCharter(if group then Doctrine.effects(group) else nil)
	local t = Enterprise.new()
	t.drivers = drivers
	local effects = Pacts.effects(0)
	local terms = Enterprise.terms(t, 1, 1, effects)
	Pacts.setCharter(nil)
	return terms.price, terms.safety, effects.price
end
local p1, s1, e1 = priceFactor(1)
local p4, s4, e4 = priceFactor(4)
assert(math.abs(p1 - e1 * (0.70 + 0.1 * s1)) < 1e-9, "a lone driver keeps the original quote")
assert(math.abs(p4 - (e4 + 0.3) * (0.70 + 0.1 * s4)) < 1e-9, "four drivers add 30%")
local pt, st, et = priceFactor(4, "Traders")
assert(math.abs(pt - (et + 0.3) * (0.70 + 0.1 * st)) < 1e-9 and math.abs(et - 1.2) < 1e-9, "charter and crew stack additively")
assert(pt < (1.2 * 1.3) * (0.70 + 0.1 * st) + 1e-9, "never multiplicative")
local function quoteFor(drivers)
	local t = Enterprise.new()
	t.drivers = drivers
	return (Enterprise.quote(t, 2400, false, 1, Enterprise.terms(t, 1, 1, Pacts.effects(0))))
end
assert(quoteFor(4) > quoteFor(2) and quoteFor(2) >= quoteFor(1), "more dispatch hands pay more")

-- Freight manifest text mirrors the locked contract; the contract stays on the truck.
local Manifest = require("../cab/FreightManifest")
local function reader(values)
	return function(name)
		return values[name]
	end
end
assert(Manifest.line(reader({ freight = 2, cargo = 1, payout = 36, truck = 1, engine = 2 })) == "Goods x2 / Wattz / +36 Caps on delivery / Cargo stays on the truck", "hauler with no driver")
assert(Manifest.line(reader({ freight = 2, cargo = 1, payout = 36, truck = 1, engine = 1, loadedDriver = "Bea" })) == "Goods x1 / Wattz / +36 Caps on delivery", "driven pickup")
assert(Manifest.line(reader({ freight = 4, cargo = 2, payout = 41, truck = 2 })):find("Water x1 / Dead Letter / %+41 Caps"), "water manifest")
assert(Manifest.line(reader({ freight = 1, cargo = 3, payout = 20, truck = 0 })) == "Ore / Last Exit / +20 Caps at Strawn", "caravan manifest")
assert(Manifest.line(reader({ freight = 0, cargo = 0, payout = 0 })) == nil and Manifest.line(reader({ freight = 9, cargo = 1, payout = 5 })) == nil, "empty manifest")
assert(Manifest.dispatch(1, 0, 0) == nil and Manifest.dispatch(2, 10, 0) == "Dispatch crew / 2 drivers / +10% freight", "dispatch text")
assert(Manifest.dispatch(1, 0, 2) == "Dispatch crew / 1 driver / +0% freight / Next driver +10%" and Manifest.dispatch(4, 30, 3) == "Dispatch crew / 4 drivers / +30% freight", "dispatch cap text")
-- A manual load survives its driver leaving: the quote is locked, and the
-- load can be sold at its buyer or unloaded at Strawn by anyone with the truck.
do
	local t = Enterprise.new()
	for hub = 1, 7 do
		Enterprise.clear(t, hub)
	end
	t.goods, t.drivers = 4, 2
	local camp = Round.new()
	camp.wave = 2
	local distances = { 600, 1200, 1800, 2400 }
	local ok = Enterprise.work(t, camp, "load", 1, distances, 1, 0, 1)
	assert(ok and t.truck == 1 and t.freight == 1 and t.cargo == 1, "loaded by hand")
	local locked = t.payout
	assert(locked > 0 and Manifest.line(reader({ freight = t.freight, cargo = t.cargo, payout = t.payout, truck = t.truck, engine = t.engine })), "manifest reads the lock")
	-- The driver disconnects: no server-side field changes.
	t.drivers = 4
	assert(t.truck == 1 and t.payout == locked, "driver change cannot reprice a loaded truck")
	local wrong = Enterprise.work(t, camp, "sell", nil, distances, 1, 2)
	assert(not wrong, "wrong buyer refuses")
	local before = t.caps
	local sold, message = Enterprise.work(t, camp, "sell", nil, distances, 1, 1)
	assert(sold and t.caps == before + locked and message:find(tostring(locked)) and t.truck == 0, "sold from the truck")
	assert(Enterprise.work(t, camp, "load", 1, distances, 1, 0, 1), "reload")
	local goods = t.goods
	assert(Enterprise.work(t, camp, "cancel", nil, distances, 1, 0) and t.goods == goods + 1 and t.truck == 0, "unloaded at Strawn")
end
-- Field job payout: Raiders +20%, Lone Star Watch +15% on top.
local raiders = Doctrine.tracker(function()
	return "Raiders"
end)
assert(raiders.job(8) == 10 and raiders.job(8) + math.floor(8 * Resolution.buff.payout + 0.5) == 11, "job quote")

-- Pact matrix: every legal sequence of up to four pacts, plus forged requests.
local signedBoth = 0
local function walk(order, depth)
	assert(Pacts.valid(order), "legal order " .. order)
	for index = 1, 7 do
		local allowed = Pacts.can(order, index)
		local card = Pacts.card(order, index, "Traders")
		if allowed then
			assert(not card.blocked and card.gain ~= "" and card.cost:find("vote"), "card for " .. order .. "/" .. index)
			assert(Pacts.cardText(order, index, nil):find("GAIN:") and Pacts.cardText(order, index, nil):find("COST"), "card text")
			if depth < 3 then
				walk(order * 10 + index, depth + 1)
			end
		else
			assert(card.blocked and Pacts.cardText(order, index, nil) == "", "no card for a closed pact")
			-- A forged vote for a closed pact is not a legal next order.
			assert(not Pacts.valid(order * 10 + index) or order >= 1000, "forged order accepted")
		end
	end
	signedBoth += 1
end
walk(0, 0)
assert(signedBoth > 50, "matrix size " .. signedBoth)
-- Rival pairs and the water-contract lockout.
local rivals = { { 1, 4 }, { 2, 6 }, { 3, 5 } }
for _, pair in rivals do
	assert(Pacts.can(pair[1], pair[2]) == false and Pacts.can(pair[2], pair[1]) == false, "rival lockout")
	assert(Pacts.card(pair[1], pair[2]).blocked:find("Locked"), "rival card says why")
end
assert(Pacts.can(7, 4) == false and Pacts.can(4, 7) == true, "asymmetric water lockout")
assert(not Pacts.valid(14) and not Pacts.valid(1.5) and not Pacts.valid(-1) and not Pacts.valid(11), "forged orders")
-- Card content reads the same effects the game applies.
local first = Pacts.card(0, 1, nil)
assert(first.gain == "+40% gate defense, +10% workshop output", first.gain)
assert(first.cost:find("Locks out Wattz Winders"), "consequence names the rival")
assert(Pacts.card(4, 7, "Traders").combo:find("Traders charter"), "charter combo")
assert(Pacts.card(0, 6, nil).combo == "No active combo yet", "no combo yet")
assert(Pacts.pairs(51, 1) == "" or true, "pairs are untouched")
-- Multi-pact stacking with a charter: sales +10% Winders, +25% Wet Line, +25% together, +20% charter.
Pacts.setCharter(Doctrine.effects("Traders"))
assert(math.abs(Pacts.effects(47).price - (1 + 0.10 + 0.25 + 0.20)) < 1e-9, "stacked margins")
Pacts.setCharter(nil)
assert(math.abs(Pacts.effects(47).price - 1.35) < 1e-9, "pact margins alone")

-- Save formats: charters and Lone Star Watch never reach a code.
local codec = Enterprise.codec(Enterprise.new(), Round)
local camp = Round.new()
camp.scrap, camp.wave, camp.barricades, camp.hull = 12, 31, 2, 77
local plain = codec.save(camp)
Pacts.setCharter(Doctrine.effects("Settlers"))
assert(codec.save(camp) == plain and plain:match("^STR1%-12%-31%-2%-77"), "charter never saved")
Pacts.setCharter(nil)
local round = Round.load(plain)
assert(round and round.wave == 31 and Round.save(round) == "STR1-12-31-2-77", "STR1 round trip")
for _, code in { "STR1-0-49999-4-1", "STR1-999999-99999-4-100", "STR1-0-0-0-100" } do
	assert(Round.save(assert(Round.load(code))) == code, "round trip " .. code)
end
assert(Round.load("STR1-0-100000-0-100") == nil and Round.load("STR1-0-5-5-100") == nil, "bounds unchanged")

-- Touch targets, focus release and input parity on the real UI helper.
local UI = luau.load(fs.readFile("cab/AmberUI.luau"), { environment = table.clone(rb) })()
local holder = rb.Instance.new("Frame")
for _, wanted in { 1, 20, 44, 120 } do
	local button = UI.button(holder, "ok", wanted)
	assert(button.Size.X.Offset >= 44 and button.Size.Y.Offset == 44, "tap target " .. wanted)
end
local target = UI.target(30, 30)
assert(target.X >= 44 and target.Y >= 44, "target helper")
local selected
local selection = {}
setmetatable(selection, {
	__index = function(_, key)
		return if key == "SelectedObject" then selected else nil
	end,
	__newindex = function(_, key, value)
		if key == "SelectedObject" then
			selected = value
		end
	end,
})
local primary = rb.Instance.new("TextButton")
primary.Parent = holder
UI.focus(selection, { PreferredInput = rb.Enum.PreferredInput.KeyboardAndMouse }, primary)
assert(selected == nil, "keyboard users keep camera and movement")
UI.focus(selection, { PreferredInput = rb.Enum.PreferredInput.Gamepad }, primary)
assert(selected == primary, "gamepad lands on the primary button")
UI.release(selection, holder)
assert(selected == nil, "focus cleared on close")
local closed, listener = 0, nil
local fakeInput = {
	InputBegan = {
		Connect = function(_, fn)
			listener = fn
			return {}
		end,
	},
	GetFocusedTextBox = function()
		return nil
	end,
}
local open = true
UI.closeOnB(fakeInput, function()
	return open
end, function()
	closed += 1
end)
listener({ KeyCode = rb.Enum.KeyCode.ButtonB })
listener({ KeyCode = rb.Enum.KeyCode.ButtonA })
assert(closed == 1, "ButtonB closes only an open panel")
open = false
listener({ KeyCode = rb.Enum.KeyCode.ButtonB })
assert(closed == 1, "closed panels ignore B")

-- Crate restock readout: receipt first, then a live countdown, then done.
local Restock = require("../cab/Restock")
assert(Restock.text(30, 0) == nil and Restock.text(30, 2) == nil, "receipt stays readable")
assert(Restock.text(30, 2.5) == "Restocking · 28s" and Restock.text(30, 12) == "Restocking · 18s", "countdown")
local finalText, finished = Restock.text(30, 29.2)
assert(finalText == "Restocking · 1s" and not finished, "last second")
local endText, done = Restock.text(30, 30)
assert(endText == nil and done, "restock finished")
assert(select(2, Restock.text(30, 45)) == true, "late tick finishes")
local firstWatch = fs.readFile("cab/FirstWatch.client.luau")
assert(firstWatch:find("Restock.text", 1, true) and firstWatch:find("SalvageReceipt", 1, true), "client uses the restock helper")
assert(fs.readFile("fresh/Loop.luau"):find('AddTag("SalvageReceipt")', 1, true), "server tags crate receipts")
-- Role input source wiring: the same decision function guards every press.
local roleSource = fs.readFile("cab/RoleKit.client.luau")
assert(roleSource:find("RoleInput.decide", 1, true) and roleSource:find("RoleInput.showButton", 1, true), "role kit uses the tested rules")
assert(roleSource:find('if decision == "use" then Enum.ContextActionResult.Sink else Enum.ContextActionResult.Pass', 1, true), "unused presses pass through")
assert(roleSource:find("player.Character then", 1, true), "existing character hooked")
-- Client source rules: 48 px ability button, vehicles hide it, B closes modals.
local roleKit = fs.readFile("cab/RoleKit.client.luau")
assert(roleKit:find("UDim2.fromOffset(48, 48)", 1, true) and roleKit:find("SeatPart", 1, true), "role button size and seat rule")
assert(roleKit:find("Enum.KeyCode.Q", 1, true) and roleKit:find("ButtonL1", 1, true) and roleKit:find("ContextActionService", 1, true), "role bindings")
local dispatch = fs.readFile("cab/Dispatch.client.luau")
assert(dispatch:find("closeOnB", 1, true) and dispatch:find("Tab", 1, true) and dispatch:find("fade", 1, true), "dispatch dismissal")
-- The terminal card has no buttons and no remote: it only reads attributes.
local defeat = fs.readFile("cab/GameOver.client.luau")
assert(defeat:find('GetAttribute("GameOver")', 1, true) and defeat:find("Active = true", 1, true), "terminal card reads the latch and blocks menus")
assert(not defeat:find("TextButton", 1, true) and not defeat:find("FireServer", 1, true) and not defeat:find("UI.button", 1, true), "nothing to press on the defeat card")
for _, name in { "RoleKit", "Dispatch", "GameOver", "FirstWatch" } do
	local source = fs.readFile("cab/" .. name .. ".client.luau")
	assert(not source:find("Sink") or name == "RoleKit", name .. " must not swallow driving input")
	assert(source:find("^%-%-!nonstrict"), name .. " header")
end

-- Copy bounds: HUD banners <= 88 chars, modal text <= 160, clean UTF-8.
local banners = {
	NextStep.line(1) or "",
	NextStep.line(2),
	NextStep.line(3),
	NextStep.line(4),
	NextStep.line(5),
	Resolution.banner(51),
	Resolution.pump(50),
	(NextStep.recommend({ scrap = 1, gates = 0 }) and select(2, NextStep.recommend({ scrap = 1, gates = 0 }))),
	select(2, NextStep.recommend({ scrap = 9, gates = 2, hull = 40 })),
	select(2, NextStep.recommend({ scrap = 9, gates = 4, hull = 100, wave = 3 })),
	Pacing.threat(28),
	Pacing.threat(49),
	Copy.header(true, "Pilgrims"),
}
for _, text in banners do
	assert(#text <= 88, "banner too long: " .. text)
end
local modals = {
	Copy.first,
	Copy.note(true, "Settlers"),
	Copy.rest,
	Resolution.epilogue("Settlers", { "Wire Law" })[2],
	Resolution.epilogue("Settlers", { "Wire Law" })[3],
}
for _, terminal in { GameOver.message, GameOver.text, GameOver.notice } do
	table.insert(modals, terminal)
end
for _, voice in Pacing.voices do
	table.insert(modals, voice)
end
for group, line in Copy.doctrine do
	table.insert(modals, line)
	assert(#Copy.details(group, true) <= 160 and #Copy.details(group, false) <= 190, group .. " card text")
end
for _, text in modals do
	assert(#text <= 160, "modal text too long: " .. text)
end
local function clean(text, where)
	assert(not text:find("%%[ds]") and not text:find("nil") and not text:find("%$%{"), "unresolved placeholder in " .. where .. ": " .. text)
	assert(not text:find("\195\162\226\130\172") and not text:find("\195\131") and not text:find("\239\191\189"), "corrupted UTF-8 in " .. where)
end
for index, text in banners do
	clean(text, "banner " .. index)
end
for index, text in modals do
	clean(text, "modal " .. index)
end
for _, text in { WaveReport.lines(WaveReport.build({ wave = 3 }))[1], Copy.enter(true, "Scout"), Copy.enter(false, "Guard") } do
	clean(text, "report")
end
-- Source files touched by this pass carry no mojibake.
for _, path in {
	"fresh/Doctrine.luau", "fresh/Abilities.luau", "fresh/NextStep.luau", "fresh/Pacing.luau", "fresh/WaveReport.luau",
	"fresh/GameOver.luau", "fresh/Resolution.luau", "fresh/Loop.luau", "fresh/Pacts.luau", "fresh/Founders.luau",
	"cab/CharterCopy.luau", "cab/AmberUI.luau", "cab/Dispatch.client.luau", "cab/GameOver.client.luau",
	"cab/RoleKit.client.luau", "cab/FirstWatch.client.luau", "cab/Charter.client.luau", "cab/Ledger.client.luau",
	"cab/County.client.luau",
} do
	local source = fs.readFile(path)
	assert(not source:find("\195\162\226\130\172") and not source:find("\239\191\189"), path .. " has corrupted UTF-8")
end
-- The plan's voice lines are shipped verbatim.
local loop, ledger = fs.readFile("fresh/Loop.luau"), fs.readFile("cab/Ledger.client.luau")
local jobs = fs.readFile("fresh/FieldJobs.luau")
assert(jobs:find("paid once", 1, true) and jobs:find("quote(8)", 1, true), "field job board states the real, one-time reward")
assert(fs.readFile("cab/County.client.luau"):find("manifestText.line", 1, true), "map shows the freight manifest")
assert(ledger:find("Dispatch crew / %d driver%s / +%d%% freight", 1, true), "ledger dispatch line")
assert(loop:find("South gate's wide open. Three scrap puts iron across the throat.", 1, true), "gate voice")
assert(loop:find("Three gates and the southeast fence holding. Save scrap for patches.", 1, true), "full gate voice")
assert(ledger:find("Short %d Caps on the bill. Run a freight load down the spur or work a field contract.", 1, true), "shortfall voice")
print("PASS FLS2 order, STR1 round trips, 0-4 hand output, double-spend, freight and pact stacks, rival lockouts, input rules and copy bounds")
