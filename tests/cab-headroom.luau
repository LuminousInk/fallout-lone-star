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
