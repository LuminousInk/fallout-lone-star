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
local stats = { Visible = true, Parent = true }
ui.Depot = tree({ TextLabel = stats, SiegeAlert = { Visible = true } })
local remaining = 0
env.workspace = tree({ Strawn = { GetAttribute = function()
	return remaining
end } })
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
			gui = { Destroying = signal(), AbsoluteSize = rb.Vector2.new(568, 240) }
			return gui
		end
		assert(kind == "TextButton", "unexpected overlay")
		button = { Activated = signal() }
		return button
	end,
}
local function seat(name, class)
	return {
		Parent = {
			GetAttribute = function()
				return nil
			end,
		},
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
assert(not stats.Visible and ui.Depot.SiegeAlert.Visible, "windshield obstructed")
remaining = 3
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
assert(stats.Visible, "hidden during siege")
remaining = 0
panel.Visible = false
tick()
assert(not stats.Visible, "stale stats after wave")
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
assert(not gui.Enabled and stats.Visible, "lingering exit or missing camp HUD")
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
local offer
function button.Clone()
	offer = {
		Activated = signal(),
		SetAttribute = function(self, k, v)
			self[k] = v
		end,
		GetAttribute = function(self, k)
			return self[k]
		end,
	}
	return offer
end
local paid = {}
local ledger =
	{ freight = 2, truck = 1, buyer2 = rb.Vector3.new(22, 0, 0), radius2 = 10, payout = 30, manifestRevision = 8 }
function ledger:GetAttribute(k)
	return self[k]
end
function ledger:FireServer(action, _, rev)
	assert(action == "sell" and rev == self.manifestRevision, "incorrect quote")
	table.insert(paid, rev)
end
function services.ReplicatedStorage:FindFirstChild(name)
	assert(name == "CampLedger", "ledger name")
	return ledger
end
local truck = driver.Parent
truck.FreightHub, truck.FreightCar = 2, 1
function truck:GetAttribute(k)
	return self[k]
end
function truck:GetPivot()
	return self.point
end
human.SeatPart = driver
truck.point = rb.CFrame.new(0, 10, 0)
for _ = 1, 5 do
	tick()
end
assert(not offer, "sale away from destination")
truck.point = rb.CFrame.new(22, 10, 0)
tick()
assert(not offer, "sale in motion")
for _ = 1, 5 do
	tick()
end
assert(offer.Visible and offer.Text:find("30 Caps"), "missing touch sale")
for _, width in { 320, 400, 568, 720 } do
	gui.AbsoluteSize = rb.Vector2.new(width, 240)
	tick()
	assert(offer.Position.Y.Offset + offer.Size.Y.Offset + 5 < 240, "sale off screen")
	assert(offer.Position.X.Offset + offer.Size.X.Offset < button.Position.X.Offset, "sale overlaps exit")
	assert(offer.Position.X.Offset + width * 0.93 > 0 and button.Position.X.Offset + button.Size.X.Offset < -106, "desk collision")
end
gui.AbsoluteSize = rb.Vector2.new(1280, 720)
tick()
assert(offer.Position.Y.Offset > button.Position.Y.Offset + button.Size.Y.Offset, "desktop rotation")
ledger.manifestRevision = 9
offer.Activated.fire()
assert(#paid == 0, "stale quote sold")
tick()
panel.Visible = true
offer.Activated.fire()
panel.Visible = false
assert(#paid == 0, "sale through map")
offer.Activated.fire()
offer.Activated.fire()
assert(#paid == 1 and paid[1] == 9, "touch delivery repeated")
input.PreferredInput = rb.Enum.PreferredInput.Gamepad
for _ = 1, 10 do
	tick()
end
press("DPadRight")
assert(#paid == 2, "gamepad sale")
ledger.truck = 2
for _ = 1, 10 do
	tick()
end
press("G")
assert(#paid == 2 and not offer.Visible, "other pickup sale")
gui.Destroying.fire()
assert(not input.InputBegan.fire and not remote.OnClientEvent.fire, "stale listeners")
print("PASS driver and passenger exit, touch, gamepad, keyboard, menus, jump, blocked recovery and cleanup")
