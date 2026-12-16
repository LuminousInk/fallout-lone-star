-- Exercise the freight client's service callbacks using one triangle.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local load = require("@lune/luau").load
local raw = buffer.create(31)
for offset, n in { [0] = 3, [2] = 1, [10] = 512, [18] = 512, [24] = 1, [26] = 2 } do
	buffer.writeu16(raw, offset, n)
end
local env = table.clone(rb)
local meshes, parts, attempts, warnings = 0, 0, 0, 0
local fail, during, deferred, teardown
local function noop()
	return 1
end
local displayed = {}
local function allocation(part)
	local dead = false
	if part then
		parts += 1
	else
		meshes += 1
	end
	return {
		AddVertex = noop,
		AddTriangle = noop,
		AddColor = noop,
		AddNormal = noop,
		SetFaceColors = noop,
		SetFaceNormals = noop,
		Clone = function(self)
			local copy = allocation(true)
			copy.Color = self.Color
			copy.Material = self.Material
			table.insert(displayed, copy)
			return copy
		end,
		Destroy = function()
			assert(not dead, "double release")
			dead = true
			if part then
				parts -= 1
			else
				meshes -= 1
			end
		end,
	}
end
local function signal()
	return {
		Connect = function(self, fn)
			self.fire = fn
			return {
				Disconnect = function()
					self.fire = nil
				end,
			}
		end,
	}
end
local added, removed = signal(), signal()
local services = {
	CollectionService = {
		GetTagged = function()
			return {}
		end,
		GetInstanceAddedSignal = function()
			return added
		end,
		GetInstanceRemovedSignal = function()
			return removed
		end,
	},
	EncodingService = {
		Base64Decode = function()
			return raw
		end,
	},
	AssetService = {
		CreateEditableMesh = function()
			attempts += 1
			return allocation(false)
		end,
		CreateEditableMeshAsync = function()
			return allocation(false)
		end,
		CreateMeshPartAsync = function()
			if during then
				during()
			end
			assert(not fail, "low memory")
			return allocation(true)
		end,
	},
}
env.game = {
	GetService = function(_, name)
		return services[name]
	end,
}
env.workspace = {}
env.task = {
	defer = function(fn)
		assert(not deferred, "parallel workers")
		deferred = fn
	end,
	wait = noop,
}
local function finish()
	local worker = assert(deferred, "worker was never scheduled")
	deferred = nil
	worker()
end
env.require = function()
	return "stub"
end
env.Content = { fromObject = noop }
env.script = {
	Parent = {
		WaitForChild = function()
			return {
				FindFirstChild = function(_, name)
					return { Name = name }
				end,
			}
		end,
	},
	Destroying = {
		Once = function(_, fn)
			teardown = fn
		end,
	},
}
env.warn = function()
	warnings += 1
end
local function wagon(name)
	local base = {
		CFrame = rb.CFrame.new(),
		LocalTransparencyModifier = 0.2,
		IsA = function()
			return true
		end,
	}
	return {
		base = base,
		style = name,
		GetAttribute = function(self, key)
			return if key == "Wagon" then self.style else self.tint
		end,
		IsDescendantOf = function()
			return true
		end,
		FindFirstChild = function()
			return base
		end,
		GetChildren = function()
			return { base }
		end,
	}
end
load(fs.readFile("cab/Freight.client.luau"), { environment = env })()
assert(not deferred and attempts == 0, "allocated on an empty railway")
local a, b, c = wagon("flat"), wagon("flat"), wagon("oxide")
a.tint = rb.Color3.fromRGB(173, 121, 85)
added.fire(a)
finish()
added.fire(b)
assert(
	displayed[1].Material == rb.Enum.Material.CorrodedMetal and displayed[1].Color == a.tint,
	"wreck lost its finish"
)
assert(displayed[2].Color == rb.Color3.new(1, 1, 1) and not displayed[2].Material, "wreck tarnished shared template")
assert(attempts == 1 and meshes == 1 and parts == 3 and a.base.LocalTransparencyModifier == 1, "template sharing")
a.style = nil
removed.fire(a)
assert(a.base.LocalTransparencyModifier == 0.2 and parts == 2 and meshes == 1, "first wagon streamed out")
added.fire(c)
during = function()
	removed.fire(c)
end
finish()
assert(parts == 2 and meshes == 1 and c.base.LocalTransparencyModifier == 0.2, "late creation leaked")
during = nil
removed.fire(b)
assert(meshes == 0 and parts == 0, "unused template held")
fail = true
added.fire(b)
finish()
assert(warnings == 1 and meshes == 0 and parts == 0 and b.base.LocalTransparencyModifier == 0.2, "fixed mesh fallback")
removed.fire(b)
fail = false
added.fire(b)
added.fire(c)
finish()
assert(meshes == 2 and parts == 4, "streaming re-entry")
teardown()
assert(
	not added.fire and not removed.fire and meshes == 0 and parts == 0 and c.base.LocalTransparencyModifier == 0.2,
	"teardown"
)
print("PASS freight shares one template per active style and releases after removal, allocation failure and teardown")
