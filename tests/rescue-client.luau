local env = table.clone(require("@lune/roblox"))
local function signal()
	local s = {}
	function s:Connect(callback)
		assert(not self.fire, "duplicate rescue listener")
		self.fire = callback
		return {
			Disconnect = function()
				if self.fire == callback then
					self.fire = nil
				end
			end,
		}
	end
	return s
end

local now, focused = 100, nil
local sends, nodes = {}, {}
local remote = { OnClientEvent = signal() }
function remote:FireServer(token, ...)
	assert(select("#", ...) == 0, "client sent additional state")
	table.insert(sends, token)
end
local player = {
	CharacterAdded = signal(),
	WaitForChild = function()
		return {}
	end,
}
local input = {
	InputBegan = signal(),
	GetFocusedTextBox = function()
		return focused
	end,
}
local heartbeat = signal()
local services = {
	Players = { LocalPlayer = player },
	ReplicatedStorage = {
		WaitForChild = function(_, name)
			assert(name == "CrewRescue", "incorrect remote")
			return remote
		end,
	},
	UserInputService = input,
	RunService = { Heartbeat = heartbeat },
}
env.game = {
	GetService = function(_, name)
		return services[name]
	end,
}
env.workspace = {
	GetServerTimeNow = function()
		return now
	end,
}
env.Instance = {
	new = function(kind)
		local node = { Activated = signal(), Destroying = signal() }
		nodes[kind] = node
		return node
	end,
}
require("@lune/luau").load(require("@lune/fs").readFile("cab/Rescue.client.luau"), { environment = env })()
local gui, button = nodes.ScreenGui, nodes.TextButton
local offer = remote.OnClientEvent.fire
local function inactive()
	assert(
		not gui.Enabled and not heartbeat.fire and not input.InputBegan.fire and not button.Activated.fire,
		"inactive controls"
	)
end
inactive()
assert(not gui.ResetOnSpawn and button.Size.Y.Offset >= 44, "respawn or touch size")
offer(1, 112)
assert(gui.Enabled and nodes.TextLabel.Text == "Waiting for rescue / 12s", "missing countdown")
now = 104.4
heartbeat.fire()
assert(nodes.TextLabel.Text == "Waiting for rescue / 8s", "server time drift")
local oldClick = button.Activated.fire
offer(2, 116)
offer(1, 0)
offer(1, 135)
oldClick()
focused = {}
input.InputBegan.fire({ KeyCode = env.Enum.KeyCode.R }, false)
focused = nil
input.InputBegan.fire({ KeyCode = env.Enum.KeyCode.ButtonY }, true)
assert(gui.Enabled and #sends == 0, "stale click, old close or text entry")
local repeated = button.Activated.fire
repeated()
repeated()
offer(2, 116)
inactive()
assert(#sends == 1 and sends[1] == 2, "button repeat")
for i, key in { env.Enum.KeyCode.R, env.Enum.KeyCode.ButtonY } do
	offer(i + 2, 117)
	input.InputBegan.fire({ KeyCode = key }, false)
	inactive()
	assert(#sends == i + 1 and sends[i + 1] == i + 2, "shortcut")
end
offer(5, 107)
now = 107
heartbeat.fire()
inactive()
offer(6, 108)
now = 109
button.Activated.fire()
inactive()
offer(7, 115)
offer(7, 0)
offer(7, 115)
inactive()
offer(8, 117)
player.CharacterAdded.fire()
offer(8, 119)
inactive()
offer(9, 120)
assert(gui.Enabled, "future rescue after respawn")
gui.Destroying.fire()
inactive()
assert(
	not player.CharacterAdded.fire and not remote.OnClientEvent.fire and #sends == 3,
	"listener leak or automatic request"
)
print("PASS rescue timer, touch, keyboard, controller, stale offers, expiry, respawn and cleanup")
