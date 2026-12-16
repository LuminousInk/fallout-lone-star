local rb, fs, luau = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau")
local env = table.clone(rb)
local function signal()
	local s = {}
	function s:Connect(fn)
		assert(not s.fire, "duplicate subscription")
		s.fire = fn
		return {
			Disconnect = function()
				s.fire = nil
			end,
		}
	end
	s.Once = s.Connect
	return s
end
local heartbeat, added, removed, stop = signal(), signal(), signal(), signal()
local floor = rb.CFrame.new(-38, 5, 85)
local camera = { CFrame = floor }
env.workspace = { CurrentCamera = camera }
local function station()
	return {
		GetAttribute = function(self, k)
			return self[k]
		end,
		IsDescendantOf = function(_, where)
			return where == env.workspace
		end,
		GetPivot = function()
			return floor
		end,
	}
end
local sort, process, pack = station(), station(), station()
local function check(tag)
	assert(tag == "WorkshopStation", "incorrect station tag")
end
local services = {
	RunService = { Heartbeat = heartbeat },
	CollectionService = {
		GetInstanceAddedSignal = function(_, tag)
			check(tag)
			return added
		end,
		GetInstanceRemovedSignal = function(_, tag)
			check(tag)
			return removed
		end,
		GetTagged = function(_, tag)
			check(tag)
			return { sort }
		end,
	},
}
env.game = {
	GetService = function(_, key)
		return services[key]
	end,
}
env.script = { Destroying = stop }
local live, spawned = nil, 0
env.Instance = {
	new = function(kind)
		assert(not live and kind == "Highlight", "additional geometry or light")
		spawned += 1
		live = {
			Destroy = function()
				live = nil
			end,
		}
		return live
	end,
}
luau.load(fs.readFile("cab/WorkshopLine.client.luau"), { environment = env })()
heartbeat.fire(1)
assert(not live, "idle highlight")
added.fire(process)
added.fire(pack)
sort.LineActive = true
heartbeat.fire(0.25)
assert(live.Adornee == sort and live.Parent == env.workspace, "startup station missed")
assert(
	live.DepthMode == rb.Enum.HighlightDepthMode.Occluded
		and live.FillTransparency == 1
		and live.OutlineTransparency > 0,
	"opaque or see-through highlight"
)
local active = live.OutlineColor
sort.LineActive, process.LineActive, process.LinePaused = false, true, true
heartbeat.fire(0.25)
assert(live.Adornee == process and spawned == 1 and live.OutlineColor.G < active.G, "paused stage or duplicate")
process.LinePaused = false
heartbeat.fire(0.25)
assert(live.OutlineColor == active, "stale paused color")
camera.CFrame = rb.CFrame.new(500, 4, 76)
heartbeat.fire(0.25)
assert(not live, "visible outside camp")
camera.CFrame = floor
heartbeat.fire(0.25)
removed.fire(process)
assert(not live, "removed station retained")
removed.fire(sort)
removed.fire(pack)
assert(not heartbeat.fire, "idle heartbeat")
pack.LineActive = true
added.fire(pack)
heartbeat.fire(0.25)
assert(live.Adornee == pack, "streamed station missed")
stop.fire()
assert(not live and not heartbeat.fire and not added.fire and not removed.fire, "leaked local state")
print("PASS one workshop outline, shift, pause, distance, stream removal, return and teardown")
