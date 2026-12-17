-- Small station board during the first spawn. Keep progress visible while the crew can already walk.
local player = game:GetService("Players").LocalPlayer
local gui = player:WaitForChild("PlayerGui")
local camp = workspace:WaitForChild("Strawn", 60)
if not camp or camp:GetAttribute("Ready") then
	return
end
local card = Instance.new("ScreenGui")
card.Name = "Arrival"
card.ResetOnSpawn = false
local board = Instance.new("Frame")
board.AnchorPoint = Vector2.new(0.5, 1)
board.Position = UDim2.fromScale(0.5, 0.89)
board.Size = UDim2.new(0.9, 0, 0, 64)
board.BorderSizePixel = 0
board.BackgroundColor3 = Color3.fromRGB(33, 37, 33)
board.Parent = card
local limit = Instance.new("UISizeConstraint")
limit.MaxSize = Vector2.new(350, 64)
limit.Parent = board
local function line(y, size, color)
	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, -16, 0, 24)
	t.Position = UDim2.fromOffset(8, y)
	t.BackgroundTransparency = 1
	t.TextColor3 = color
	t.TextSize = size
	t.Font = Enum.Font.Highway
	t.Parent = board
	return t
end
line(6, 14, Color3.fromRGB(222, 161, 85)).Text = "LONE STAR    /    STRAWN STATION"
local status = line(30, 18, Color3.fromRGB(244, 227, 188))
local function refresh()
	status.Text = camp:GetAttribute("Arrival") or "Waiting for dispatch"
end
local link = camp:GetAttributeChangedSignal("Arrival"):Connect(refresh)
refresh()
card.Parent = gui
while not camp:GetAttribute("Ready") do
	camp:GetAttributeChangedSignal("Ready"):Wait()
end
link:Disconnect()
card:Destroy()
