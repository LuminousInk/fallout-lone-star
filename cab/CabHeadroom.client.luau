--!nonstrict
local players = game:GetService("Players")
local run = game:GetService("RunService")
local hidden = {}
local clipping = {}

local function roofFor(character)
	local human = character:FindFirstChildOfClass("Humanoid")
	local seat = human and human.SeatPart
	-- Remote riders can have a replicated SeatWeld before SeatPart is available.
	if not seat then
		local torso = character:FindFirstChild("LowerTorso") or character:FindFirstChild("Torso")
		local root = character:FindFirstChild("HumanoidRootPart")
		for _, part in { torso, root } do
			for _, joint in part:GetJoints() do
				if joint.Name == "SeatWeld" and joint.Part1 == part then
					seat = joint.Part0
					break
				end
			end
			if seat then
				break
			end
		end
	end
	if not seat or (seat.Name ~= "Cab" and seat.Name ~= "Passenger") or not seat:IsDescendantOf(workspace) then
		return nil
	end
	local body = seat.Parent
	-- The imported buggy combines the top and its lining in one mesh.
	if body.Name == "Buggy" then
		return body:FindFirstChild("interior")
	elseif body.Name == "Pickup" then
		return body:FindFirstChild("roof")
	end
	return nil
end

local function protrudes(handle, roof)
	local cf = roof.CFrame:ToObjectSpace(handle.CFrame)
	local half = roof.Size * 0.5
	local size = handle.Size * 0.5
	local extent = cf.RightVector:Abs() * size.X + cf.UpVector:Abs() * size.Y + cf.LookVector:Abs() * size.Z
	local p = cf.Position
	return p.Y + extent.Y > half.Y and math.abs(p.X) < half.X + extent.X and math.abs(p.Z) < half.Z + extent.Z
end

local function restore()
	for handle, prior in hidden do
		if not clipping[handle] then
			if handle.LocalTransparencyModifier == 1 then
				handle.LocalTransparencyModifier = prior
			end
			hidden[handle] = nil
		end
	end
end

local elapsed = 0
local listener = run.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed < 0.15 then
		return
	end
	elapsed = 0
	table.clear(clipping)
	for _, player in players:GetPlayers() do
		local character = player.Character
		local roof = character and character.Parent and roofFor(character)
		if roof and roof:IsA("BasePart") then
			for _, item in character:GetChildren() do
				local handle = item:IsA("Accessory") and item:FindFirstChild("Handle")
				if handle and handle:IsA("BasePart") and protrudes(handle, roof) then
					clipping[handle] = true
					if handle.LocalTransparencyModifier ~= 1 then
						hidden[handle] = handle.LocalTransparencyModifier
						handle.LocalTransparencyModifier = 1
					end
				end
			end
		end
	end
	restore()
end)
script.Destroying:Connect(function()
	listener:Disconnect()
	table.clear(clipping)
	restore()
end)
