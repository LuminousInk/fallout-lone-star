-- Real Lune instances for the two hand-held assemblies, mocked engine signals.
local rb = require("@lune/roblox")
local fs, luau = require("@lune/fs"), require("@lune/luau")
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
	s.Once = s.Connect
	return s
end
rb.implementProperty("Tool", "Activated", signal)
rb.implementProperty("RemoteEvent", "OnServerEvent", signal)
local shared = rb.Instance.new("Folder")
local pack = rb.Instance.new("Backpack")
local owner = {
	CharacterAdded = signal(),
	CharacterRemoving = signal(),
	ChildAdded = signal(),
	FindFirstChildOfClass = function(_, class)
		assert(class == "Backpack", "unexpected equipment query")
		return pack
	end,
}
env.game = {
	GetService = function(_, service)
		assert(service == "ReplicatedStorage", "unexpected equipment service")
		return shared
	end,
}
local pulse = luau.load(fs.readFile("fresh/Pulse.luau"), { environment = env })()
pulse.equip(owner, {}, function()
	error("no wave")
end)
local function safe(part)
	assert(
		not part.CanCollide and not part.CanQuery and not part.CanTouch and not part.CastShadow,
		"obstructing cosmetic"
	)
end
for _ = 1, 2 do
	owner.Character = {}
	owner.CharacterAdded.fire(owner.Character)
	assert(#pack:GetChildren() == 2 and #shared:GetChildren() == 1, "duplicate channel or gear")
	for _, name in { "Echo Pulse", "Flux Glove" } do
		local gear = pack[name]
		assert(
			gear.RequiresHandle and gear.ManualActivationOnly and not gear.CanBeDropped and gear.Echo:IsA("RemoteEvent"),
			"invalid input binding"
		)
		local pieces = 0
		for _, part in gear:GetChildren() do
			if part:IsA("BasePart") then
				pieces += 1
				safe(part)
				assert(
					part.Massless and not part.Anchored and part.CFrame.Position.Magnitude < 2,
					"bad hand attachment"
				)
				if part ~= gear.Handle then
					local weld = part:FindFirstChildWhichIsA("WeldConstraint")
					assert(weld and weld.Part0 == gear.Handle and weld.Part1 == part, "loose gear")
				end
			end
		end
		assert(pieces > 1 and pieces <= 7, "gear size")
	end
	owner.CharacterRemoving.fire(owner.Character)
	assert(#pack:GetChildren() == 0, "stale gear")
end

-- Backpack replication may lag behind the character on a late join, and a
-- replacement Backpack can arrive after a rescue while the avatar stays.
pack = nil
owner.Character = {}
owner.CharacterAdded.fire(owner.Character)
owner.ChildAdded.fire(rb.Instance.new("Folder"))
pack = rb.Instance.new("Backpack")
owner.ChildAdded.fire(pack)
assert(#pack:GetChildren() == 2, "late Backpack stranded defender without gear")
local original = pack
pack = rb.Instance.new("Backpack")
owner.ChildAdded.fire(pack)
assert(#original:GetChildren() == 0 and #pack:GetChildren() == 2, "gear stayed on replaced Backpack")
local held = pack["Echo Pulse"]
owner.ChildAdded.fire(pack)
assert(pack["Echo Pulse"] == held and #pack:GetChildren() == 2, "duplicate notification reset gear")
owner.CharacterRemoving.fire(owner.Character)
owner.ChildAdded.fire(pack)
assert(#pack:GetChildren() == 0, "late Backpack equipped removed character")

local incoming, remove = signal(), signal()
local scene = rb.Instance.new("Workspace")
local camera = rb.Instance.new("Camera")
camera.CFrame = rb.CFrame.identity
camera.Parent = scene
scene.CurrentCamera = camera
env.workspace = scene
env.script = { Destroying = remove }
env.TweenInfo = {
	new = function()
		return {}
	end,
}
local effects = {}
local services = {
	ReplicatedStorage = {
		WaitForChild = function(_, key)
			assert(shared[key]:IsA("UnreliableRemoteEvent"), "missing cosmetic channel")
			return { OnClientEvent = incoming }
		end,
	},
	TweenService = {
		Create = function(_, part, _, goal)
			safe(part)
			assert(part.Anchored and goal.Transparency == 1, "bad impact")
			return {
				Completed = signal(),
				Play = function(self)
					table.insert(effects, { part = part, goal = goal, finished = self.Completed.fire })
				end,
			}
		end,
	},
}
env.game.GetService = function(_, key)
	return services[key]
end
luau.load(fs.readFile("cab/Impact.client.luau"), { environment = env })()
local V = rb.Vector3.new
incoming.fire(V(500, 0, 0), false, true)
assert(#effects == 0, "distant effect")
for n = 1, 9 do
	incoming.fire(V(0, 0, n), n == 9, n % 2 == 1)
end
assert(#scene:GetChildren() == 9 and effects[1].part == effects[9].part, "unbounded burst parts")
assert(effects[1].goal.Size.Y < 1 and effects[2].goal.Size.Y > 1, "missing melee distinction")
effects[1].finished()
assert(effects[9].part.Parent == scene, "old finish hid new burst")
effects[9].finished()
assert(not effects[9].part.Parent, "burst did not clear")
incoming.fire(V(20, 0, 0), false, false, true)
assert(
	effects[10].part == effects[2].part and effects[10].goal.Size.X == 18 and effects[10].goal.Size.Y < 1,
	"gate pulse pool"
)
remove.fire()
assert(not incoming.fire and #scene:GetChildren() == 1, "burst teardown")
print("PASS two wearable tools, welds, respawn, single effect channel, distance, bounded reuse and teardown")
