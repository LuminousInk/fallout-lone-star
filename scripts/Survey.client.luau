-- Standalone Studio inspection. No gameplay remotes, structures or road surfaces.
local storage = game:GetService("ReplicatedStorage")
local input = game:GetService("UserInputService")
local terrain = require(storage.world.TerrainBuilder)
local slots = require(storage.Slots)(require(storage.Bible))
local cfg = require(storage.Plan)(slots)
cfg.roads = {}
terrain.ConfigureAtmosphereAndPalette()
local camera = workspace.CurrentCamera
local x, z, alt = 1260, 5580, 510
local gui = Instance.new("ScreenGui")
gui.Name = "Relief"
gui.Parent = game.Players.LocalPlayer:WaitForChild("PlayerGui")
local info = Instance.new("TextLabel")
info.Size = UDim2.new(1, 0, 0, 35)
info.BackgroundColor3 = Color3.fromRGB(21, 34, 31)
info.TextColor3 = Color3.fromRGB(245, 225, 182)
info.Font = Enum.Font.Code
info.TextScaled = true
info.Parent = gui
local count = 0
local function axis(a, b)
	return (if input:IsKeyDown(a) then 1 else 0) - (if input:IsKeyDown(b) then 1 else 0)
end
input.InputBegan:Connect(function(key, used)
	if used then
		return
	end
	local site = slots[key.KeyCode.Value - Enum.KeyCode.Zero.Value]
	if site then
		x, z = site.x, site.z
	end
end)
game:GetService("RunService"):BindToRenderStep("Relief", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local speed = math.min(dt, 0.1) * alt * 0.68
	x = math.clamp(x + axis(Enum.KeyCode.D, Enum.KeyCode.A) * speed, -8192, 8192)
	z = math.clamp(z + axis(Enum.KeyCode.S, Enum.KeyCode.W) * speed, -8192, 8192)
	alt = math.clamp(alt + axis(Enum.KeyCode.E, Enum.KeyCode.Q) * speed, 240, 4200)
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = CFrame.lookAt(Vector3.new(x, alt, z + alt * 0.52), Vector3.new(x, 0, z))
	info.Text = string.format(
		"  BRAZOS   /   WASD pan    Q E altitude    1-9 sites     X %d    Z %d     %d / 16384 tiles  ",
		x,
		z,
		count
	)
end)
local done = {}
local last = os.clock()
local function write(a, b)
	if a < -64 or b < -64 or a > 63 or b > 63 then
		return
	end
	local k = (a + 64) * 128 + b + 64
	if done[k] then
		return
	end
	cfg.minChunkX, cfg.maxChunkX, cfg.minChunkZ, cfg.maxChunkZ = a, a, b, b
	terrain.BuildRegion(cfg)
	done[k] = true
	count += 1
	if os.clock() - last > 0.007 then
		task.wait()
		last = os.clock()
	end
	if count == 1 or count % 256 == 0 then
		workspace:SetAttribute("SurveyTiles", count)
	end
end
while count < 16384 do
	local a, b = math.floor(x / 128), math.floor(z / 128)
	write(a, b)
	for r = 1, 128 do
		for i = -r, r - 1 do
			write(a + i, b - r)
			write(a + r, b + i)
			write(a - i, b + r)
			write(a - r, b - i)
		end
		if math.abs(a - x / 128) > 2 or math.abs(b - z / 128) > 2 then
			break
		end
	end
end
