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
local submitted = {}
local remote = {
	OnClientEvent = signal(),
	FireServer = function(_, code)
		table.insert(submitted, code)
	end,
}
local parent = {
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
local field, panel
local focuses = 0
env.Instance = {
	new = function(kind)
		local obj = { Activated = signal() }
		if kind == "ScreenGui" then
			panel = obj
		elseif kind == "TextButton" then
			table.insert(buttons, obj)
		elseif kind == "TextBox" then
			field = obj
			function obj:CaptureFocus()
				focuses += 1
			end
		end
		return obj
	end,
}
require("@lune/luau").load(fs.readFile("cab/Checkpoint.client.luau"), { environment = env })()
local close, restore, swap = table.unpack(buttons)
local open = remote.OnClientEvent.fire
local latest, backup = "STR1-3-1-0-90", "STR1-10-49-4-62"
open("Restore", latest, true, backup)
assert(panel.Enabled and restore.Visible and swap.Visible and swap.Text:find("49"), "missing alternate checkpoint")
assert(field.Text == latest and focuses == 0, "mobile keyboard covers buttons")
assert(swap.Position.Y.Offset + swap.Size.Y.Offset < restore.Position.Y.Offset, "buttons overlap")
swap.Activated.fire()
assert(field.Text == backup and swap.Text:find("Wave 1$") and #submitted == 0, "selection applied without confirmation")
field.Text = "manual edit"
swap.Activated.fire()
assert(field.Text == latest, "cannot go back to latest after editing")
swap.Activated.fire()
restore.Activated.fire()
assert(#submitted == 1 and submitted[1] == backup, "wrong restore request")
open("Camp restored")
assert(not swap.Visible and not restore.Visible and not field.Visible, "stale recovery buttons")
close.Activated.fire()
assert(not panel.Enabled, "dialog stuck")
open("Copy this code", latest, false)
assert(not swap.Visible and not restore.Visible and field.Text == latest and focuses == 1, "copy flow changed")
open("Restore", latest, true)
assert(restore.Visible and not swap.Visible and field.SelectionStart == 1 and focuses == 2, "single checkpoint changed")
print("PASS choose pre-loss or latest, confirm, dismiss and return to normal copy and restore")
