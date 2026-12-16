local rb, fs, luau = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau")
local env = table.clone(rb)
local function signal()
	local s = {}
	function s:Connect(fn)
		self.fire = fn
		return {
			Disconnect = function()
				self.fire = nil
			end,
		}
	end
	return s
end
local attrs = {}
local gui = rb.Instance.new("ScreenGui")
local selection = { Event = signal() }
local resize = signal()
local screen = {
	GetPropertyChangedSignal = function()
		return resize
	end,
	Parent = gui,
	Destroying = signal(),
	WaitForChild = function(_, name)
		assert(name == "PreviewSite", "wrong selection")
		return selection
	end,
}
local ledger = {
	AttributeChanged = signal(),
	Destroying = signal(),
	GetAttribute = function(_, key)
		return attrs[key]
	end,
}
local player = {
	CharacterRemoving = signal(),
	WaitForChild = function()
		return {
			WaitForChild = function()
				return screen
			end,
		}
	end,
}
env.game = {
	GetService = function(_, key)
		if key == "Players" then
			return { LocalPlayer = player }
		end
		assert(key == "ReplicatedStorage", "unexpected service")
		return {
			WaitForChild = function()
				return ledger
			end,
		}
	end,
}
env.script = { Destroying = signal() }
env.workspace = rb.Instance.new("Folder")
screen.AbsoluteSize = rb.Vector2.new(1280, 720)
local function main()
	local text = fs.readFile("cab/SitePreview.client.luau")
	luau.load(text, { environment = env })()
end
main()
local function empty()
	assert(#gui:GetChildren() == 0 and #env.workspace:GetChildren() == 0, "leaked preview")
end
local V, F = rb.Vector3.new, rb.CFrame.new
local choose = selection.Event.fire
choose(2)
empty()
attrs.plot2 = F(48, 18, 92) * rb.CFrame.Angles(0, 0.8, 0)
attrs.size2 = V(15, 14, 19)
attrs.occupied2 = false
ledger.AttributeChanged.fire("plot2")
local function read()
	assert(#gui:GetChildren() == 1 and env.workspace:FindFirstChild("Local plot survey"), "duplicate survey")
	local group = gui:GetChildren()[1]
	local anchor = env.workspace:FindFirstChild("Local plot survey")
	assert(
		anchor.Anchored
			and not anchor.CanQuery
			and not anchor.CanTouch
			and not anchor.CanCollide
			and not anchor.CastShadow,
		"interactive preview"
	)
	assert(group.Plot.AlwaysOnTop and group.Plot.Adornee == anchor, "invisible across desk")
	return group, anchor, group.Plot.TextLabel.Text
end
local group, anchor, text = read()
assert(
	text:find("4 scrap")
		and (anchor.CFrame.Position - attrs.plot2.Position).Magnitude < 0.001
		and (anchor.CFrame.LookVector - attrs.plot2.LookVector).Magnitude < 0.001,
	"wrong cost or position"
)
assert(
	(group.Footprint.Size - V(15, 0.18, 19)).Magnitude < 0.001 and (group.Envelope.Size - attrs.size2).Magnitude < 0.001,
	"incorrect dimensions"
)
assert(
	(group.Access.Size - V(4, 0.24, 4)).Magnitude < 0.001
		and (group.Access.CFrame.Position - V(3, 0.12, -11.5)).Magnitude < 0.001,
	"incorrect local access"
)
local bearing = false
for _, item in group.Plan:GetChildren() do
	if item:IsA("TextLabel") and item.Text == "91 studs E of desk" then
		bearing = true
	end
end
assert(bearing, "missing bearing")
assert(group.Plan.Floor and group.Plan.Entry, "missing north-up fallback")
ledger.AttributeChanged.fire("scrap")
assert(read() == group, "unrelated ledger change rebuilt preview")
attrs.occupied2 = true
ledger.AttributeChanged.fire("occupied2")
assert(select(3, read()):find("Occupied"), "stale ownership")
attrs.plot6, attrs.size6, attrs.occupied6 = F(-114, 12, 55), V(6, 4, 6), false
screen.AbsoluteSize = rb.Vector2.new(480, 360)
resize.fire()
assert(not read():FindFirstChild("Plan"), "stale plan after resize")
choose(6)
assert(not read():FindFirstChild("Plan") and read().Access.CFrame.X == 0, "tank alignment or narrow layout")
assert(select(3, read()):find("3 scrap"), "tank cost")
choose(6, true)
assert(select(3, read()):find("Move free"), "move price")
for i = 11, 13 do
	attrs["plot" .. i], attrs["size" .. i], attrs["occupied" .. i] = F(i * 6, 5, 8), V(4, 3, 2), false
	choose(i)
	local preview, _, caption = read()
	assert(
		caption:find("Reserve locker " .. i) and caption:find("3 scrap") and caption:find("Holds 30 scrap"),
		"locker terms"
	)
	assert(preview.Access.CFrame.X == 0 and preview.Access.CFrame.Z == -3, "locker access")
end
attrs.occupied11 = true
ledger.AttributeChanged.fire("occupied11")
assert(select(3, read()):find("Built at 11"), "second locker offered")
choose(11)
assert(select(3, read()):find("Occupied"), "locker source")
choose(13, true)
assert(select(3, read()):find("Move free"), "locker relocation")
attrs.occupied13 = true
ledger.AttributeChanged.fire("occupied13")
assert(select(3, read()):find("Occupied"), "locker destination changed")
choose(14)
empty()
choose(nil)
empty()
choose(6)
player.CharacterRemoving.fire()
empty()
choose(6)
attrs.plot6 = nil
ledger.AttributeChanged.fire("plot6")
empty()
choose(2)
screen.Destroying.fire()
empty()
assert(
	not ledger.AttributeChanged.fire and not player.CharacterRemoving.fire and not selection.Event.fire,
	"lingering signals"
)
print("PASS site preview, streamed attributes, rotated entry, cost and ownership, reserve locker, move and teardown")
