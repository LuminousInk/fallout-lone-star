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

-- Exercise the same prompt handler installed by the running wave loop.
local loop = fs.readFile("fresh/Loop.luau")
local handler = assert(loop:match("end, function%(stove%)(.-)end, function%(counter%)"))
local use
local bind = require("@lune/luau").load("return function(stove)" .. handler .. "end", {
	environment = {
		salvageClaim = salvage,
		prompt = function(model, label, action, callback)
			assert(label == "Stimpak" and action == "Use / +35 HP", "wrong prompt")
			use = callback
			local k = rb.Instance.new("ProximityPrompt")
			k.Enabled = true
			k.Parent = model:GetChildren()[1]
			return k
		end,
	},
})()
local aid = rb.Instance.new("Model")
aid.Name = "Stimpak"
aid.Parent = scene
local part = rb.Instance.new("Part")
part:SetAttribute("RestTransparency", 0.25)
part.Transparency = 0.25
part.Parent = aid
bind(aid)
local button = part:GetChildren()[1]
local actor = { Health = 100, MaxHealth = 100 }
local patient = { Character = {
	FindFirstChildOfClass = function()
		return actor
	end,
} }
use(patient, button)
assert(button.Enabled and #pending == 0, "healthy player consumed dose")
actor.Health = 42
use(patient, button)
assert(actor.Health == 77 and not button.Enabled and part.Transparency == 1, "dose not consumed")
advance(359)
assert(not button.Enabled, "early refill")
advance(360)
assert(button.Enabled and part.Transparency == 0.25, "missing refill")
use(patient, button)
assert(actor.Health == 100, "heal exceeded health cap")
print("PASS Stimpak health gate, +35, depletion, three-minute refill and HP cap")
