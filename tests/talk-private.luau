-- Run the private reply path with two players and a deterministic Debris queue.
local rb, fs, luau = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau")
local env = table.clone(rb)
local prompt
env.Instance = {
	new = function(class)
		if class ~= "ProximityPrompt" then
			return rb.Instance.new(class)
		end
		prompt = { Enabled = true, Triggered = {
			Connect = function(_, fn)
				prompt.fire = fn
			end,
		} }
		return prompt
	end,
}
local queue = {}
local debris = {
	AddItem = function(_, item, seconds)
		assert(seconds == 7 and item.Name == "DepotConversation", "missing scheduled cleanup")
		table.insert(queue, item)
	end,
}
env.game = {
	GetService = function(_, id)
		assert(id == "Debris", "unexpected service")
		return debris
	end,
}
local attach = luau.load(fs.readFile("fresh/Talk.luau"), { environment = env })()
local anchor = rb.Instance.new("Part")
anchor.CFrame = rb.CFrame.new(82, 8, 17)
anchor.Parent = rb.Instance.new("Folder")
local function player()
	local char = { Health = 100, pivot = anchor.CFrame }
	function char:GetPivot()
		return self.pivot
	end
	function char:FindFirstChildOfClass(class)
		assert(class == "Humanoid", "unexpected character lookup")
		return self
	end
	return {
		Character = char,
		gui = rb.Instance.new("Folder"),
		FindFirstChildOfClass = function(self, class)
			assert(class == "PlayerGui", "unexpected GUI lookup")
			return self.gui
		end,
	}
end
local a, b = player(), player()
local visits = { [a] = 0, [b] = 0 }
local speaker = string.rep("N", 24)
local body = string.rep("abcd ", 18)
attach(anchor, speaker, 4, function(who)
	assert(visits[who], "wrong player passed to reply")
	visits[who] += 1
	return if visits[who] == 1 then body else tostring(visits[who])
end)
local function checkEmpty()
	assert(visits[a] == 0 and #queue == 0 and #a.gui:GetChildren() == 0, "invalid request advanced reply")
end
assert(prompt.KeyboardKeyCode == rb.Enum.KeyCode.C and prompt.GamepadKeyCode == rb.Enum.KeyCode.ButtonY, "keep Talk separate from the T desk shortcut")
a.Character.pivot = anchor.CFrame * rb.CFrame.new(prompt.MaxActivationDistance + 2.1, 0, 0)
prompt.fire(a)
a.Character.pivot = anchor.CFrame
a.Character.Health = 0
prompt.fire(a)
a.Character.Health = 100
prompt.Enabled = false
prompt.fire(a)
prompt.Enabled = true
prompt.Parent = nil
prompt.fire(a)
prompt.Parent = anchor
local gui = a.gui
a.gui = nil
prompt.fire(a)
a.gui = gui
checkEmpty()
prompt.fire(a)
local first = a.gui.DepotConversation
assert(first.Adornee == anchor and first.TextLabel.Text == speaker .. "\n" .. body, "wrong initial message")
assert(
	first.Size.X.Offset >= 300
		and first.Size.Y.Offset >= 100
		and first.TextLabel.TextWrapped
		and first.TextLabel.TextScaled,
	"missing long-text allowance"
)
assert(first.TextLabel.UITextSizeConstraint.MinTextSize >= 13, "unreadable text")
assert(#b.gui:GetChildren() == 0 and #queue == 1 and queue[1] == first, "private board leaked")
prompt.fire(b)
prompt.fire(a)
local second = a.gui.DepotConversation
assert(visits[a] == 2 and visits[b] == 1 and second.TextLabel.Text == speaker .. "\n2", "shared reply cursor")
assert(b.gui.DepotConversation.TextLabel.Text == speaker .. "\n" .. body, "stale peer text")
assert(#a.gui:GetChildren() == 1 and first ~= second and #queue == 3, "replacement or expiry missing")
queue[1]:Destroy()
queue[2]:Destroy()
assert(#b.gui:GetChildren() == 0 and a.gui.DepotConversation == second, "stale timer cleared current message")
queue[3]:Destroy()
assert(#a.gui:GetChildren() == 0, "conversation retained after expiry")
print("PASS player identity, death, range, prompt and GUI guards, 90-character wrap, private replacement and expiry")
