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
	local ground = workspace:Raycast(Vector3.new(point.X - 32, 400, point.Z), Vector3.new(0, -512, 0))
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
local player = game:GetService("Players").LocalPlayer
local rays: SunRaysEffect? = nil
local originalIntensity = 0
local glare = 0
local nextSheet = 0

local function smooth(x: number): number
	local a = math.clamp(x, 0, 1)
	return a * a * (3 - 2 * a)
end

-- The five near rings cover at least 640 studs in each direction from the player.
-- Leave room for motion between updates and a camera pulled back from the rig.
local function horizon(eye: Vector3, weather: number): number
	local character = player.Character
	local p = if character then character:GetPivot().Position else eye
	local offset = math.max(math.abs(eye.X - p.X), math.abs(eye.Z - p.Z))
	local edge = 8192 - math.max(math.abs(eye.X), math.abs(eye.Z))
	return math.max(48, math.min(608 - 292 * weather, 608 - offset, edge - 16))
end

script.Destroying:Connect(function()
	anchor:Destroy()
	if rays then
		rays.Intensity = originalIntensity
	end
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
		-- One shared squall every six minutes, with gradual arrival and retreat.
		local storm = smooth((37 - math.abs(t % 360 - 180)) / 26)
		local weather = gust * 0.33 + storm * 0.67
		local fade = math.clamp((700 - camera.CFrame.Y) / 530, 0, 1)
		if not survey then
			local atmosphere = lighting:FindFirstChildOfClass("Atmosphere")
			if atmosphere then
				sky = atmosphere
				atmosphere.Parent = nil
			end
			local far = horizon(camera.CFrame.Position, weather)
			lighting.FogColor = Color3.fromRGB(216, 184, 143):Lerp(Color3.fromRGB(186, 140, 94), weather)
			lighting.FogStart = math.min(far * 0.33, 112 - 54 * weather)
			lighting.FogEnd = far
			if not rays then
				rays = lighting:FindFirstChildOfClass("SunRaysEffect")
				if rays then
					originalIntensity = rays.Intensity
				end
			end
			if rays then
				local sun = camera.CFrame.LookVector:Dot(lighting:GetSunDirection())
				glare += (smooth((sun - 0.66) / 0.31) - glare) * 0.35
				rays.Intensity = originalIntensity * (1 - 0.74 * glare) * (1 - 0.8 * storm)
			end
		end
		if fade > 0 and t >= nextSheet then
			nextSheet = t + 0.26 - 0.17 * storm
			if rng:NextNumber() < fade then
				drift(camera, gust * 0.6 + storm * 0.4)
			end
		end
	end
	task.wait(0.1)
end
