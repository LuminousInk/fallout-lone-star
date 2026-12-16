local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local scene = rb.Instance.new("Folder")
local now = 0
local pending = {}
local function schedule(seconds, callback)
	table.insert(pending, { due = now + seconds, callback = callback })
end
local function advance(time)
	now = time
	for i = #pending, 1, -1 do
		if pending[i].due <= now then
			table.remove(pending, i).callback()
		end
	end
end
local salvage = require("@lune/luau").load(fs.readFile("fresh/SalvageClaim.luau"), {
	environment = { workspace = scene, task = { delay = schedule } },
})()
local scrap = 0
local function fixture(amount, duration)
	local crate = rb.Instance.new("Model")
	crate.Parent = scene
	local key = rb.Instance.new("ProximityPrompt")
	key.Parent = crate
	key.Enabled = true
	return crate, key, salvage(crate, function(n)
		scrap += n
	end, amount, duration)
end
local box, key, claim = fixture(4, 90)
claim("host", key)
claim("guest", key)
assert(scrap == 4 and not key.Enabled and #pending == 1, "duplicate salvage")
local other, short, collect = fixture(2, 30)
collect("guest", short)
advance(30)
assert(scrap == 6 and short.Enabled and not key.Enabled, "cooldowns should be independent")
advance(89)
key.Enabled = true
claim("guest", key)
assert(scrap == 6, "early prompt reset bypassed cooldown")
advance(90)
claim("guest", key)
assert(scrap == 10 and not key.Enabled, "second claim at 90 seconds")
box.Parent = nil
advance(180)
assert(not key.Enabled, "detached prompt revived")
key.Enabled = true
claim("host", key)
short.Parent = box
collect("guest", short)
assert(other.Parent == scene and scrap == 10 and #pending == 0, "stale prompt paid out")
print("PASS shared salvage, 30/90-second resets, early reset, detached and moved prompts")
