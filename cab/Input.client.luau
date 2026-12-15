--!nonstrict
local run = game:GetService("RunService")
local input = game:GetService("UserInputService")
local player = game:GetService("Players").LocalPlayer
local steer = game:GetService("ReplicatedStorage"):WaitForChild("CabInput")
local elapsed = 0
run.Heartbeat:Connect(function(dt)
	elapsed += dt
	if elapsed < 0.075 then
		return
	end
	elapsed = 0
	local char = player.Character
	local h = char and char:FindFirstChildOfClass("Humanoid")
	local seat = h and h.SeatPart
	if not seat or not seat:IsA("VehicleSeat") or seat.Name ~= "Cab" then
		return
	end
	if input:GetFocusedTextBox() then
		steer:FireServer(0, 0)
	else
		steer:FireServer(seat.ThrottleFloat, seat.SteerFloat)
	end
end)
