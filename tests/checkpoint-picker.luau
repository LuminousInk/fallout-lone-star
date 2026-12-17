-- Exercise the shipped client with an incoming host message and button presses.
local env = table.clone(require("@lune/roblox"))
local fs = require("@lune/fs")
local function signal()
	return {
		Connect = function(self, callback)
			self.fire = callback
		end,
	}
end
local dismiss
env.task = { delay = function(seconds, callback)
	assert(seconds == 3, "restore acknowledgement duration")
	dismiss = callback
end }
local submitted, requests = {}, {}
local remote = {
	OnClientEvent = signal(),
	FireServer = function(_, code, token)
		if token ~= nil then
			assert(code == nil, "backup leaked editable text")
			table.insert(requests, token)
		else
			table.insert(submitted, code)
		end
	end,
}
local preferred = signal()
local parent = {
	InputBegan = signal(),
	GetPropertyChangedSignal = function(_, key)
		assert(key == "PreferredInput", "unexpected controller signal")
		return preferred
	end,
	GetFocusedTextBox = function(self) return self.focus end,
	WaitForChild = function(_, name)
		return if name == "DepotCheckpoint" then remote else {}
	end,
}
env.game = {
	GetService = function(_, name)
		return if name == "Players" then { LocalPlayer = parent } else parent
	end,
}
local buttons = {}
local field, panel, label, cap, notice
local focuses = 0
env.Instance = {
	new = function(kind)
		local obj = { Activated = signal() }
		function obj:IsDescendantOf(root)
			local cursor = self.Parent
			while cursor do
				if cursor == root then return true end
				cursor = cursor.Parent
			end
			return false
		end
		if kind == "ScreenGui" then
			if panel then
				notice = obj
			else
				panel = obj
			end
		elseif kind == "UISizeConstraint" then
			cap = cap or obj
		elseif kind == "TextButton" then
			table.insert(buttons, obj)
		elseif kind == "TextLabel" then
			label = label or obj
		elseif kind == "TextBox" then
			field = obj
			function obj:ReleaseFocus()
				self.focused = false
			end
			function obj:CaptureFocus()
				self.focused = true
				focuses += 1
			end
		end
		return obj
	end,
}
require("@lune/luau").load(fs.readFile("cab/Checkpoint.client.luau"), { environment = env })()
local close, restore, online = table.unpack(buttons)
local open = remote.OnClientEvent.fire
open("Host changed", nil, nil, nil, { mode = "handoff" })
assert(not panel.Enabled and notice.Enabled, "handoff blocked gameplay")
dismiss()
assert(not notice.Enabled, "handoff stuck")
open("Only the host can manage checkpoints")
assert(panel.Enabled and not field.Visible and not restore.Visible, "guest saw save controls")
dismiss()
assert(not panel.Enabled, "guest denial left modal open")
open("Camp restored")
assert(panel.Enabled and dismiss, "missing restore acknowledgement")
dismiss()
assert(not panel.Enabled, "restore blocks the siege HUD")
open("Camp restored")
local previous = dismiss
open("Restore", "STR1-1-1-0-100", true)
previous()
assert(panel.Enabled and field.Visible, "late dismiss closed a new save")
close.Activated.fire()
local latest = "STR1-3-1-0-90"
open("Restore", latest, true)
assert(panel.Enabled and restore.Visible and field.Text == latest, "missing restore controls")
-- Only Close and Restore exist: there is no pre-loss or alternate checkpoint to pick.
assert(#buttons == 3, "a selector button is back")
for _, button in buttons do
	assert(not (button.Text or ""):find("[Pp]re%-loss") and not (button.Text or ""):find("alternate"), "retry copy in a button")
end
field.Text = "STR1-10-49-4-62"
assert(#submitted == 0, "selection applied without confirmation")
restore.Activated.fire()
assert(#submitted == 1 and submitted[1] == "STR1-10-49-4-62", "wrong restore request")
open("Camp restored")
assert(not restore.Visible and not field.Visible, "stale recovery buttons")
close.Activated.fire()
assert(not panel.Enabled, "dialog stuck")
local focusesBefore = focuses
open("Copy this code", latest, false)
assert(not restore.Visible and field.Text == latest and focuses == focusesBefore + 1, "copy flow changed")
open("Restore", latest, true)
assert(restore.Visible and field.SelectionStart == 1 and focuses == focusesBefore + 2, "restore focus changed")
-- The reserved fourth argument is ignored, whatever an older server sends.
open("Restore", latest, true, "STR1-0-0-0-100")
assert(field.Text == latest and #buttons == 3, "reserved argument changed the picker")
close.Activated.fire()
print("PASS restore, confirm, dismiss and return to normal copy and restore with no pre-loss selector")

do
	local function status(token, text)
		open("Online status", nil, nil, nil, { mode = "status", token = token, text = text })
	end
	open("Copy", latest, false, nil, { mode = "save", token = 7 })
	assert(online.Visible and online.Text == "Back up online" and not field.focused and not restore.Visible, "backup controls")
	field.Text = "client edits must not become a backup"
	online.Activated.fire()
	online.Activated.fire()
	assert(#requests == 1 and requests[1] == 7 and not online.Active and #submitted == 1, "duplicate upload")
	status(6, "Old")
	assert(label.Text == "Copy", "stale backup response")
	local delayed = dismiss
	delayed()
	assert(label.Text:find("unconfirmed") and field.Text:find("client edits") and #requests == 1, "lost pending copy")
	status(7, "Saved")
	delayed()
	assert(label.Text == "Saved" and field.Text:find("client edits"), "status reset panel")
	close.Activated.fire()
	status(7, "Late")
	assert(not panel.Enabled and label.Text == "Saved", "late result reopened panel")
	open("Copy", latest, false, nil, { mode = "save", token = 8, wave = 0 })
	assert(online.Active and online.Text == "Replace online wave 0", "wave zero confirmation")
	online.Activated.fire()
	assert(#requests == 1 and online.Text:find("Confirm"), "unconfirmed replacement")
	online.Activated.fire()
	assert(#requests == 2 and requests[2] == 8, "missing replacement")
	local cloud = { mode = "load", token = 9, wave = 8, code = "STR1-10-8-2-91" }
	local late = dismiss
	open("Restore", latest, true, nil, cloud)
	late()
	assert(label.Text == "Restore", "timeout replaced newer dialog")
	assert(online.Text == "Select online wave 8" and not field.focused, "online restore controls")
	local box = restore.Parent
	local rows = { field, online, restore }
	for _, size in { { 280, 640 }, { 568, 240 }, { 320, 190 } } do
		local width = math.min(cap.MaxSize.X, box.Size.X.Scale * size[1] + box.Size.X.Offset)
		local height = math.min(cap.MaxSize.Y, box.Size.Y.Scale * size[2] + box.Size.Y.Offset)
		local canvas = box.CanvasSize.Y.Offset
		local bottom = label.Position.Y.Offset + label.Size.Y.Offset
		for _, row in rows do
			assert(row.Position.Y.Offset >= bottom + 4 and row.Size.Y.Offset >= 44, "short or overlapping row")
			assert(row.Size.X.Scale * width + row.Size.X.Offset > 110, "narrow control")
			bottom = row.Position.Y.Offset + row.Size.Y.Offset
		end
		assert(bottom <= canvas and height <= size[2] and box.CanvasPosition == env.Vector2.zero, "clipped restore")
		if height < canvas then
			assert(box.ScrollingDirection == env.Enum.ScrollingDirection.Y and box.ScrollBarThickness > 0, "short phone")
		end
	end
	online.Activated.fire()
	assert(field.Text == cloud.code and #submitted == 1, "restore without confirmation")
	online.Activated.fire()
	assert(field.Text == latest and online.Text == "Select online wave 8", "latest local missing")
	online.Activated.fire()
	assert(field.Text == cloud.code, "online camp not selected again")
	restore.Activated.fire()
	restore.Activated.fire()
	assert(#submitted == 2 and submitted[2] == cloud.code, "online save not restored")
	open("Restore", latest, true, nil, cloud)
	online.Activated.fire()
	assert(field.Text == cloud.code, "online camp selected")
	online.Activated.fire()
	assert(field.Text == latest, "no return to local save")
	open("Restore", latest, true, nil, { mode = "load", token = 10 })
	assert(not online.Visible and field.focused, "missing online slot blocked paste")
	open("Offline", latest, true)
	status(8, "Lost connection")
	assert(not online.Visible and label.Text == "Offline" and #requests == 2, "offline status")
	print("PASS backup token, overwrite confirmation, status isolation and manual online restore")
end
parent.TouchEnabled = true
open("Restore", latest, true)
assert(not field.focused and restore.Active, "keyboard obscures phone picker")
field.Text = "  "
restore.Activated.fire()
field.Text = latest
close.Activated.fire()
restore.Activated.fire()
open("Copy", latest, false)
restore.Activated.fire()
assert(#submitted == 2 and not field.focused, "blank, closed or hidden restore accepted")
parent.TouchEnabled = false
print("PASS phone picker hit targets, scrolling and accidental restore guards")
do
	local pad = env.Enum.PreferredInput.Gamepad
	local back = { KeyCode = env.Enum.KeyCode.ButtonB }
	parent.PreferredInput = pad
	open("Restore", latest, true)
	assert(parent.SelectedObject == close and not field.focused, "unsafe starting focus")
	assert(close.NextSelectionRight == restore and close.NextSelectionUp == field, "single save navigation")
	assert(field.NextSelectionDown == close and restore.NextSelectionLeft == close, "no safe return")
	local box = field.Parent
	assert(box.SelectionGroup and box.SelectionBehaviorRight == env.Enum.SelectionBehavior.Stop, "focus escapes")
	parent.focus = field
	parent.InputBegan.fire(back)
	assert(panel.Enabled, "cancel in text editor dismissed picker")
	parent.focus = nil
	open("Restore", latest, true, nil, { mode = "load", wave = 8, code = "STR1-10-49-4-62" })
	assert(field.NextSelectionDown == online and online.NextSelectionDown == close, "online navigation")
	assert(online.NextSelectionDown == close and close.NextSelectionUp == online, "unsafe online navigation")
	parent.SelectedObject = restore
	parent.InputBegan.fire(back)
	restore.Activated.fire()
	assert(not panel.Enabled and not parent.SelectedObject and #submitted == 2, "cancel accepted stale restore")
	local elsewhere = env.Instance.new("Frame")
	parent.SelectedObject = elsewhere
	open("Camp restored")
	dismiss()
	assert(parent.SelectedObject == elsewhere, "party notification stole focus")
	parent.PreferredInput = env.Enum.PreferredInput.Touch
	parent.TouchEnabled = true
	open("Restore", latest, true)
	parent.PreferredInput = pad
	preferred.fire()
	assert(parent.SelectedObject == close, "late controller focus")
	close.Activated.fire()
	parent.PreferredInput = nil
	parent.TouchEnabled = false
	assert(not parent.SelectedObject, "close retained controller focus")
	print("PASS controller opens on Close, online navigation, B cancel, party focus and input switch")
end

local e = require("../fresh/Enterprise")(require("../fresh/Pacts"))
local r = require("../fresh/Round")
local town, run = e.new(), r.new()
local codec = e.codec(town, r)
run.wave = 7
e.clear(town, 4)
local buyer = codec.save(run)
e.beginJob(town, 5)
run.wave = 26
local midway = codec.save(run)
open("Restore", buyer, true)
assert(field.Text == buyer, "missing buyer checkpoint")
restore.Activated.fire()
assert(submitted[#submitted] == buyer, "buyer checkpoint dropped")
open("Restore", midway, true)
assert(field.Text == midway, "missing pending job checkpoint")
restore.Activated.fire()
assert(submitted[#submitted] == midway, "pending handoff dropped")
print("PASS STR2 buyer and STR3 unfinished relay restore")

town.caps = 10
assert(e.buyLocal(town, 2), "Wattz stock")
run.wave = 27
local shop = codec.save(run)
open("Restore", shop, true)
assert(field.Text == shop, "missing shop save")
restore.Activated.fire()
assert(submitted[#submitted] == shop, "counter state dropped")
print("PASS STR5 counter restore with unfinished job")

-- Verify each version restores exactly as saved, including an active siege.
local states = { latest, buyer, midway }
local trusted = e.new()
e.clear(trusted, 4)
trusted.goods = 1
run.wave = 24
assert(e.relations(trusted, run, 4, true), "trust fixture")
states[4] = e.codec(trusted, r).save(run)
states[5] = shop
town.goods = 1
run.scrap = 10
assert(e.relations(town, run, 4, true), "reputation fixture")
assert(e.work(town, run, "housing", 5), "custom plot")
run.wave, run.remaining = 32, 3
states[6] = codec.save(run)
run.wave, run.remaining = 33, 0
assert(e.work(town, run, "locker", 13) and e.work(town, run, "deposit"), "reserve fixture")
states[7] = codec.save(run)
e.clear(town, 3)
assert(e.allocateDressings(town, 2), "ward fixture")
run.wave = 34
states[8] = codec.save(run)
assert(e.allocateWattz(town, 2), "Wattz orders fixture")
run.wave = 35
states[9] = codec.save(run)
e.clear(town, 1)
assert(e.allocateWebb(town, 1), "Webb rescue fixture")
run.wave = 36
states[10] = codec.save(run)
e.clear(town, 2)
assert(e.allocatePhantom(town, 2), "Phantom relay fixture")
run.wave = 37
states[11] = codec.save(run)
e.clear(town, 5)
assert(e.beginJob(town, 6), "unrelated job in progress")
assert(e.allocatePerdido(town, 1), "Perdido feed fixture")
run.wave = 38
states[12] = codec.save(run)
e.clear(town, 6)
assert(e.beginJob(town, 7), "pending Sinkhole")
assert(e.allocateLoop(town, 2), "Last Exit race fixture")
run.wave = 39
states[13] = codec.save(run)
e.clear(town, 7)
assert(e.allocateSinkhole(town, 1), "Sinkhole contract fixture")
run.wave = 40
states[14] = codec.save(run)
run.wave = 41
assert(town.population == 3, "roster fixture count")
town.roster = 0x321
states[15] = codec.save(run)
assert(states[15]:match("%-801$"), "resident order missing")
run.wave, run.barricades, run.fenceMask = 42, 2, 10
states[16] = codec.save(run)
assert(states[16]:match("%-801%-10$"), "fence layout missing after roster")
local waves = { 1, 7, 26, 24, 27, 31, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42 }
for version, code in states do
	assert(code:match("^STR(%d+)%-") == tostring(version), "wrong fixture version")
	open("Restore", code, true)
	assert(field.Text == code, "picker changed the shown code " .. version)
	restore.Activated.fire()
	assert(submitted[#submitted] == code, "picker changed code " .. version)
	local saved = codec.load(code)
	assert(saved and saved.wave == waves[version], "wave preview disagrees with codec")
	codec.restore(run, saved)
	assert(run.fenceMask == (if version == 16 then 10 else nil), "stale fence layout " .. version)
	assert(codec.save(run) == code, "mixed-version restore drift")
	if version == 13 then
		assert(e.jobStage(town, 7) == 2 and town.sinkholePlan == 0, "pending Last Fare")
	end
end
assert(
	e.layout(town) == 4112
		and town.dressingPlan == 2
		and town.webbPlan == 1
		and town.phantomPlan == 2
		and town.perdidoPlan == 1
		and town.wattzOrders == 3
		and town.reserve == 3
		and e.jobStage(town, 5) == 3
		and e.jobStage(town, 6) == 3
		and town.loopPlan == 2
		and e.jobStage(town, 7) == 3
		and town.sinkholePlan == 1
		and town.rapport ~= 0
		and town.sold ~= 0
		and town.roster == 0x321,
	"STR16 lost prior fields"
)
print("PASS STR1-STR16 restore, interrupted siege and restored plot, shop, trust, job, roster and fences")
