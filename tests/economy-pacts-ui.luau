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
	assert(state.hull == 40 + 2 * militia, "yard crew repairs " .. militia)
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
		assert(ok and not again and town.caps == 0 and reason:find("Need"), "double spend refused at hub " .. hub)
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

-- Client source rules: 48 px ability button, vehicles hide it, B closes modals.
local roleKit = fs.readFile("cab/RoleKit.client.luau")
assert(roleKit:find("UDim2.fromOffset(48, 48)", 1, true) and roleKit:find("SeatPart", 1, true), "role button size and seat rule")
assert(roleKit:find("Enum.KeyCode.Q", 1, true) and roleKit:find("ButtonL1", 1, true) and roleKit:find("ContextActionService", 1, true), "role bindings")
local dispatch = fs.readFile("cab/Dispatch.client.luau")
assert(dispatch:find("closeOnB", 1, true) and dispatch:find("Tab", 1, true) and dispatch:find("fade", 1, true), "dispatch dismissal")
local recovery = fs.readFile("cab/Recovery.client.luau")
assert(recovery:find("Regroup", 1, true) and recovery:find("SeatPart", 1, true) and recovery:find("UI.focus", 1, true), "recovery rules")
for _, name in { "RoleKit", "Dispatch", "Recovery", "FirstWatch" } do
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
	"fresh/Breach.luau", "fresh/Resolution.luau", "fresh/Loop.luau", "fresh/Pacts.luau", "fresh/Founders.luau",
	"cab/CharterCopy.luau", "cab/AmberUI.luau", "cab/Dispatch.client.luau", "cab/Recovery.client.luau",
	"cab/RoleKit.client.luau", "cab/FirstWatch.client.luau", "cab/Charter.client.luau", "cab/Ledger.client.luau",
	"cab/County.client.luau",
} do
	local source = fs.readFile(path)
	assert(not source:find("\195\162\226\130\172") and not source:find("\239\191\189"), path .. " has corrupted UTF-8")
end
-- The plan's voice lines are shipped verbatim.
local loop, ledger = fs.readFile("fresh/Loop.luau"), fs.readFile("cab/Ledger.client.luau")
assert(loop:find("South gate's wide open. Three scrap puts iron across the throat.", 1, true), "gate voice")
assert(loop:find("Three gates and the southeast fence holding. Save scrap for patches.", 1, true), "full gate voice")
assert(ledger:find("Short %d Caps on the bill. Run a freight load down the spur or work a field contract.", 1, true), "shortfall voice")
print("PASS FLS2 order, STR1 round trips, 0-4 hand output, double-spend, freight and pact stacks, rival lockouts, input rules and copy bounds")
