-- Drive the real client loop against a tiny triangle and disposable service stubs.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local V = rb.Vector3.new
local now, live, skins, attempts, warnings = 0, 0, 0, 0, 0
local denied, onCreate, remove, destroy = false, nil, nil, nil
local camera = { CFrame = rb.CFrame.new() }
local anchors = {}
for i, x in { 40, 110, 250, 120, 150 } do
	local part = {
		LocalTransparencyModifier = i / 10,
		Parent = true,
		IsA = function(_, name)
			return name == "BasePart"
		end,
	}
	local parent = {
		Name = "Guide",
		GetDescendants = function()
			return { part }
		end,
	}
	anchors[i] = {
		Parent = parent,
		Position = V(x, 0, 0),
		CFrame = rb.CFrame.new(x, 0, 0),
		online = i <= 3,
		proxy = part,
		IsDescendantOf = function(self)
			return self.online
		end,
		GetAttribute = function(_, key)
			return if key == "TripoIndex" then i - 1 else 6
		end,
	}
end
local function signal(bind)
	return {
		Connect = function(_, fn)
			bind(fn)
			return {
				Disconnect = function()
					bind(nil)
				end,
			}
		end,
	}
end
local meshData = buffer.create(37)
buffer.writeu16(meshData, 0, 3)
buffer.writeu16(meshData, 2, 1)
buffer.writeu16(meshData, 33, 1)
buffer.writeu16(meshData, 35, 2)
buffer.writei16(meshData, 6, 26000)
local moved = {}
local function allocation(skin)
	local dead = false
	local function noop()
		return 1
	end
	return {
		AddVertex = noop,
		SetPosition = function(_, key, point)
			assert(key == 1)
			table.insert(moved, point)
		end,
		AddColor = noop,
		AddTriangle = noop,
		SetFaceColors = noop,
		SetAttribute = noop,
		Destroy = function()
			assert(not dead, "double release")
			dead = true
			if skin then
				skins -= 1
			else
				live -= 1
			end
		end,
	}
end
local beat, poses = nil, 0
local player, kitSkin, poseDistance = {}, nil, nil
local services = {
	Players = { LocalPlayer = player },
	RunService = { Heartbeat = signal(function(callback)
		beat = callback
	end) },
	CollectionService = {
		GetTagged = function()
			return anchors
		end,
		GetInstanceRemovedSignal = function()
			return signal(function(fn)
				remove = fn
			end)
		end,
	},
	EncodingService = {
		Base64Decode = function()
			return meshData
		end,
	},
	AssetService = {
		CreateEditableMesh = function()
			attempts += 1
			if denied then
				return nil
			end
			live += 1
			assert(live <= 2, "budget exceeded")
			return allocation(false)
		end,
		CreateMeshPartAsync = function()
			if onCreate then
				onCreate()
			end
			skins += 1
			kitSkin = allocation(true)
			return kitSkin
		end,
	},
}
local env = table.clone(rb)
env.workspace = { CurrentCamera = camera }
env.game = {
	GetService = function(_, service)
		return services[service]
	end,
}
env.script = { Parent = {}, Destroying = {
	Once = function(_, fn)
		destroy = fn
	end,
} }
env.Content = {
	fromObject = function(m)
		return m
	end,
}
-- Guide 3 has no source and guide 4 raises an error while loading.
local sources = env.script.Parent
sources.TripoData0, sources.TripoData1, sources.TripoData2, sources.TripoData4 = 0, 1, 2, 4
local compactRig = luau.load(fs.readFile("cab/CompactRig.luau"), { environment = env })()
do
	local dropped = false
	local fixed = {
		GetVertices = function()
			return { 71, 42 }
		end,
		GetPosition = function(_, id)
			return if id == 71 then rb.Vector3.xAxis else rb.Vector3.yAxis
		end,
		Destroy = function()
			dropped = true
		end,
	}
	local fake = { CreateEditableMeshAsync = function()
		return fixed
	end }
	for base = 0, 1 do
		dropped = false
		local keys = { [base] = 71, [base + 1] = 42 }
		local copy, ids = compactRig(fake, fixed, keys, base)
		assert(copy == fixed and ids[base] == 71 and ids[base+1] == 42 and not dropped, "Lost animation index")
		keys[base], keys[base + 1] = 42, 71
		assert(not compactRig(fake, fixed, keys, base) and dropped, "Reordered mesh accepted")
	end
end
sources.CompactRig = "compact"
sources.Rthro = "rthro"
-- fs.readFile yields inside a coroutine, so read the module before the client runs.
local rthroSource = fs.readFile("cab/Rthro.luau")
sources.KitMotion = "greet"
env.require = function(module)
	if module == "compact" then
		return compactRig
	end
	if module == "rthro" then
		return luau.load(rthroSource, { environment = env })()
	end
	if module == "greet" then
		return function()
			return function(time, distance)
				assert(time == now, "wrong time")
				poseDistance = distance
				poses += 1
			end
		end
	end
	assert(module ~= nil, "missing source")
	assert(module ~= 4, "broken source")
	return "stub"
