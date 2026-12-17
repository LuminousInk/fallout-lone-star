-- Exercise server Talk callbacks with the baked fallback and two private GUIs.
local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local env = table.clone(rb)
local root = rb.Instance.new("Folder")
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local slots =
	require("../fresh/Slots")(luau.load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = env })())
local calls, tagged, boards = {}, 0, 0
env.Instance = {
	new = function(class)
		if class ~= "ProximityPrompt" then
			return rb.Instance.new(class)
		end
		local key = { Enabled = true, Triggered = {} }
		function key.Triggered:Connect(fn)
			calls[key.ObjectText] = { key = key, fire = fn }
		end
		return key
	end,
}
local services = {
	CollectionService = {
		AddTag = function(_, anchor, tag)
			assert(tag == "DepotContact" and anchor:GetAttribute("TripoIndex") == tagged, "wrong tag")
			assert(anchor.Parent.HumanoidRootPart.Anchored and anchor.Parent.Head.Neck.Part0 == anchor.Parent.UpperTorso)
			tagged += 1
		end,
	},
	Debris = {
		AddItem = function(_, board, t)
			assert(t == 7 and board.Name == "DepotConversation", "conversation cleanup")
			boards += 1
		end,
	},
}
env.game = {
	GetService = function(_, key)
		return services[key]
	end,
}
env.script = { Parent = { Talk = luau.load(fs.readFile("fresh/Talk.luau"), { environment = env })() } }
env.require = function(m)
	return m
end
env.script.Parent.BodyRig = luau.load(fs.readFile("fresh/BodyRig.luau"), { environment = env })()
local guides = luau.load(fs.readFile("fresh/TripoActors.luau"), { environment = env })()
rb.implementMethod("Model", "PivotTo", function(self, cf)
	self.WorldPivot = cf
end)
local function put(parent, name, x, z)
	local model = bank[name]:Clone()
	model.Parent = parent
	return model, rb.CFrame.new(x, 25, z)
end
guides(root, { put = put }, slots)
assert(tagged == 5, "missing contacts")
local function player()
	local gui = rb.Instance.new("Folder")
	local char = { Health = 100 }
	function char:FindFirstChildOfClass()
		return self
	end
	function char:GetPivot()
		return self.pivot
	end
	return {
		Character = char,
		gui = gui,
		FindFirstChildOfClass = function()
			return gui
		end,
	}
end
local a, b = player(), player()
local function talk(who, name, offset)
	local p = calls[name]
	assert(p.key.ActionText == "Talk" and p.key.Parent.Parent.Name == name, "prompt detached")
	who.Character.pivot = p.key.Parent.CFrame * rb.CFrame.new(offset or 0, 0, 0)
	p.fire(who)
	local board = who.gui:FindFirstChild("DepotConversation")
	if board then
		return board.TextLabel.Text
	end
	return ""
end
for _, name in { "Archivist Vale", "Warden Sable", "Rook", "Kit", "Penny" } do
	assert(talk(a, name):find(name, 1, true) and #a.gui:GetChildren() == 1, "fallback talk")
end
assert(boards == 5 and #b.gui:GetChildren() == 0, "conversation leaked")
b.Character.Health = 0
talk(b, "Kit")
b.Character.Health = 100
talk(b, "Kit", 20)
calls.Kit.key.Enabled = false
talk(b, "Kit")
calls.Kit.key.Enabled = true
assert(boards == 5, "invalid talk")
root:SetAttribute("GovernorStage", "deliver")
assert(talk(b, "Archivist Vale"):find("Strawn"), "return direction")
root:SetAttribute("GovernorStage", "online")
assert(talk(b, "Archivist Vale"):find("running"), "online advice")
root:SetAttribute("hull", 18)
assert(talk(a, "Kit"):find("workshop") and talk(a, "Kit"):find("interchange"), "missing patch directions")
root:SetAttribute("remaining", 2)
root:SetAttribute("barricades", 4)
assert(
	talk(a, "Penny"):find("locked") and talk(a, "Rook"):find("underway") and talk(a, "Kit"):find("four"),
	"stale advice"
)
print("PASS all five guides, private replies, prompt range, life and camp updates")
