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

-- Keep the authored sky in place. Use denser dust where coverage falls away.
local sky = lighting:FindFirstChildOfClass("Atmosphere")
local baseDensity = if sky then sky.Density else 0.36
local baseHaze = if sky then sky.Haze else 2.2
local baseColor = if sky then sky.Color else Color3.fromRGB(216, 184, 143)
local oldStart, oldEnd, oldColor = lighting.FogStart, lighting.FogEnd, lighting.FogColor
local storage = game:GetService("ReplicatedStorage")
local survey = storage:FindFirstChild("Plan") ~= nil
local localDust = 0
local player = game:GetService("Players").LocalPlayer
local rays: SunRaysEffect? = nil
local originalIntensity = 0
local glare = 0
local nextSheet = 0

local function smooth(x: number): number
	local a = math.clamp(x, 0, 1)
	return a * a * (3 - 2 * a)
end

local Horizon = require(script.Parent.Horizon)
local fallout, clearStorm =
	require(script.Parent.ShaftStorm).install(lighting, workspace.Terrain, require(script.Parent.Parent.Spring))
local windModule = script.Parent.Parent.WindShake
local wind = require(windModule)
wind.RenderDistance = 132
wind.MaxRefreshRate = 1 / 30
windModule:SetAttribute("WindDirection", Vector3.new(1, 0, 0.15))
wind:Init()
local windBand = -1
local filter = RaycastParams.new()
filter.FilterType = Enum.RaycastFilterType.Include
filter.FilterDescendantsInstances = { workspace.Terrain }
local lastProbe = -math.huge
local lastUpdate = 0
local visible = 352
local coverage = 384
local lastEye = Vector3.zero
local lastForward = Vector3.zero

local function horizon(camera: Camera, weather: number, t: number): number
	local eye = camera.CFrame.Position
	local character = player.Character
	local p = if character then character:GetPivot().Position else eye
	local offset = math.max(math.abs(eye.X - p.X), math.abs(eye.Z - p.Z))
	local edge = 8192 - math.max(math.abs(eye.X), math.abs(eye.Z))
	local look = camera.CFrame.LookVector
	local planar = Vector3.new(look.X, 0, look.Z)
	local forward = if planar.Magnitude > 0.01 then planar.Unit else Vector3.zAxis
	if t - lastProbe >= 0.25 or (eye - lastEye).Magnitude > 60 or forward:Dot(lastForward) < 0.75 then
		lastProbe, lastEye, lastForward = t, eye, forward
		local right = forward:Cross(Vector3.yAxis)
		coverage = Horizon.coverage(function(distance: number, side: number)
			local dir = if side == 0 then forward else forward * 0.8 + right * (side * 0.6)
			local point = eye + dir * distance
			return workspace:Raycast(Vector3.new(point.X, 400, point.Z), Vector3.new(0, -512, 0), filter) ~= nil
		end)
	end
	visible = Horizon.advance(visible, Horizon.limit(weather, offset, edge, coverage), math.min(0.25, t - lastUpdate))
	lastUpdate = t
	return visible
end

script.Destroying:Connect(function()
	wind:Cleanup()
	clearStorm()
	anchor:Destroy()
	if rays then
		rays.Intensity = originalIntensity
	end
	lighting.FogStart, lighting.FogEnd, lighting.FogColor = oldStart, oldEnd, oldColor
	if sky then
		sky.Density, sky.Haze, sky.Color = baseDensity, baseHaze, baseColor
	end
end)
while anchor.Parent do
	local camera = workspace.CurrentCamera
	if camera then
		local t = workspace:GetServerTimeNow()
		local gust = 0.5 + 0.31 * math.sin(t / 12) + 0.19 * math.sin(t / 4.7)
		-- One shared squall every six minutes, with gradual arrival and retreat.
		local storm = smooth((37 - math.abs(t % 360 - 180)) / 26)
		local ledger = storage:FindFirstChild("CampLedger")
		local hub = ledger and ledger:GetAttribute("dustHub")
		local buyer = if ledger and type(hub) == "number" and hub > 0 then ledger:GetAttribute("buyer" .. hub) else nil
		local target = 0
		if typeof(buyer) == "Vector3" then
			local delta = camera.CFrame.Position - buyer
			target = Horizon.roadDust(delta.X, delta.Z)
		end
		localDust += (target - localDust) * 0.08
		storm = math.max(storm, localDust)
		local weather = gust * 0.33 + storm * 0.67
		local fade = math.clamp((700 - camera.CFrame.Y) / 530, 0, 1)
		if not survey then
			local county = workspace:FindFirstChild("Strawn")
			local eye = if county then county:GetAttribute("StormEye") else nil
			local rad = fallout(if typeof(eye) == "Vector3" then eye else nil, camera.CFrame, t)
			local band = math.round(6 * math.max(weather, rad))
			if band ~= windBand then
				windBand = band
				windModule:SetAttribute("WindPower", 0.18 + band * 0.09)
				windModule:SetAttribute("WindSpeed", 9 + band * 3)
			end
			local far = horizon(camera, math.max(weather, rad * 0.62), t)
			local atmosphere = lighting:FindFirstChildOfClass("Atmosphere")
			if atmosphere then
				if sky ~= atmosphere then
					sky = atmosphere
					baseDensity, baseHaze, baseColor = atmosphere.Density, atmosphere.Haze, atmosphere.Color
				end
				local dustiness = math.clamp((608 - far) / 400, 0, 1)
				atmosphere.Density = math.min(0.82, baseDensity + (lighting:GetAttribute("CycleWet") or 0) * 0.25 + 0.29 * dustiness + 0.08 * storm + rad * 0.055)
				atmosphere.Haze = math.min(10, (lighting:GetAttribute("CycleHaze") or baseHaze) + 3.5 * dustiness + 1.3 * weather + rad * 1.6)
				atmosphere.Color =
					baseColor:Lerp(lighting:GetAttribute("CycleColor") or baseColor, 0.65):Lerp(Color3.fromRGB(203, 159, 111), weather * 0.6):Lerp(Color3.fromRGB(151, 199, 98), rad)
			end
			lighting.FogColor = Color3.fromRGB(216, 184, 143)
				:Lerp(Color3.fromRGB(186, 140, 94), weather)
				:Lerp(Color3.fromRGB(124, 179, 77), rad)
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
				rays.Intensity = originalIntensity * (1 - 0.74 * glare) * (1 - 0.8 * storm) * (1 - rad * 0.82)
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
