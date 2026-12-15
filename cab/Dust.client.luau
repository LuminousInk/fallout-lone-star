--!strict
-- Shared wind phase for the crew. Keep each drifting sheet in world space
-- after release so the camera can drive through it.
local lighting = game:GetService("Lighting")
local rng = Random.new()
local anchor = Instance.new("Attachment")
anchor.Name = "BlowingSand"
anchor.Parent = workspace.Terrain
local dust = Instance.new("ParticleEmitter")
dust.Enabled = false
dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
dust.Color = ColorSequence.new(Color3.fromRGB(218, 176, 115), Color3.fromRGB(188, 143, 94))
dust.LightInfluence = 0.73
dust.Lifetime = NumberRange.new(5, 8)
dust.EmissionDirection = Enum.NormalId.Right
dust.SpreadAngle = Vector2.new(4, 8)
dust.RotSpeed = NumberRange.new(-4, 4)
dust.Rotation = NumberRange.new(-12, 12)
dust.Size = NumberSequence.new(26, 68)
dust.Squash = NumberSequence.new(-1.3)
dust.Transparency = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(0.24, 0.8),
	NumberSequenceKeypoint.new(0.58, 0.86),
	NumberSequenceKeypoint.new(1, 1),
})
dust.Parent = anchor

local function drift(camera: Camera, gust: number)
	local eye = camera.CFrame
	local aerial = eye.Y > 230
	local range = if aerial then eye.Y * 0.52 else rng:NextNumber(35, 154)
	local point = eye.Position + eye.LookVector * range + eye.RightVector * range * rng:NextNumber(-0.85, 0.85)
	local ground = workspace:Raycast(Vector3.new(point.X - 32, 280, point.Z), Vector3.new(0, -360, 0))
	-- A roof, river or steep cliff cannot shed a ground-level plume.
	if not ground or ground.Instance ~= workspace.Terrain or ground.Normal.Y < 0.86 then
		return
	end
	local m = ground.Material
	if m == Enum.Material.Water or m == Enum.Material.Mud or m == Enum.Material.LeafyGrass then
		return
	end
	anchor.WorldPosition = ground.Position + Vector3.new(0, rng:NextNumber(2, 6), 0)
	dust.Speed = NumberRange.new(8 + 6 * gust, 12 + 7 * gust)
	dust:Emit(if m == Enum.Material.Sand or m == Enum.Material.Salt then 2 else 1)
end

-- Atmosphere overrides the fixed fog range. Use distance fog in gameplay so
-- distant unloaded terrain and the baked main line disappear into the same dust.
local sky: Atmosphere? = nil
local oldStart, oldEnd, oldColor = lighting.FogStart, lighting.FogEnd, lighting.FogColor
local survey = game:GetService("ReplicatedStorage"):FindFirstChild("Plan") ~= nil
script.Destroying:Connect(function()
	anchor:Destroy()
	lighting.FogStart, lighting.FogEnd, lighting.FogColor = oldStart, oldEnd, oldColor
	if sky then
		sky.Parent = lighting
	end
end)
while anchor.Parent do
	local camera = workspace.CurrentCamera
	if camera then
		local t = workspace:GetServerTimeNow()
		local gust = 0.5 + 0.31 * math.sin(t / 12) + 0.19 * math.sin(t / 4.7)
		local fade = math.clamp((700 - camera.CFrame.Y) / 530, 0, 1)
		if not survey then
			local atmosphere = lighting:FindFirstChildOfClass("Atmosphere")
			if atmosphere then
				sky = atmosphere
				atmosphere.Parent = nil
			end
			lighting.FogColor = Color3.fromRGB(216, 184, 143):Lerp(Color3.fromRGB(205, 164, 114), gust)
			lighting.FogStart = 108 - 36 * gust
			lighting.FogEnd = 720 - 156 * gust
		end
		if fade > 0 then
			drift(camera, gust)
		end
	end
	task.wait(0.22)
end
