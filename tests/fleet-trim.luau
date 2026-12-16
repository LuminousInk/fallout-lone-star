local rb, fs, luau = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau")
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local function signal()
	local s = {}
	function s:Connect(fn)
		assert(not self.fire, "duplicate listener")
		self.fire = fn
		return {
			Disconnect = function()
				self.fire = nil
			end,
		}
	end
	return s
end
local function fixture(model, zoneName)
	local trim = model.trim_grey_dark
	assert(trim.Transparency == 0 and trim.Size.Z > model:GetAttribute("Span").Z * 0.94, "short trim")
	local changed = signal()
	local part = {
		Name = trim.Name,
		Color = trim.Color,
		IsA = function(_, class)
			return trim:IsA(class)
		end,
	}
	local car = {
		Name = model.Name,
		FindFirstChild = function(_, name)
			return if name == trim.Name then part else nil
		end,
		GetAttribute = function(_, key)
			return model:GetAttribute(key)
		end,
		GetAttributeChangedSignal = function(_, key)
			assert(key == "FleetUpgrade", "wrong kit attribute")
			return changed
		end,
	}
	part.Parent = car
	local zone = {
		Name = zoneName,
		DescendantAdded = signal(),
		DescendantRemoving = signal(),
		GetChildren = function()
			return { car }
		end,
	}
	return zone, part, changed
end
local home, buggy, swap = fixture(bank.Buggy, "roundhouse")
local oil, pickup, install = fixture(bank.Pickup, "perdido")
local camp = {
	ChildAdded = signal(),
	GetChildren = function()
		return { home }
	end,
}
local env = table.clone(rb)
env.script = { Destroying = signal() }
env.workspace = {
	WaitForChild = function()
		return camp
	end,
}
luau.load(fs.readFile("cab/FleetTrim.client.luau"), { environment = env })()
bank.Pickup:SetAttribute("FleetUpgrade", true)
camp.ChildAdded.fire(oil)
assert(pickup.Color.R > pickup.Color.G and buggy.Color == bank.Buggy.trim_grey_dark.Color, "late kit or stock")
for _, kit in { true, "Hauler", "Suspension", false } do
	bank.Buggy:SetAttribute("FleetUpgrade", kit)
	bank.Pickup:SetAttribute("FleetUpgrade", kit)
	swap.fire()
	install.fire()
	for _, part in { buggy, pickup } do
		local c = part.Color
		if kit == true then
			assert(c.R > 1.65 * c.G, "engine red")
		elseif kit == "Hauler" then
			assert(c.R > c.G and c.G > 2 * c.B, "hauler gold")
		elseif kit == "Suspension" then
			assert(c.G > c.R and c.B > c.R, "suspension teal")
		else
			assert(c == bank[part.Parent.Name].trim_grey_dark.Color, "stock color drift")
		end
	end
end
oil.DescendantRemoving.fire(pickup)
assert(not install.fire, "stream-out leak")
bank.Pickup:SetAttribute("FleetUpgrade", "Suspension")
oil.DescendantAdded.fire(pickup)
assert(pickup.Color.G > pickup.Color.R, "stream-in lost kit")
env.script.Destroying.fire()
assert(
	not install.fire and not swap.fire and not camp.ChildAdded.fire and pickup.Color == bank.Pickup.trim_grey_dark.Color,
	"cleanup"
)
print("PASS imported pickup and buggy trim, kit swaps, stock, late join, streaming and cleanup")
