local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local args = require("@lune/process").args
assert(args[1] and args[2] and args[1] ~= args[2], "Expected separate input and review place paths")
local game = rb.deserializePlace(fs.readFile(args[1]))
local world = game:GetService("Workspace")
local cam = world:FindFirstChildOfClass("Camera") or rb.Instance.new("Camera")
cam.Name = "Camera"
cam.Parent = world
local focus = rb.Vector3.new(0, 6, -12)
cam.CFrame = rb.CFrame.lookAt(rb.Vector3.new(78, 455, 575), focus)
cam.Focus = rb.CFrame.new(focus)
cam.FieldOfView = 48
world.CurrentCamera = cam
local bank = game:GetService("ServerStorage"):FindFirstChild("SkyRigs")
if bank then bank.StarterCharacter.Parent = game:GetService("StarterPlayer") end
local bytes = rb.serializePlace(game)
local check = rb.deserializePlace(bytes):GetService("Workspace")
assert(check.CurrentCamera and check.Boneyard.Shed_09.WestTek_TankCar_17, "Missing review camera or yard")
fs.writeFile(args[2], bytes)
print("Review place", #bytes, #check.Boneyard:GetDescendants(), "yard instances")