end
env.os = {
	clock = function()
		return now
	end,
}
env.warn = function()
	warnings += 1
end
env.task = {
	spawn = function(fn)
		fn()
	end,
	wait = function()
		return coroutine.yield()
	end,
}
local thread = coroutine.create(luau.load(fs.readFile("cab/TripoContacts.client.luau"), { environment = env }))
local function tickAt(t, x)
	now = t
	camera.CFrame = rb.CFrame.new(x, 0, 0)
	local ok, err = coroutine.resume(thread, 0.5)
	assert(ok, tostring(err))
end
local function proxy(i, hidden)
	assert(anchors[i].proxy.LocalTransparencyModifier == (if hidden then 1 else i / 10), "proxy visibility " .. i)
end
tickAt(0, 0)
tickAt(1, 0)
assert(live == 2 and skins == 2 and attempts == 2, "nearest pair")
camera.CFrame = rb.CFrame.new(80, 0, 0)
beat(0.05)
assert(#moved == 1 and moved[1].Z ~= 0, "stationary guide did not breathe")
camera.CFrame = rb.CFrame.new(400, 0, 0)
beat(0.05)
beat(0.05)
assert(#moved == 2 and moved[2].Z == 0, "guide did not settle or kept writing at distance")
proxy(1, true)
proxy(3, false)
tickAt(2, 300)
proxy(1, false)
proxy(3, true)
assert(live == 2 and skins == 2 and attempts == 3, "eviction")
tickAt(3, 800)
assert(skins == 0 and live == 0, "distance release")
anchors[2].online = false
anchors[3].online = false
denied = true
tickAt(4, 0)
tickAt(33, 0)
assert(attempts == 4 and warnings == 1 and live == 0, "retry backoff")
proxy(1, false)
denied = false
tickAt(34, 0)
proxy(1, true)
anchors[1].online = false
anchors[1].proxy.Parent = nil
remove(anchors[1])
assert(live == 0 and skins == 0, "streamed out")
proxy(1, false)
anchors[1].proxy.Parent = true
anchors[1].online = true
onCreate = function()
	anchors[1].online = false
	remove(anchors[1])
end
tickAt(35, 0)
assert(live == 0 and skins == 0, "late async result leaked")
proxy(1, false)
onCreate = nil
anchors[1].online = true
tickAt(36, 0)
proxy(1, true)
anchors[4].online, anchors[5].online = true, true
tickAt(37, 0)
tickAt(38, 0)
tickAt(66, 0)
assert(warnings == 3 and live == 1 and skins == 1, "isolated source failures")
proxy(1, true)
proxy(4, false)
proxy(5, false)
sources.TripoData3 = 3
tickAt(67, 0)
proxy(4, true)
assert(live == 2 and skins == 2, "late source failed to recover")
beat(0.02)
beat(0.02)
assert(poses == 0, "unthrottled gesture")
beat(0.02)
assert(poses == 1, "Kit not animated")
assert(poseDistance == math.huge, "remote animation")
camera.CFrame = rb.CFrame.new(119, 0, 0)
beat(0.05)
assert(poseDistance == math.huge, "camera greeted without character")
local root, humanoid = { Position = V(150, 0, -4) }, { Health = 100 }
player.Character = {
	FindFirstChild = function(_, name)
		return if name == "HumanoidRootPart" then root else nil
	end,
	FindFirstChildOfClass = function(_, name)
		return if name == "Humanoid" then humanoid else nil
	end,
}
beat(0.05)
assert(poseDistance > 26 and kitSkin.CFrame.LookVector.X == 0, "spectator triggered greeting")
root.Position = V(123, 0, -4)
beat(0.05)
local first = kitSkin.CFrame.LookVector.X
assert(poseDistance == 5 and first > 0 and first < 0.12, "failed to ease toward visitor")
for _ = 1, 30 do
	beat(0.05)
end
assert(kitSkin.CFrame.LookVector.X > first and kitSkin.CFrame.LookVector.X < 0.41, "turn limit")
assert(kitSkin.CFrame.Position == anchors[4].Position and anchors[4].CFrame.LookVector.X == 0, "anchor moved")
humanoid.Health = 0
for _ = 1, 30 do
	beat(0.05)
end
assert(poseDistance == math.huge and kitSkin.CFrame.LookVector.X == 0, "failed to reset")
destroy()
assert(not beat, "motion not disconnected")
proxy(1, false)
proxy(4, false)
tickAt(68, 0)
assert(not remove and live == 0 and skins == 0, "client teardown")
print("PASS guide cap, eviction, retry, detached proxy, delayed skin, missing and broken sources, visitor greeting, teardown")
