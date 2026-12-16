local rb, fs, luau = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau")
local build = luau.load(fs.readFile("cab/WatchCaption.luau"), { environment = table.clone(rb) })()
local model = rb.Instance.new("Model")
assert(not build(model), "missing torso not handled")
local torso = rb.Instance.new("Part")
torso.Name = "UpperTorso"
torso.Parent = model
local role = rb.Instance.new("BillboardGui")
role.Name = "Role"
role.StudsOffsetWorldSpace = rb.Vector3.new(0, 4, 0)
role.Enabled = true
role.Parent = torso
local caption = build(model)
local board = torso.WatchCaption
assert(board.Adornee == torso and not board.Enabled, "wrong anchor or early display")
assert(not board.AlwaysOnTop and board.MaxDistance == 30, "occlusion or range")
assert(board.SizeOffset.Y > 0.7 and board.StudsOffsetWorldSpace.Y >= 4, "overlaps role")
local name = string.rep("A", 24)
local text = string.rep("a", 64)
caption:show(name, text)
assert(board.Enabled and board.Frame.Speaker.Text == name and board.Frame.Speech.Text == text, "boundary changed")
caption:show(string.rep("é", 25), string.rep("é", 65))
assert(utf8.len(board.Frame.Speaker.Text) == 24 and utf8.len(board.Frame.Speech.Text) == 64, "broken character limit")
assert(#torso:GetChildren() == 2 and role.Enabled, "duplicate caption or hidden role")
caption:show("", "")
assert(not board.Enabled, "empty caption")
caption:destroy()
caption:destroy()
caption:show(name, text)
assert(#torso:GetChildren() == 1 and torso.Role == role, "job label affected or stale subtitle")
local late = build(model)
model:Destroy()
late:destroy()
print("PASS ally caption range, torso, role offset, character limits, reuse and cleanup")
