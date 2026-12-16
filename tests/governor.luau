local rb = require("@lune/roblox")
local root = rb.Instance.new("Folder")
local install = require("./helpers/governor-relay")
local relay = install(root)
local yard = relay.yard
assert(root:GetAttribute("GovernorStage") == "recover" and not relay.panel.Enabled, "Initial stage")
relay.deliver("B")
assert(relay.paid() == 0, "Early grant")
-- Simulate queued callbacks after a prompt was cancelled or detached.
relay.crate.Enabled = false
relay.recover("A")
assert(root:GetAttribute("GovernorStage") == "recover" and not relay.panel.Enabled, "Cancelled recovery")
relay.crate.Enabled = true
local carrier = rb.Instance.new("Folder")
relay.recover(carrier)
relay.recover("B")
carrier:Destroy()
local function observe()
	return root:GetAttribute("GovernorStage"), relay.panel.Parent.Governor.TextLabel.Text
end
local stage, hint = observe()
assert(stage == "deliver" and hint == "No. 6 • Fit governor here", "late join after carrier leaves")
assert(root:GetAttribute("GovernorStage") == "deliver" and not relay.crate.Enabled and relay.panel.Enabled, "Key relay")
local mount = relay.panel.Parent
relay.panel.Parent = nil
relay.deliver("B")
assert(relay.paid() == 0 and root:GetAttribute("GovernorStage") == "deliver", "Detached control paid out")
relay.panel.Parent = mount
relay.panel.Enabled = false
relay.deliver("B")
assert(relay.paid() == 0 and root:GetAttribute("GovernorStage") == "deliver", "Cancelled delivery")
relay.panel.Enabled = true
relay.deliver("B")
relay.deliver("C")
relay.recover("D")
assert(
	root:GetAttribute("GovernorStage") == "online" and not relay.panel.Enabled and relay.paid() == 8,
	"Duplicate grant"
)
stage, hint = observe()
assert(stage == "online" and hint == "No. 6 • Reactor online", "late join after handoff")
assert(relay.crate.Parent.Governor.TextLabel.Text == "Strawn power restored", "Stale pickup marker")
local soloRoot = rb.Instance.new("Folder")
local solo = install(soloRoot)
solo.recover("A")
solo.deliver("A")
solo.deliver("A")
assert(soloRoot:GetAttribute("GovernorStage") == "online" and solo.paid() == 8, "Solo handoff")
local function checkPower(site)
	local lights, glass, curbs, roofs = 0, 0, 0, 0
	for _, p in site:GetDescendants() do
		if p:IsA("PointLight") and p.Parent.Name == "Governor feed" then
			lights += 1
		end
		if p.Name == "Glass" and p.Material == rb.Enum.Material.Neon then
			glass += 1
		end
		if p.Name == "Rooflight" and p.Material == rb.Enum.Material.Neon then
			roofs += 1
		end
		if p.Name == "Bridge curb" and p.Material == rb.Enum.Material.Neon then
			curbs += 1
		end
	end
	assert(lights == 3 and glass == 18 and curbs == 0 and roofs == 9, "Fixture count")
end
checkPower(yard)
for _, initial in { 1, 2, 3 } do
	local camp = rb.Instance.new("Folder")
	local apply, allocate
	local begins = 0
	local saved = install(camp, {
		bindJob = function(key, restore)
			assert(key == "perdido", "wrong district key")
			apply = restore
			if initial > 1 then
				restore(initial)
			end
		end,
		bindPerdido = function(callback)
			assert(apply and not allocate, "allocation must bind after job")
			allocate = callback
			if initial ~= 2 then
				callback(if initial == 3 then 2 else 0)
			end
		end,
		beginJob = function(key)
			assert(key == "perdido", "wrong district key")
			begins += 1
			apply(2)
		end,
	})
	assert(begins == 0 and saved.paid() == 0, "Restore replayed live effects")
	assert(camp:GetAttribute("GovernorStage") == ({ "recover", "deliver", "online" })[initial], "Cold stage")
	assert(saved.crate.Enabled == (initial == 1) and saved.panel.Enabled == (initial == 2), "Cold prompts")
	if initial == 3 then
		checkPower(saved.yard)
	end
	saved.recover("A")
	saved.recover("B")
	assert(begins == (if initial == 1 then 1 else 0), "Unexpected start count")
	apply(2)
	apply(1)
	if initial < 3 then
		assert(
			camp:GetAttribute("GovernorStage") == "deliver" and saved.panel.Enabled and not saved.crate.Enabled,
			"restored governor state"
		)
		assert(saved.panel.Parent.Governor.TextLabel.Text == "No. 6 • Fit governor here", "restored governor state")
	end
	if initial == 2 then
		saved.deliver("B")
	end
	apply(3)
	apply(3)
	apply(2)
	saved.recover("A")
	saved.deliver("B")
	assert(
		camp:GetAttribute("GovernorStage") == "online" and not saved.panel.Enabled and not saved.crate.Enabled,
		"restored governor state"
	)
	local label = saved.panel.Parent.Governor.TextLabel
	assert(label.Text:find("No. 6 • Reactor online", 1, true), "restored governor state")
	if initial == 3 then
		assert(camp:GetAttribute("PerdidoPlan") == 2 and label.Text:find("Reserve"), "loaded allocation missing")
	elseif initial == 2 then
		assert(not camp:GetAttribute("PerdidoPlan") and label.Text == "No. 6 • Reactor online", "early choice")
	else
		assert(label.Text:find("Strawn ledger / Allies", 1, true), "decision not offered")
	end
	for _, plan in { 0, 1, 2, 2, 1, 0 } do
		allocate(plan)
		apply(2)
		saved.recover("C")
		saved.deliver("A")
		assert(
			camp:GetAttribute("PerdidoPlan") == plan and camp:GetAttribute("GovernorStage") == "online",
			"lost allocation"
		)
		assert(not saved.panel.Enabled and not saved.crate.Enabled, "allocation reopened prompts")
		local cue = ({ "Strawn ledger / Allies", "1 less scrap per shift", "+1 breach protection" })[plan + 1]
		assert(label.Text:find(cue, 1, true), "missing allocation feedback")
		if plan == 2 then
			assert(label.Text:find("+2 with reactor upgrade", 1, true), "missing upgraded protection")
		end
	end
	assert(saved.paid() == (if initial == 2 then 8 else 0), "Unexpected restored payout")
	checkPower(saved.yard)
end
print("PASS shared and solo governor, checkpoint restore, one live payout and powered fixtures")
return yard
