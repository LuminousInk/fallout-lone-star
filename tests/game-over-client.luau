-- The defeat card on a client: it shows for everyone, closes every other panel
-- and keeps them closed, has nothing to press, and reads the same for a player
-- who joins after the loss.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local rb = require("@lune/roblox")

local function signal()
	local s = { listeners = {} }
	function s:Connect(fn)
		table.insert(self.listeners, fn)
		return {}
	end
	function s:fire(...)
		for _, fn in self.listeners do
			fn(...)
		end
	end
	return s
end
-- A generic stand-in instance: properties are plain fields.
local function make(class)
	local obj = { ClassName = class, children = {}, changed = {} }
	function obj:IsA(name)
		return name == self.ClassName or (name == "ScreenGui" and self.ClassName == "ScreenGui")
	end
	function obj:GetPropertyChangedSignal(name)
		self.changed[name] = self.changed[name] or signal()
		return self.changed[name]
	end
	function obj:GetChildren()
		return self.children
	end
	return setmetatable(obj, {
		__newindex = function(self, key, value)
			rawset(self, key, value)
			if key == "Parent" and type(value) == "table" and value.children then
				table.insert(value.children, self)
				if value.ChildAdded then
					value.ChildAdded:fire(self)
				end
			end
		end,
	})
end

local function client(attributes)
	local camp = make("Folder")
	local attrSignals = {}
	function camp:GetAttribute(key)
		return attributes[key]
	end
	function camp:GetAttributeChangedSignal(key)
		attrSignals[key] = attrSignals[key] or signal()
		return attrSignals[key]
	end
	local playerGui = make("PlayerGui")
	playerGui.ChildAdded = signal()
	-- Panels that were already on screen when the camp fell.
	local panels = {}
	for _, name in { "CountyMap", "CampLedger", "Checkpoints", "CrewDesk", "Depot", "FirstWatch", "RoleKit" } do
		local gui = make("ScreenGui")
		gui.Name = name
		gui.Enabled = true
		gui.Parent = playerGui
		panels[name] = gui
	end
	local env = table.clone(rb)
	env.Instance = { new = make }
	env.warn = function() end
	local player = { WaitForChild = function() return playerGui end }
	env.game = { GetService = function() return { LocalPlayer = player } end }
	env.workspace = { WaitForChild = function() return camp end }
	env.script = { Parent = {} }
	env.require = function()
		-- AmberUI builds real Lune instances, so give it the stand-in factory too.
		local uiEnv = table.clone(rb)
		uiEnv.Instance = { new = make }
		return luau.load(fs.readFile("cab/AmberUI.luau"), { environment = uiEnv })()
	end
	luau.load(fs.readFile("cab/GameOver.client.luau"), { environment = env })()
	local card
	for _, gui in playerGui.children do
		if gui.Name == "GameOver" then
			card = gui
		end
	end
	return { camp = camp, signals = attrSignals, gui = playerGui, panels = panels, card = card }
end

-- A living camp changes nothing.
local alive = client({})
assert(alive.card and alive.card.Enabled == false, "no card while the yard stands")
for name, panel in alive.panels do
	assert(panel.Enabled == true, name .. " stays open while the yard stands")
end

-- The yard falls while the player is mid-game: the attribute signals close everything.
local attributes = { GameOver = true, GameOverWave = 12, GameOverText = "The yard burned.", GameOverNotice = "No way back." }
local mid = {}
local live = client(mid)
for key, value in attributes do
	mid[key] = value
end
live.signals.GameOver:fire()
assert(live.card.Enabled == true, "the card shows when the loss is latched")
for name, panel in live.panels do
	assert(panel.Enabled == (name == "Depot"), name .. " after the loss")
end
-- A late joiner reads the same attributes at start.
local late = client(attributes)
assert(late.card.Enabled == true, "the card shows for a late joiner")
for name, panel in late.panels do
	if name == "Depot" then
		assert(panel.Enabled == true, "the depot bar stays so the loss is readable")
	else
		assert(panel.Enabled == false, name .. " is closed for a late joiner")
	end
end
-- ...and no panel can be reopened, by any client script, afterwards.
for name, panel in late.panels do
	if name ~= "Depot" then
		panel.Enabled = true
		panel.changed.Enabled:fire()
		assert(panel.Enabled == false, name .. " reopened after the loss")
	end
end
-- A panel created after the loss is closed too.
local newcomer = make("ScreenGui")
newcomer.Name = "VendorBoard"
newcomer.Enabled = true
newcomer.Parent = late.gui
assert(newcomer.Enabled == false, "a new panel opened after the loss")
newcomer.Enabled = true
newcomer.changed.Enabled:fire()
assert(newcomer.Enabled == false, "a new panel was reopened after the loss")
-- The card text and the shade that blocks menu clicks.
local shade = late.card.children[1]
assert(shade.Active == true and shade.Size == rb.UDim2.fromScale(1, 1), "shade blocks clicks")
local seen = {}
local function walk(node)
	if node.Text and node.Text ~= "" then
		table.insert(seen, node.Text)
	end
	assert(node.ClassName ~= "TextButton", "a button on the defeat card")
	for _, child in node.children do
		walk(child)
	end
end
walk(late.card)
local text = table.concat(seen, "\n")
assert(text:find("THE YARD FELL ON WAVE 12", 1, true) and text:find("The yard burned.", 1, true) and text:find("No way back.", 1, true), "card text " .. text)

print("PASS defeat card: shown to late joiners, every panel closed and kept closed, nothing to press")
