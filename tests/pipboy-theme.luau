-- Pip-Boy theme: palette mapping, typography, chrome and layout safety.
local fs, luau = require("@lune/fs"), require("@lune/luau")
local rb = require("@lune/roblox")
local env = table.clone(rb)
env.game = {
	GetService = function()
		error("no editable image in the test")
	end,
}
env.Content = { fromObject = function(x) return x end }
local UI = luau.load(fs.readFile("cab/AmberUI.luau"), { environment = env })()
local C, Enum, UDim, UDim2 = rb.Color3, rb.Enum, rb.UDim, rb.UDim2

local function hsv(color)
	return color:ToHSV()
end

-- Neutrals and the old cream, tan and olive palette become phosphor green.
for _, color in { C.fromRGB(251, 236, 201), C.fromRGB(31, 35, 33), C.fromRGB(255, 255, 255), C.fromRGB(21, 23, 14), C.fromRGB(101, 78, 43) } do
	local mapped = UI.tone(color)
	local h = hsv(mapped)
	assert(math.abs(h - 0.375) < 0.01 or select(3, hsv(mapped)) < 0.02, "phosphor hue for " .. tostring(color))
end
-- Saturated amber, reds and blues keep their meaning.
for _, color in { C.fromRGB(246, 193, 65), C.fromRGB(255, 190, 86), UI.rust, C.fromRGB(60, 120, 255), C.fromRGB(200, 40, 40) } do
	assert(UI.tone(color) == color, "accent kept " .. tostring(color))
end
-- Idempotent: a second pass changes nothing, so property hooks settle.
for r = 0, 255, 51 do
	for g = 0, 255, 51 do
		for b = 0, 255, 51 do
			local once = UI.tone(C.fromRGB(r, g, b))
			assert(UI.tone(once) == once, "tone is idempotent")
		end
	end
end
-- Brightness survives so contrast stays readable.
local text = UI.tone(C.fromRGB(240, 228, 197))
assert(select(3, hsv(text)) > 0.9, "text stays bright")
assert(select(3, hsv(UI.tone(C.fromRGB(21, 23, 14)))) < 0.15, "fills stay dark")

-- Shared constructors use the monospaced faces and keep the 44 px target.
local root = rb.Instance.new("Frame")
local card = UI.card(root, "Test", 400, 300)
assert(card.BackgroundColor3 == UI.fill and card.UIStroke.Color == UI.stroke, "card palette")
local label = UI.label(card, "x", 14, nil, false)
assert(label.Font == Enum.Font.Code, "body type")
assert(UI.label(card, "x", 30, UI.rust, true).Font == Enum.Font.RobotoMono, "heading type")
local button = UI.button(card, "go", 10)
assert(button.Size.X.Offset == 44 and button.Size.Y.Offset == 44 and button.Font == Enum.Font.Code, "tap target and type")

-- Skin a panel that keeps its own palette.
local panel = rb.Instance.new("Frame")
panel.Size = UDim2.fromOffset(400, 300)
panel.BackgroundColor3 = C.fromRGB(45, 50, 46)
panel.BackgroundTransparency = 0.2
local sheet = rb.Instance.new("TextLabel")
sheet.Font = Enum.Font.GothamMedium
sheet.TextSize = 14
sheet.Text = "Settlers: 12"
sheet.TextColor3 = C.fromRGB(251, 236, 201)
sheet.Parent = panel
local title = rb.Instance.new("TextLabel")
title.Font = Enum.Font.GothamBold
title.TextSize = 28
title.TextColor3 = C.fromRGB(239, 194, 115)
title.Parent = panel
local corner = rb.Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = panel
local pill = rb.Instance.new("UICorner")
pill.CornerRadius = UDim.new(0.5, 0)
pill.Parent = sheet
for _, inst in { panel, sheet, title, corner, pill } do
	UI.skin(inst)
end
assert(sheet.Font == Enum.Font.Code and sheet.Text == "Settlers: 12", "body font swapped, text kept")
assert(title.Font == Enum.Font.RobotoMono and title.TextColor3 == C.fromRGB(239, 194, 115), "heading font, amber kept")
assert(hsv(sheet.TextColor3) > 0.36 and hsv(sheet.TextColor3) < 0.39, "label recolored to phosphor")
assert(hsv(panel.BackgroundColor3) > 0.36 and hsv(panel.BackgroundColor3) < 0.39, "panel recolored")
assert(corner.CornerRadius == UDim.new(0, 2) and pill.CornerRadius == UDim.new(0.5, 0), "glass squared, pills round")
local chrome = panel:FindFirstChild("PhosphorChrome")
assert(chrome and #chrome:GetChildren() == 8, "brackets without scanlines when no editable image")
assert(panel.Size == UDim2.fromOffset(400, 300), "size untouched")
UI.skin(panel)
assert(#panel:GetChildren() == 4, "chrome is added once")

-- A list layout would arrange chrome as content, so layout panels get none.
local list = rb.Instance.new("Frame")
list.Size = UDim2.fromOffset(400, 300)
rb.Instance.new("UIListLayout").Parent = list
UI.skin(list)
assert(list:FindFirstChild("PhosphorChrome") == nil, "no chrome inside layouts")
-- A layout added later removes existing chrome.
local late = rb.Instance.new("Frame")
late.Size = UDim2.fromOffset(400, 300)
UI.skin(late)
assert(late:FindFirstChild("PhosphorChrome"), "chrome before layout")
local layout = rb.Instance.new("UIListLayout")
layout.Parent = late
UI.skin(layout)
assert(late:FindFirstChild("PhosphorChrome") == nil, "chrome removed when a layout arrives")
-- Opt out.
local opt = rb.Instance.new("TextLabel")
opt:SetAttribute("NoPhosphor", true)
opt.Font = Enum.Font.Gotham
UI.skin(opt)
assert(opt.Font == Enum.Font.Gotham, "opt out")
print("PASS Pip-Boy palette, idempotent tone, type, chrome, layout safety and opt out")
