-- Bind the shipped governor prompts to the same camp folder as the refinery.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
return function(root, commerce)
	local env = table.clone(rb)
	local file = require("@lune/process").args[1]
	local yard = if file
		then rb.deserializePlace(fs.readFile(file)):GetService("Workspace").Boneyard
		else rb.deserializeModel(fs.readFile("yard/Boneyard.rbxm"))[1]
	env.workspace = { Boneyard = yard }
	local governor = luau.load(fs.readFile("fresh/Governor.luau"), { environment = env })()
	local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
	local bible = luau.load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = env })()
	local slots = require("../../fresh/Slots")(bible)
	local function put(parent, id, x, z)
		local m = bank[id]:Clone()
		m.Parent = parent
		if id == "Crate" then
			assert(
				slots[5].key == "perdido" and x == slots[5].x + 56 and z == slots[5].z - 21,
				"Crate coordinate changed"
			)
			return m
		end
		assert(x == 25 and z == -56, "Control coordinate changed")
		return {
			FindFirstChildWhichIsA = function(_, class)
				return m:FindFirstChildWhichIsA(class)
			end,
			PivotTo = function(_, cf)
				assert(cf.Position.Y > 0, "Panel below turntable")
			end,
		},
			rb.CFrame.new(x, 0, z)
	end
	local triggers = {}
	local function prompt(model, name, _, cb)
		local key = rb.Instance.new("ProximityPrompt")
		key.Enabled = true
		key.Parent = model:FindFirstChildWhichIsA("BasePart")
		triggers[name] = {
			key = key,
			fire = function(player)
				cb(player, key)
			end,
		}
		return key
	end
	local payout = 0
	governor.install(root, { put = put }, slots, prompt, function(n)
		payout += n
	end, commerce)
	local crate, panel = triggers["Governor crate"], triggers["No. 6 control"]
	return {
		yard = yard,
		crate = crate.key,
		panel = panel.key,
		recover = crate.fire,
		deliver = panel.fire,
		paid = function()
			return payout
		end,
	}
end
