local rb = require("@lune/roblox")
local env = table.clone(rb)
local function signal()
	local s = {}
	function s:Connect(fn)
		assert(not self.fire, "duplicate binding")
		self.fire = fn
		return {
			Disconnect = function()
				self.fire = nil
			end,
		}
	end
	return s
end
local now, focused, gui, button = 0, nil, nil, nil
local function tree(children)
	function children:FindFirstChild(name)
		return self[name]
	end
	return children
end
local panel = { Visible = false }
local ui = tree({ CountyMap = tree({ SurveyPanel = panel }), Checkpoints = { Enabled = false } })
local human = { Health = 100 }
local player = tree({
	PlayerGui = ui,
	Character = {
		FindFirstChildOfClass = function()
			return human
		end,
	},
})
local messages = {}
local remote = { OnClientEvent = signal() }
function remote:FireServer(a, b)
	table.insert(messages, { a, b })
end
local beat = signal()
local input = {
	InputBegan = signal(),
	PreferredInput = rb.Enum.PreferredInput.KeyboardAndMouse,
	GetFocusedTextBox = function()
		return focused
	end,
}
local services = {
	RunService = { Heartbeat = beat },
	UserInputService = input,
	Players = { LocalPlayer = player },
	ReplicatedStorage = {
		WaitForChild = function()
			return remote
		end,
	},
	ProximityPromptService = { PromptShown = signal(), PromptHidden = signal() },
}
env.game = {
	GetService = function(_, name)
		return services[name]
	end,
}
env.os = {
	clock = function()
		return now
	end,
}
env.Instance = {
	new = function(kind)
		if kind == "ScreenGui" then
			gui = { Destroying = signal() }
			return gui
		end
		assert(kind == "TextButton", "unexpected overlay")
		button = { Activated = signal() }
		return button
	end,
}
local function seat(name, class)
	return {
		Parent = {},
		Name = name,
		ThrottleFloat = 1,
		SteerFloat = -0.5,
		IsA = function(_, kind)
			return kind == class
		end,
	}
end
local driver, passenger = seat("Cab", "VehicleSeat"), seat("Passenger", "Seat")
local function tick()
	now += 0.1
	beat.fire(0.1)
end
local function press(key, used)
	input.InputBegan.fire({ KeyCode = rb.Enum.KeyCode[key] }, used)
end
require("@lune/luau").load(require("@lune/fs").readFile("cab/Input.client.luau"), { environment = env })()
tick()
assert(not gui and #messages == 0, "on-foot controls")
human.SeatPart = driver
tick()
assert(gui.Enabled and button.Text:find("X") and messages[1][1] == 1 and messages[1][2] == -0.5, "driver start")
press("Space")
press("ButtonA")
press("X", true)
focused = {}
press("X")
focused = nil
panel.Visible = true
button.Activated.fire()
tick()
assert(not gui.Enabled and #messages == 2 and messages[2][1] == 0, "menu, jump or consumed input")
panel.Visible = false
tick()
press("X")
button.Activated.fire()
assert(#messages == 4 and messages[4][1] == "exit" and messages[4][2] == driver, "duplicate or unbound keyboard exit")
tick()
assert(messages[5][1] == 0 and messages[5][2] == 0, "steering continued during exit")
remote.OnClientEvent.fire("exitBlocked", driver)
tick()
assert(button.Text:find("Exit blocked"), "missing reason")
now += 0.6
tick()
assert(messages[#messages][1] == 1, "unable to move after blocked exit")
human.SeatPart = passenger
local count = #messages
button.Activated.fire()
input.PreferredInput = rb.Enum.PreferredInput.Gamepad
tick()
remote.OnClientEvent.fire("exitBlocked", driver)
tick()
assert(#messages == count and button.Text:find("D%-pad"), "seat switch, stale feedback or passenger sent throttle")
press("DPadLeft")
assert(messages[count + 1][1] == "exit" and messages[count + 1][2] == passenger, "passenger exit")
human.SeatPart = nil
tick()
assert(not gui.Enabled, "lingering exit")
input.PreferredInput = rb.Enum.PreferredInput.Touch
human.SeatPart = passenger
tick()
assert(button.Text == "EXIT VEHICLE" and button.Size.Y.Offset >= 44, "touch button")
button.Activated.fire()
assert(#messages == count + 2 and messages[#messages][2] == passenger, "touch exit")
local landed
human.RootPart = {}
function player.Character:PivotTo(cf)
	landed = cf
end
local point = rb.CFrame.new(12, 7, 15)
remote.OnClientEvent.fire("land", driver, player.Character, point)
assert(not landed, "late exit interrupted new passenger seat")
human.SeatPart = nil
remote.OnClientEvent.fire("land", passenger, {}, point)
assert(not landed, "late exit moved a respawn")
remote.OnClientEvent.fire("land", passenger, player.Character, point)
assert(landed == point and human.RootPart.AssemblyLinearVelocity == rb.Vector3.zero, "landing mismatch")
gui.Destroying.fire()
assert(not input.InputBegan.fire and not remote.OnClientEvent.fire, "stale listeners")
print("PASS driver and passenger exit, touch, gamepad, keyboard, menus, jump, blocked recovery and cleanup")
