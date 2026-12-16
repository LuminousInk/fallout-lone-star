-- The yard pickup's panels become wearable scrap. Local +Z faces forward.
local V, F, A = Vector3.new, CFrame.new, CFrame.Angles
local blue = Color3.fromRGB(61, 94, 114)
local red = Color3.fromRGB(153, 55, 36)
local ivory = Color3.fromRGB(182, 172, 139)
local rust = Color3.fromRGB(106, 69, 44)
return function(bot, base, scale, role, stock)
	if not role or role == "Scrapper" then
		return
	end
	local function mount(source, parent, x, y, z, turn, size, paint)
		local plate = stock[source]:Clone()
		plate.Name = "Salvage " .. source
		plate.Size = size * scale
		plate.CFrame = base * F(x * scale, y * scale, z * scale) * turn
		plate.Massless = true
		plate.CanCollide = false
		plate.CanQuery = false
		plate.CanTouch = false
		plate.Anchored = false
		plate.CastShadow = false
		plate.Color = paint
		plate.Material = Enum.Material.CorrodedMetal
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = bot[parent]
		weld.Part1 = plate
		weld.Parent = plate
		plate.Parent = bot
	end
	local torso = "UpperTorso"
	if role == "Runner" then
		mount("LF_wheel_trim", "LeftUpperArm", 1.02, 4.67, -0.12, A(0, math.pi, 0), V(0.19, 0.63, 0.63), ivory)
		return
	end
	local heavy = role == "Colossus" or role == "Bullhorn"
	local color = if role == "Wrecker" then red else blue
	mount("LR_fender", torso, 0, 4.44, 0.58, A(0, math.pi / 2, 0), V(0.26, 0.93, 1.59), color)
	mount("LF_wheel_trim", torso, 0, 4.4, 0.73, A(0, math.pi / 2, 0), V(0.18, 0.52, 0.52), rust)
	for _, side in { -1, 1 } do
		if side == 1 and not heavy then
			continue
		end
		local arm = if side < 0 then "RightUpperArm" else "LeftUpperArm"
		mount(
			if side < 0 then "LF_door" else "RF_door",
			arm,
			side * 1.02,
			4.66,
			-0.16,
			A(-0.17, 0, side * 0.19),
			V(0.17, 0.91, 1.03),
			if heavy then rust else color
		)
	end
	if heavy then
		mount("RR_fender", torso, 0, 4.27, -0.58, A(0, math.pi / 2, 0), V(0.29, 1.04, 1.73), rust)
	end
	if role == "Bullhorn" then
		-- Three salvaged rims crown the back rack in clan colors.
		for i, tint in { blue, red, ivory } do
			local side = i - 2
			mount(
				"LF_wheel_trim",
				torso,
				0.7 * side,
				5.46 - 0.22 * math.abs(side),
				-0.57,
				A(0, math.pi / 2, 0),
				V(0.35, 0.76, 0.76),
				tint
			)
		end
	end
end
