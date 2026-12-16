local rb, fs, luau = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau")
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local V, F = rb.Vector3.new, rb.CFrame.new
local env = table.clone(rb)
local function signal()
	local s = {}
	function s:Connect(fn)
		self.fire = fn
		return {
			Disconnect = function()
				self.fire = nil
			end,
		}
	end
	return s
end
local beat = signal()
local crew = {}
local services = { RunService = { Heartbeat = beat }, Players = {
	GetPlayers = function()
		return crew
	end,
} }
env.game = {
	GetService = function(_, name)
		return services[name]
	end,
}
env.workspace = {}
env.script = { Destroying = signal() }
luau.load(fs.readFile("cab/CabHeadroom.client.luau"), { environment = env })()

local function rider(model, scale, driver)
	local car = bank[model]
	local roof = if model == "Buggy" then car.interior else car.roof
	local frame = F(170, 20, 70) * rb.CFrame.Angles(0.31, -1.5, -0.24)
	local body = {
		Name = model,
		FindFirstChild = function(_, key)
			if key == roof.Name then
				return {
					Size = roof.Size * scale,
					CFrame = frame * F(roof.CFrame.Position * scale),
					IsA = function(_, class)
						return class == "BasePart"
					end,
				}
			end
		end,
	}
	local seat = { Parent = body, Name = if driver then "Cab" else "Passenger", present = true }
	function seat:IsDescendantOf(world)
		return self.present and world == env.workspace
	end
	local human = { SeatPart = if driver then seat else nil }
	local torso = {}
	function torso:GetJoints()
		return if driver then {} else { { Name = "SeatWeld", Part1 = torso, Part0 = seat } }
	end
	local items = {}
	local function item(class, height)
		local position = car:GetAttribute(if driver then "VehicleSeat" else "SeatRR") * scale
		if car.Name == "Pickup" then
			position -= rb.Vector3.new(0, 0.36, 0)
		end
		local handle = {
			Size = V(1.6, 0.4, 0.2),
			CFrame = frame
				* F(position.X, (roof.CFrame.Y + roof.Size.Y / 2) * scale + height, position.Z)
				* rb.CFrame.Angles(0, 0, math.pi / 2),
			LocalTransparencyModifier = 0.2,
			IsA = function(_, kind)
				return kind == "BasePart"
			end,
		}
		table.insert(items, {
			IsA = function(_, kind)
				return kind == class
			end,
			FindFirstChild = function(_, key)
				return if key == "Handle" then handle else nil
			end,
		})
		return handle
	end
	local hat, hair, tool = item("Accessory", -0.55), item("Accessory", -0.9), item("Tool", 1)
	local character = {
		Parent = env.workspace,
		FindFirstChildOfClass = function()
			return human
		end,
		FindFirstChild = function(_, name)
			return if name == "LowerTorso" then torso else nil
		end,
		GetChildren = function()
			return items
		end,
	}
	table.insert(crew, { Character = character })
	return { seat = seat, human = human, hat = hat, hair = hair, tool = tool }
end
local driver = rider("Buggy", 0.87, true)
local passenger = rider("Pickup", 0.82, false)
beat.fire(0.16)
for _, riderState in { driver, passenger } do
	assert(riderState.hat.LocalTransparencyModifier == 1, "roof clipping")
	assert(
		riderState.hair.LocalTransparencyModifier == 0.2 and riderState.tool.LocalTransparencyModifier == 0.2,
		"unrelated item hidden"
	)
end
driver.human.SeatPart = nil
passenger.seat.present = false
beat.fire(0.16)
assert(
	driver.hat.LocalTransparencyModifier == 0.2 and passenger.hat.LocalTransparencyModifier == 0.2,
	"exit or stream-out"
)
passenger.seat.present = true
beat.fire(0.16)
assert(passenger.hat.LocalTransparencyModifier == 1, "stream-in missed")
env.script.Destroying.fire()
assert(not beat.fire and passenger.hat.LocalTransparencyModifier == 0.2, "cleanup")
print("PASS sloped buggy and pickup, driver, remote passenger, hat, hair, tool, exit and streaming")

local steps = {}
function services.RunService:BindToRenderStep(name, priority, fn)
	steps[name] = { priority, fn }
end
function services.RunService:UnbindFromRenderStep(name)
	steps[name] = nil
end
services.VRService = { VREnabled = false }
local seat = { Name = "Cab", Parent = { Name = "Buggy" }, CFrame = rb.CFrame.Angles(0,-math.pi/2,0) }
local human = { Health = 100, SeatPart = seat }
services.Players.LocalPlayer = { Character = { FindFirstChildOfClass = function()
	return human
end } }
local base = F(0,4,0) * seat.CFrame * rb.CFrame.Angles(math.rad(-18),0,0)
local cam = { CameraSubject = seat, CameraType = rb.Enum.CameraType.Custom, CFrame = base, Focus = base * F(0,0,-0.5) }
env.workspace.CurrentCamera = cam
luau.load(fs.readFile("cab/BuggyView.client.luau"), { environment = env })()
local undo, apply = steps.StrawnBuggyUndo[2], steps.StrawnBuggyView[2]
for _ = 1, 60 do
	apply()
	assert(math.abs(cam.CFrame.LookVector.Y + math.sin(math.rad(5))) < 0.001 and cam.CFrame.X > 1, "road sightline")
	undo()
	assert(cam.CFrame == base and cam.Focus == base * F(0,0,-0.5), "camera drift")
end
seat.Parent.Name = "Pickup"
apply()
local delta = seat.CFrame:VectorToObjectSpace(cam.CFrame.Position - base.Position)
assert(delta:FuzzyEq(rb.Vector3.new(0.38, -0.06, -1.85), 0.001), "pickup windshield position")
assert(math.abs(cam.CFrame.LookVector.Y + math.sin(math.rad(8))) < 0.001, "pickup pitch")
undo()
assert(cam.CFrame == base, "pickup drift")
cam.Focus = base * F(0,0,-8)
apply()
assert(cam.CFrame == base, "chase camera")
cam.Focus = base * F(0,0,-0.5)
services.VRService.VREnabled = true
apply()
assert(cam.CFrame == base, "VR")
services.VRService.VREnabled = false
human.SeatPart = nil
apply()
assert(cam.CFrame == base, "dismounted")
human.SeatPart = seat
apply()
cam.CFrame = F(4,8,16)
env.script.Destroying.fire()
assert(next(steps) == nil and cam.CFrame == F(4,8,16), "external camera takeover")
print("PASS buggy forward view, chase, exit, VR and camera handoff")
