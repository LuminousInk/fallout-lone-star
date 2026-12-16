local rb = require("@lune/roblox")
local root = rb.Instance.new("Folder")
local relay = require("./helpers/governor-relay")(root)
local yard = relay.yard
assert(root:GetAttribute("GovernorStage") == "recover" and not relay.panel.Enabled, "Initial stage")
relay.deliver("B")
assert(relay.paid() == 0, "Early grant")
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
relay.deliver("B")
relay.deliver("C")
relay.recover("D")
assert(
	root:GetAttribute("GovernorStage") == "online" and not relay.panel.Enabled and relay.paid() == 8,
	"Duplicate grant"
)
stage, hint = observe()
assert(stage == "online" and hint == "No. 6 • Reactor online", "late join after handoff")
local lights, glass, curbs, roofs = 0, 0, 0, 0
for _, p in yard:GetDescendants() do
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
print("PASS shared governor recovery, one payout and powered fixtures", lights, glass, curbs, roofs)
return yard
