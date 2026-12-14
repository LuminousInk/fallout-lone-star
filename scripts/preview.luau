-- Produce a Studio-editable preview using the same art kit as the game server.
-- Run from the project root after Rojo. The place's runtime discards this model.
local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local luau = require("@lune/luau")
local process = require("@lune/process")
local input, output = process.args[1], process.args[2]
assert(input and output and input ~= output, "Usage: lune run scripts/preview.luau build/raw.rbxl FalloutLoneStar.rbxl")
local game = rb.deserializePlace(fs.readFile(input))
local workspace = game:GetService("Workspace")
local V, F = rb.Vector3.new, rb.CFrame.new
local old = workspace:FindFirstChild("Preview")
if old then old:Destroy() end
assert(not workspace:FindFirstChild("Frontier"), "Unexpected runtime world in place source")

-- Terrain's density field is engine-only. A thin ground proxy makes this file
-- portable without serializing voxel chunks or modifying the user's Terrain.
local terrain = workspace:FindFirstChildOfClass("Terrain")
if not terrain then
	terrain = rb.Instance.new("Terrain")
	terrain.Name = "Terrain"
	terrain.Parent = workspace
end
local env = {game=game, workspace=workspace}
for _,name in {"Instance", "Enum", "Vector2", "Vector3", "CFrame", "Color3", "Region3",
	"ColorSequence", "NumberRange", "NumberSequence", "NumberSequenceKeypoint", "UDim2"} do
	env[name]=rb[name]
end
local source = game:GetService("ServerScriptService").Game.World.Source
local world = luau.load(source,{environment=env,debugName="World.luau"})()
local tower = world.build(true)
assert(tower.PrimaryPart and tower:IsDescendantOf(workspace.Frontier),"Missing tower")
local preview = workspace.Frontier
preview.Name = "Preview"
local ground = rb.Instance.new("Part")
ground.Name = "Land • detailed terrain generated at runtime"
ground.Size = V(1540,14,1540)
ground.CFrame = F(0,-7,0)
ground.Anchored = true
ground.Material = rb.Enum.Material.Sand
ground.Color = rb.Color3.fromRGB(163,118,85)
ground.TopSurface = rb.Enum.SurfaceType.Smooth
ground.BottomSurface = rb.Enum.SurfaceType.Smooth
ground.Parent = preview
local camera = workspace:FindFirstChildOfClass("Camera") or rb.Instance.new("Camera")
camera.Name = "Camera"
camera.Parent = workspace
local target = V(0,13,0)
camera.CFrame = rb.CFrame.lookAt(V(11.5,8.75,54),target)
camera.Focus = F(target)
camera.FieldOfView = 54
workspace.CurrentCamera = camera
local data=rb.serializePlace(game)
local roundtrip=rb.deserializePlace(data):GetService("Workspace")
local count=#roundtrip.Preview:GetDescendants()
assert(count>3000 and roundtrip.Preview:FindFirstChild("Dryline Station"),"Preview lost during serialization")
fs.writeFile(output,data)
print(("Wrote %s • %d preview objects • %d bytes"):format(output,count,#data))
