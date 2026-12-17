-- Preserve the authored mesh pivots and the custom locomotion driver.
local names = { UpperTorso = "Waist", Head = "Neck", LowerTorso = "Root" }
for _, side in { "Left", "Right" } do
	for part, joint in { UpperArm = "Shoulder", LowerArm = "Elbow", Hand = "Wrist",
		UpperLeg = "Hip", LowerLeg = "Knee", Foot = "Ankle" } do
		names[side .. part] = side .. joint
	end
end

local function joint(a, b, pivot)
	local motor = Instance.new("Motor6D")
	motor.Name = assert(names[b.Name], b.Name)
	motor.Part0, motor.Part1 = a, b
	motor.C0, motor.C1 = a.CFrame:ToObjectSpace(pivot), b.CFrame:ToObjectSpace(pivot)
	for _, part in { a, b } do
		local attachment = Instance.new("Attachment")
		attachment.Name = motor.Name .. "RigAttachment"
		attachment.CFrame = if part == a then motor.C0 else motor.C1
		attachment.Parent = part
	end
	motor.Parent = b
	b.Anchored = false
end

local function finish(model, basis)
	local pelvis = model.LowerTorso
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = pelvis.Size
	root.Anchored = true
	root.Transparency = 1
	root.CanCollide, root.CanTouch, root.CanQuery, root.CastShadow = false, false, false, false
	root.CFrame = basis.Rotation + pelvis.CFrame.Position
	root.PivotOffset = root.CFrame:ToObjectSpace(basis)
	root.Parent = model
	joint(root, pelvis, root.CFrame)
	model.PrimaryPart = root
	local controller = Instance.new("AnimationController")
	controller.Parent = model
	Instance.new("Animator").Parent = controller
	return basis:ToObjectSpace(root.CFrame)
end

local function standing(model, basis)
	if model:FindFirstChild("HumanoidRootPart") then return end
	for name in names do
		if not model:FindFirstChild(name) then return end
	end
	local function attach(parent, child, fraction)
		local a, b = model[parent], model[child]
		local pivot = basis.Rotation + b.CFrame.Position + basis.UpVector * b.Size.Y * fraction
		joint(a, b, pivot)
	end
	attach("LowerTorso", "UpperTorso", -0.45)
	attach("UpperTorso", "Head", -0.39)
	for _, side in { "Left", "Right" } do
		attach("LowerTorso", side .. "UpperLeg", 0.39)
		attach(side .. "UpperLeg", side .. "LowerLeg", 0.42)
		attach(side .. "LowerLeg", side .. "Foot", 0.35)
		attach("UpperTorso", side .. "UpperArm", 0.39)
		attach(side .. "UpperArm", side .. "LowerArm", 0.41)
		attach(side .. "LowerArm", side .. "Hand", 0.36)
	end
	finish(model, basis)
end

return { joint = joint, finish = finish, standing = standing }
