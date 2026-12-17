-- The vehicle camera looks down 18 degrees at rest. In the buggy this
-- puts the start gantry behind the roof. Shift to the front of the seat
-- only in first person, preserving Roblox's steering and free look.
local run = game:GetService("RunService")
local player = game:GetService("Players").LocalPlayer
local vr = game:GetService("VRService")
local priority = Enum.RenderPriority.Camera.Value
local before, after = "StrawnBuggyUndo", "StrawnBuggyView"
local lastCamera, base, focus, rendered, target

local function restore()
	if lastCamera then
		if lastCamera.CFrame == rendered then
			lastCamera.CFrame = base
		end
		if lastCamera.Focus == target then
			lastCamera.Focus = focus
		end
		lastCamera = nil
	end
end

local function adjust()
	local camera = workspace.CurrentCamera
	if not camera or camera.CameraType ~= Enum.CameraType.Custom or vr.VREnabled then
		return
	end
	local seat = camera.CameraSubject
	if not seat or seat.Name ~= "Cab" or not seat.Parent or (seat.Parent.Name ~= "Buggy" and seat.Parent.Name ~= "Pickup" and seat.Parent.Name ~= "Apocalyptic Monaco") then
		return
	end
	local character = player.Character
	local human = character and character:FindFirstChildOfClass("Humanoid")
	if not human or human.SeatPart ~= seat or human.Health <= 0 then
		return
	end
	local distance = (camera.Focus.Position - camera.CFrame.Position).Magnitude
	if distance > 0.9 then
		return
	end

	lastCamera, base, focus = camera, camera.CFrame, camera.Focus
	-- Fade the correction as the driver looks straight up or down.
	local weight = math.clamp((1 - math.abs(base.LookVector.Y)) * 2, 0, 1)
	-- The pickup has a deeper dashboard and a low lip on the left pillar.
	local pickup = seat.Parent.Name == "Pickup" or seat.Parent.Name == "Apocalyptic Monaco"
	local eye = if pickup then Vector3.new(0.38, -0.06, -1.85) else Vector3.new(0, -0.36, -1.07)
	local offset = seat.CFrame:VectorToWorldSpace(eye)
	rendered = (base + offset) * CFrame.Angles(math.rad(if pickup then 10 else 13) * weight, 0, 0)
	target = rendered * CFrame.new(0, 0, -distance)
	camera.CFrame, camera.Focus = rendered, target
end

run:BindToRenderStep(before, priority - 1, restore)
run:BindToRenderStep(after, priority + 1, adjust)
script.Destroying:Connect(function()
	run:UnbindFromRenderStep(before)
	run:UnbindFromRenderStep(after)
	restore()
end)
