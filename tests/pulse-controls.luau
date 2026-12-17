-- Run the shipped Echo input handlers against a deterministic camera and clock.
local rb = require("@lune/roblox")
local env = table.clone(rb)
local fs, luau = require("@lune/fs"), require("@lune/luau")
local E, V, P = rb.Enum, rb.Vector3.new, rb.Vector2.new
local function event()
	local e = {}
	function e:Connect(callback)
		assert(not e.fire, "duplicate listener")
		e.fire = callback
		return {
			Disconnect = function()
				e.fire = nil
			end,
		}
	end
	return e
end
local now, shots = 0, 0
local caption = "PULSE"
local action, feedback, screen, point, streak, reserve
local input = {
	PreferredInput = E.PreferredInput.KeyboardAndMouse,
	WindowFocusReleased = event(),
	TextBoxFocused = event(),
	GetFocusedTextBox = function()
		return nil
	end,
	GetMouseLocation = function()
		return P(91, 61)
	end,
}
local render = event()
local actors = {}
local ledger = { Name = "CampLedger", ammo = 3, pulse = 0 }
local changes = { pulse = event(), ammo = event() }
function ledger:GetAttributeChangedSignal(key)
	return changes[key]
end
function ledger:GetAttribute(key)
	return self[key]
end
local services = {
	ReplicatedStorage = {
		FindFirstChild = function()
			return ledger
		end,
	},
	CollectionService = {
		GetTagged = function(_, tag)
			assert(tag == "FieldRunner", "unexpected actor type")
			return actors
		end,
	},
	UserInputService = input,
	RunService = { RenderStepped = render },
	ContextActionService = {
		BindAction = function(_, _, fn, touch, mouse, gamepad)
			assert(touch and mouse == E.UserInputType.MouseButton1 and gamepad == E.KeyCode.ButtonR2, "input bindings")
			action = fn
		end,
		UnbindAction = function()
			action = nil
		end,
		SetTitle = function(_, _, title)
			assert(title == caption, "touch label")
		end,
		SetPosition = function() end,
	},
}
local channel = { OnClientEvent = event() }
local expected = V(12, 0, -16)
function channel:FireServer(direction)
	assert((direction - expected.Unit).Magnitude < 0.001, "wrong parallax correction")
	shots += 1
end
local char = {
	Head = { Position = V(0, 4, 0) },
	Humanoid = { Health = 100 },
	ChildAdded = event(),
}
function char:FindFirstChild(name)
	return self[name]
end
char.FindFirstChildOfClass = char.FindFirstChild
local tool = {
	Name = "Echo Pulse",
	FindFirstChild = function()
		return nil
	end,
	Parent = char,
	Unequipped = event(),
	IsA = function(_, kind)
		return kind == "Tool"
	end,
	WaitForChild = function()
		return channel
	end,
	GetAttribute = function(_, key)
		return if key == "Interval" then 0.42 else nil
	end,
}
local panel = { Visible = false }
local gui = {
	FindFirstChild = function(_, name)
		if name == "CountyMap" then
			return {
				FindFirstChild = function()
					return panel
				end,
			}
		end
	end,
}
local player = {
	Character = char,
	CharacterAdded = event(),
	CharacterRemoving = event(),
	WaitForChild = function()
		return gui
	end,
}
services.Players = { LocalPlayer = player }
env.game = {
	GetService = function(_, key)
		return services[key]
	end,
}
env.os = {
	clock = function()
		return now
	end,
}
env.RaycastParams = {
	new = function()
		return {}
	end,
}
env.workspace = {
	CurrentCamera = {
		ViewportSize = P(800, 600),
		ViewportPointToRay = function(_, x, y)
			point = P(x, y)
			return { Origin = V(12, 4, 0), Direction = V(0, 0, -1) }
		end,
	},
	Raycast = function(_, _, _, params)
		assert(params.FilterDescendantsInstances[1] == char, "self obstructed aim")
		return { Position = V(12, 4, -16) }
	end,
}
env.Instance = {
	new = function(kind)
		local obj = {}
		if kind == "Part" then
			streak = obj
		elseif kind == "TextLabel" then
			reserve, feedback = feedback, obj
		elseif kind == "ScreenGui" then
			screen = obj
		end
		return obj
	end,
}
luau.load(fs.readFile("cab/Echo.client.luau"), { environment = env })()
char.ChildAdded.fire(tool)
action(nil, E.UserInputState.Begin)
assert(screen.Enabled and shots == 1 and point == P(91, 61), "mouse pointer")
assert(streak.Parent == env.workspace.CurrentCamera and not streak.CanQuery, "missing local effect")
channel.OnClientEvent.fire("Hit", 2)
assert(feedback.Text == "HIT   2 HP", "hit text")
assert(reserve.Text == "", "boost shown before upgrade")
ledger.pulse = 1
changes.pulse.fire()
assert(reserve.Text == "BOOST  /  3 SHARED", "upgrade did not replicate")
ledger.ammo = 0
changes.ammo.fire()
assert(reserve.Text == "BASE PULSE  /  0 AMMO", "empty workshop")
now = 0.3
render.fire()
assert(shots == 1 and not streak.Parent, "cadence or stuck effect")
input.PreferredInput = E.PreferredInput.Touch
local function runner(z)
	return {
		FindFirstChild = function()
			return { Position = V(12, 4, z) }
		end,
		GetAttribute = function()
			return 1
		end,
	}
