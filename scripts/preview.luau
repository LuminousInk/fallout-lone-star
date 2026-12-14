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
local modules = game:GetService("ServerScriptService").Game
-- Lune serializes the legacy Font enum as an incompatible FontFace. Keep the
-- default editor font on the sign artist's guarded assignments in preview.
local fontless = table.clone(env)
fontless.Enum = setmetatable({}, {__index=function(_,key)
	if key=="Font" then return nil end
	return rb.Enum[key]
end})
local yard=luau.load(modules.Yard.Source,{environment=fontless,debugName="Yard.luau"})()
env.script=modules.World
env.require=function(module)
	assert(module==modules.Yard,"Unknown preview dependency")
	return yard
end
local world=luau.load(modules.World.Source,{environment=env,debugName="World.luau"})()
local station=world.build(true)
assert(station.PrimaryPart and station:IsDescendantOf(workspace.Frontier),"Missing roundhouse")
local preview = workspace.Frontier
preview.Name = "Preview"
local function caliche(x1,z1,x2,z2)
	local ground=rb.Instance.new("Part")
	ground.Name="Caliche • painted terrain at runtime"
	ground.Size=V(x2-x1,14,z2-z1)
	ground.CFrame=F((x1+x2)/2,-7,(z1+z2)/2)
	ground.Anchored=true
	ground.Material=rb.Enum.Material.Sand
	ground.Color=rb.Color3.fromRGB(163,121,88)
	ground.TopSurface=rb.Enum.SurfaceType.Smooth
	ground.BottomSurface=rb.Enum.SurfaceType.Smooth
	ground.Parent=preview
end
-- The old pump gallery at (40,368) is a real below-grade space.
caliche(-770,-770,770,328)
caliche(-770,408,770,770)
caliche(-770,328,4,408)
caliche(76,328,770,408)
local camera = workspace:FindFirstChildOfClass("Camera") or rb.Instance.new("Camera")
camera.Name = "Camera"
camera.Parent = workspace
local target = V(1,5,-14)
camera.CFrame = rb.CFrame.lookAt(V(-30,17,58),target)
camera.Focus = F(target)
camera.FieldOfView = 54
workspace.CurrentCamera = camera
local data=rb.serializePlace(game)
local roundtrip=rb.deserializePlace(data):GetService("Workspace")
local contents=roundtrip.Preview:GetDescendants()
local count=#contents
assert(count>3000 and roundtrip.Preview:FindFirstChild("Roundhouse"),"Preview lost during serialization")
assert(roundtrip.Preview.Roundhouse.PrimaryPart and roundtrip.CurrentCamera,"Missing arrival scene")
for _,name in {"Cotton Gin","Hotel Settles","Webb Field","Poseidon Oil","Signal Hill","The Sink"} do
	assert(roundtrip.Preview:FindFirstChild(name),"Missing district: "..name)
end
-- The repaired generator can activate hidden fixtures in play. The starting
-- scene must never have lit signs, active furnaces, or a powered yard.
for _,object in contents do
	if object:IsA("Light") or object:IsA("Fire") or object:IsA("Smoke") then
		assert(not object.Enabled,"Live fixture in derelict preview: "..object.Name)
	elseif object:IsA("BasePart") and object.Material==rb.Enum.Material.Neon then
		assert(object.Transparency==1,"Emissive part in derelict preview: "..object.Name)
	end
end
fs.writeFile(output,data)
print(("Wrote %s • %d preview objects • %d bytes"):format(output,count,#data))
