local fs = require("@lune/fs")
local luau = require("@lune/luau")
local env = table.clone(require("@lune/roblox"))
local now, streamed, mode = 0, true, "late"
local root = { Position = env.Vector3.new(0, 2, -7), Parent = {} }
local attrs = { VendorPost = env.CFrame.new(), VendorStock = 4, VendorHub = 2 }
local stand = {}
function stand:GetAttribute(key)
	return attrs[key]
end
function stand:IsDescendantOf()
	return streamed
end
local services = {
	CollectionService = {
		GetTagged = function(_, tag)
			assert(tag == "FreightVendor", "wrong tag")
			return { stand }
		end,
	},
	Players = { LocalPlayer = { Character = {
		FindFirstChild = function()
			return root
		end,
	} } },
	RunService = {
		IsStudio = function()
			return false
		end,
	},
}
local freed, removed, talking = 0, 0, nil
local function build(data)
	assert(data == "Mia", "wrong counter")
	if mode == "late" then
		streamed = false
	elseif mode == "denied" then
		error("no mesh budget")
	end
	return {
		clone = function()
			return {
				PivotTo = function(_, cf)
					assert(cf.Position.Magnitude < 0.001, "vendor floated")
				end,
				Destroy = function()
					removed += 1
				end,
			}
		end,
		frame = function(_, _, talk)
			talking = talk
		end,
		destroy = function()
			freed += 1
		end,
	}
end
local cleanup
env.script = {
	Parent = {
		VendorStock2 = "Mia",
		WorkshopMesh = build,
		VendorPose = luau.load(fs.readFile("cab/VendorPose.luau"), { environment = env })(),
	},
	Destroying = {
		Connect = function(_, fn)
			cleanup = fn
		end,
	},
}
env.require = function(m)
	return m
end
env.task = { wait = coroutine.yield }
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
local run = coroutine.create(luau.load(fs.readFile("cab/FreightVendors.client.luau"), { environment = env }))
local function step(delay)
	now += 0.1
	local ok, actual = coroutine.resume(run)
	assert(ok and delay == actual, tostring(actual))
end
step(0.5)
step(0.5)
assert(freed == 1 and removed == 0, "late load retained")
mode, streamed = "denied", true
step(60)
mode = "ready"
step(0.5)
step(0.06)
assert(not talking, "false sale")
attrs.VendorStock = 3
step(0.06)
assert(talking == 0, "missed trade")
streamed = false
step(0.5)
assert(freed == 2 and removed == 1, "stream-out leak")
streamed = true
step(0.06)
cleanup()
assert(freed == 3 and removed == 2, "shutdown leak")
print("PASS late load, mesh budget fallback, buyer selection, stock change, stream-out and shutdown")