end
actors = { runner(-23), runner(-5) }
expected = V(12, 0, -5)
now = 0.5
render.fire()
assert(shots == 2 and point == P(400, 300), "touch hold")
channel.OnClientEvent.fire("Down", 0)
assert(feedback.Text == "DOWN", "defeat text")
action(nil, E.UserInputState.End)
now = 1
render.fire()
assert(shots == 2, "hold failed to release")
input.PreferredInput = E.PreferredInput.Gamepad
actors = { runner(-23) }
expected = V(12, 0, -16)
action(nil, E.UserInputState.Begin)
assert(shots == 3 and point == P(400, 300), "gamepad")
input.WindowFocusReleased.fire()
now = 2
render.fire()
assert(shots == 3 and feedback.Text == "", "focus or stale feedback")
panel.Visible = true
assert(action(nil, E.UserInputState.Begin) == E.ContextActionResult.Pass, "map click intercepted")
render.fire()
assert(not screen.Enabled and shots == 3, "map click fired")
panel.Visible = false
tool.Unequipped.fire()
assert(
	not action and not screen.Enabled and not render.fire and not channel.OnClientEvent.fire,
	"stale equipped listeners"
)
local glove = table.clone(tool)
glove.Name = "Flux Glove"
glove.Unequipped = event()
glove.GetAttribute = function(_, key)
	return if key == "Interval" then 0.84 else nil
end
assert(not changes.pulse.fire and not changes.ammo.fire, "stale ammo listeners")
caption = "SWEEP"
char.ChildAdded.fire(glove)
actors = { runner(-5) }
-- The actual close runner needs to be within nine studs of the avatar.
char.Head.Position = V(12, 4, 0)
expected = V(0, 0, -5)
action(nil, E.UserInputState.Begin)
assert(reserve.Text == "" and shots == 4 and not streak.Parent, "melee emitted ranged trail")
channel.OnClientEvent.fire("Hit", 1, 2)
assert(feedback.Text == "HIT   1 HP  /  x2", "multi-contact feedback")
now += 0.6
render.fire()
assert(shots == 4, "glove used pulse interval")
now += 0.3
render.fire()
assert(shots == 5, "held sweep stalled")
caption = "PULSE"
char.ChildAdded.fire(tool)
assert(screen.Enabled and not glove.Unequipped.fire, "swap retained old listeners")
local r2 = { KeyCode = E.KeyCode.ButtonR2 }
local cab = { Name = "Cab", IsA = function(_, class)
	return class == "VehicleSeat"
end }
char.Humanoid.SeatPart = cab
for _, state in { E.UserInputState.Begin, E.UserInputState.Change, E.UserInputState.End } do
	assert(action(nil, state, r2) == E.ContextActionResult.Pass, "driver throttle intercepted")
end
assert(shots == 5, "driver throttle fired pulse")
char.Humanoid.SeatPart = { Name = "Passenger" }
assert(action(nil, E.UserInputState.Begin, r2) == E.ContextActionResult.Sink and shots == 6, "passenger lost pulse")
char.Humanoid.SeatPart = cab
now += 1
render.fire()
assert(shots == 6, "passenger hold crossed into driver's seat")
char.Humanoid.SeatPart = nil
render.fire()
assert(shots == 6, "dismount resumed stale controller hold")
assert(action(nil, E.UserInputState.Begin, r2) == E.ContextActionResult.Sink and shots == 7, "dismounted pulse")
char.Humanoid.Health = 0
render.fire()
assert(
	not action and not screen.Enabled and not input.WindowFocusReleased.fire and not input.TextBoxFocused.fire,
	"stale input on death"
)
player.CharacterRemoving.fire()
assert(not char.ChildAdded.fire, "stale character observer")
print(
	"PASS desktop pointer, touch and controller hold, melee sweep, swap, feedback, focus loss, unequip and death cleanup"
)
