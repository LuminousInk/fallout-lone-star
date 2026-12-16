-- The clock is shared by the crew. All grading and particles are local.
-- The storm never edits Lighting on the server or changes the county water.
local Storm = {}
local V, rgb = Vector3.new, Color3.fromRGB
local function ease(n)
	local a = math.clamp(n, 0, 1)
	return a * a * (3 - 2 * a)
end

function Storm.sample(eye, point, t)
	local d = point - eye
	local fade = ease((1070 - math.sqrt(d.X * d.X + d.Z * d.Z)) / 750) * ease((920 - d.Y) / 690)
	local pulse = 0.5 + 0.32 * math.sin(t * 0.27) + 0.18 * math.sin(t * 0.77 + 1.2)
	local surge = ease((8 - math.abs(t % 43 - 21)) / 7)
	return fade * (0.73 + 0.15 * pulse + 0.12 * surge)
end

type Spring = {
	read target: (Instance, number, number, { [string]: any }) -> (),
	read stop: (Instance, string?) -> (),
}
function Storm.install(lighting, terrain, spring: Spring)
	local grade = Instance.new("ColorCorrectionEffect")
	grade.Name = "Shaft 92 fallout"
	grade.Enabled = false
	grade.Parent = lighting
	local nodes, vents = {}, {}
	local function plume(name, small, large, alpha, duration)
		local at = Instance.new("Attachment")
		at.Name = name
		at.Parent = terrain
		table.insert(nodes, at)
		local mist = Instance.new("ParticleEmitter")
		mist.Enabled = false
		mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
		mist.Color = ColorSequence.new(rgb(170, 255, 83), rgb(74, 151, 77))
		mist.LightInfluence = 0.12
		mist.LightEmission = 0.62
		mist.Size = NumberSequence.new(small, large)
		mist.Lifetime = NumberRange.new(duration * 0.7, duration)
		mist.Speed = NumberRange.new(1, 3)
		mist.Acceleration = V(2, 0.5, 0.4)
		mist.RotSpeed = NumberRange.new(-10, 10)
		mist.Rotation = NumberRange.new(0, 360)
		mist.SpreadAngle = Vector2.new(44, 44)
		mist.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.23, alpha),
			NumberSequenceKeypoint.new(0.6, alpha + 0.04),
			NumberSequenceKeypoint.new(1, 1),
		})
		mist.Parent = at
		return { at = at, dust = mist }
	end
	-- Thin boiling sheets above the flooded vents. The two central lanes
	-- stay free of fog at deck height so boarding directions stay legible.
	for i = 1, 8 do
		vents[i] = plume("Radon vent", 29, 87, 0.52, 8)
		local glow = Instance.new("PointLight")
		glow.Color = rgb(146, 255, 87)
		glow.Range, glow.Brightness = 44, 1.15
		glow.Shadows = false
		glow.Enabled = false
		glow.Parent = vents[i].at
		vents[i].glow = glow
	end
	local spindrift = plume("Fallout drift", 8, 39, 0.86, 3.1)
	spindrift.dust.Squash = NumberSequence.new(-0.9)
	spindrift.dust.Acceleration = V(6, 0.2, 1)
	local ash = plume("Embers", 0.20, 0.055, 0.1, 2.8)
	ash.dust.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	ash.dust.LightEmission = 0.94
	ash.dust.SpreadAngle = Vector2.new(100, 100)
	ash.dust.Speed = NumberRange.new(6, 14)
	ash.dust.Acceleration = V(6, -2, 0.8)
	local target, nextPuff = 0, 0
	local function update(eye, camera, t)
		local strength = if eye then Storm.sample(eye, camera.Position, t) else 0
		if strength <= 0 then
			if grade.Enabled then
				spring.stop(grade)
				grade.Enabled = false
				grade.TintColor, grade.Contrast, grade.Brightness = rgb(255, 255, 255), 0, 0
				target = 0
				for _, v in vents do
					v.dust:Clear()
					v.glow.Enabled = false
				end
				ash.dust:Clear()
				spindrift.dust:Clear()
			end
			return 0
		end
		grade.Enabled = true
		if math.abs(strength - target) > 0.013 then
			target = strength
			spring.target(grade, 1, 0.85, {
				TintColor = rgb(255, 255, 255):Lerp(rgb(194, 255, 167), strength),
				Contrast = 0.13 * strength,
				Brightness = -0.055 * strength,
			})
		end
		if t >= nextPuff then
			nextPuff = t + 0.24
			local tick = math.floor(t * 3)
			for i, v in vents do
				local a = i * math.pi / 4 + 0.21
				local r = 136 + 25 * math.sin(i * 3.95)
				local at = eye + V(math.cos(a) * r, 4, math.sin(a) * r)
				local close = (at - camera.Position).Magnitude < 640
				v.glow.Enabled = close
				if close then
					v.at.WorldPosition = at
					v.glow.Brightness = 1.15 + 0.6 * math.sin(t + i)
					if tick % 3 == i % 3 then
						v.dust:Emit(1)
					end
				end
			end
			local gust = math.sin(t * 1.07)
			ash.at.WorldPosition = camera.Position
				+ camera.LookVector * 18
				+ camera.RightVector * (gust * 10)
				+ V(-7, 4, 0)
			spindrift.at.WorldPosition = camera.Position
				+ camera.LookVector * 45
				+ camera.RightVector * (gust * 26)
				+ V(-20, 0, 0)
			if strength > 0.18 then
				ash.dust:Emit(math.ceil(4 * strength))
			end
			if strength > 0.4 and tick % 2 == 0 then
				spindrift.dust:Emit(1)
			end
		end
		return strength
	end
	return update,
		function()
			spring.stop(grade)
			grade:Destroy()
			for _, node in nodes do
				node:Destroy()
			end
		end
end

return Storm
