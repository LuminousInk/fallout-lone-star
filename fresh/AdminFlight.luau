--!nonstrict
-- Owner-only admin flight. Every remote request is validated here by UserId
-- against AdminFlightRules. Anyone else's request is dropped and logged.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Run = game:GetService("RunService")
local Rules = require(RS.Shared.AdminFlightRules)
local AdminFlight = {}
local V = Vector3.new

local remote = RS:FindFirstChild("AdminFlight")
if not remote then
	remote = Instance.new("RemoteEvent")
	remote.Name = "AdminFlight"
	remote.Parent = RS
end

-- [Player] = { active, landing, speed, x, z, lift, lastMove }
local states = {}
local MOVE_INTERVAL = 0.03 -- at most about 33 move requests per second

local function sendStatus(pl, st)
	remote:FireClient(pl, "Status", {
		active = st.active,
		landing = st.landing,
		speed = st.speed,
	})
end

local function humanoidOf(pl)
	local char = pl.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then
		return hum, root, char
	end
	return nil
end

-- Clears flight and any settling. Called on toggle-off, death, respawn and leave.
-- The chosen speed survives so the HUD and server agree after a respawn.
local function clear(pl)
	local st = states[pl]
	if not st then
		return
	end
	st.active = false
	st.landing = false
	st.x, st.z, st.lift = 0, 0, 0
	if st.hover then
		st.hover:Destroy()
		st.hover = nil
	end
	if st.attachment then st.attachment:Destroy() st.attachment = nil end
	if st.root and st.root.Parent and st.root:CanSetNetworkOwnership() then
		st.root:SetNetworkOwnershipAuto()
	end
	st.root = nil
	local hum = humanoidOf(pl)
	if hum then
		hum.PlatformStand = false
	end
	if pl.Parent then
		sendStatus(pl, st)
	end
end

local function begin(pl)
	local hum, root = humanoidOf(pl)
	if not hum then
		return
	end
	if hum.SeatPart or root.Anchored or not root:CanSetNetworkOwnership() then
		return
	end
	local st = states[pl] or { speed = Rules.DEFAULT_SPEED }
	if st.hover then st.hover:Destroy() end
	if st.attachment then st.attachment:Destroy() end
	root:SetNetworkOwner(nil)
	st.root = root
	local attachment = Instance.new("Attachment")
	attachment.Name = "FlightAttachment"
	attachment.Parent = root
	st.attachment = attachment
	local hover = Instance.new("VectorForce")
	hover.Attachment0 = attachment
	hover.ApplyAtCenterOfMass = true
	hover.RelativeTo = Enum.ActuatorRelativeTo.World
	hover.Name = "FlightLift"
	hover.Force = V(0, root.AssemblyMass * workspace.Gravity, 0)
	hover.Parent = root
	st.hover = hover
	st.active = true
	st.landing = false
	st.x, st.z, st.lift = 0, 0, 0
	st.lastMove = 0
	states[pl] = st
	hum.PlatformStand = true
	root.AssemblyLinearVelocity = V(0, 0, 0)
	sendStatus(pl, st)
end

-- Toggle off starts a settle. The loop stops the root above ground and releases it.
local function land(pl)
	local st = states[pl]
	if not st then
		return
	end
	st.active = false
	st.landing = true
	st.x, st.z, st.lift = 0, 0, 0
	sendStatus(pl, st)
end

local function handle(pl, action, data)
	local ok, reason, cleaned = Rules.validate(pl.UserId, action, data)
	if not ok then
		if reason == "not-owner" then
			warn(("[AdminFlight] denied %s from user %d"):format(action, pl.UserId))
		end
		return
	end
	local st = states[pl] or { speed = Rules.DEFAULT_SPEED }
	states[pl] = st
	if action == "Speed" then
		st.speed = cleaned.speed
		sendStatus(pl, st)
	elseif action == "Toggle" then
		if st.active then
			land(pl)
		else
			begin(pl)
		end
	elseif action == "Move" then
		if not st.active then
			return
		end
		local now = os.clock()
		if now - (st.lastMove or 0) < MOVE_INTERVAL then
			return
		end
		st.lastMove = now
		st.x, st.z, st.lift = cleaned.x, cleaned.z, cleaned.lift
	end
end

local ground = RaycastParams.new()
ground.RespectCanCollide = true
ground.FilterType = Enum.RaycastFilterType.Exclude

local function groundBelow(root, char)
	ground.FilterDescendantsInstances = { char }
	local hit = workspace:Raycast(root.Position, V(0, -Rules.LANDING_SCAN, 0), ground)
	return hit and hit.Position.Y or nil
end

local function bindCharacter(pl, char)
	clear(pl)
	local hum = char:WaitForChild("Humanoid", 10)
	if hum then
		hum.Died:Connect(function()
			clear(pl)
		end)
	end
end

local function bindPlayer(pl)
	pl.CharacterAdded:Connect(function(char)
		bindCharacter(pl, char)
	end)
	pl.CharacterRemoving:Connect(function()
		clear(pl)
	end)
end

function AdminFlight.install()
	remote.OnServerEvent:Connect(function(pl, action, data)
		if typeof(pl) ~= "Instance" or not pl:IsA("Player") then
			return
		end
		handle(pl, action, data)
	end)

	Players.PlayerAdded:Connect(bindPlayer)
	for _, pl in Players:GetPlayers() do
		bindPlayer(pl)
	end
	Players.PlayerRemoving:Connect(function(pl)
		clear(pl)
		states[pl] = nil
	end)

	Run.Heartbeat:Connect(function(dt)
		for pl, st in states do
			if st.active or st.landing then
				local hum, root, char = humanoidOf(pl)
				if not hum or root ~= st.root or hum.SeatPart or root.Anchored then
					clear(pl)
				elseif st.active then
					hum.PlatformStand = true
					st.hover.Force = V(0, root.AssemblyMass * workspace.Gravity, 0)
					if os.clock() - st.lastMove > 0.5 then
						st.x, st.z, st.lift = 0, 0, 0
					end
					local horizontal = V(st.x, 0, st.z) * st.speed
					root.AssemblyLinearVelocity = horizontal + V(0, st.lift * st.speed, 0)
					root.AssemblyAngularVelocity = V(0, 0, 0)
				else
					local groundY = groundBelow(root, char)
					if groundY then
						local y, touched = Rules.landingStep(root.Position.Y, groundY, dt)
						local p = root.Position
						root.AssemblyLinearVelocity = V(0, 0, 0)
						root.CFrame = CFrame.new(V(p.X, y, p.Z)) * root.CFrame.Rotation
						if touched then
							clear(pl)
						end
					else
						-- No ground under the root within the scan: release where it is.
						clear(pl)
					end
				end
			end
		end
	end)
end

return AdminFlight
