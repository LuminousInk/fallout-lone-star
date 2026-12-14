--!strict
-- Local field readouts. A close or injured target still has to be in sight.
-- The set of tracked objects follows streaming; nothing here affects gameplay.
local Collection = game:GetService("CollectionService")
local Prompts = game:GetService("ProximityPromptService")
local Run = game:GetService("RunService")
local Tween = game:GetService("TweenService")
local player = game:GetService("Players").LocalPlayer
local ui = player:WaitForChild("PlayerGui")
local hex, v, offset = Color3.fromHex, Vector3.new, UDim2.fromOffset
local ink, cream, amber = hex("141818"), hex("FFF0CF"), hex("FFBF58")
local teal, brass, ember = hex("89D8BC"), hex("C29149"), hex("FF7750")
local random = Random.new()

-- The engine decides which interaction is active. Following that one prompt
-- avoids piles of outlines when several caches are next to one another.
local outlines: { [ProximityPrompt]: Highlight } = {}
local function hidePrompt(prompt: ProximityPrompt)
	local fx = outlines[prompt]
	if not fx then return end
	fx:Destroy()
	outlines[prompt] = nil
end
local function focus(prompt: ProximityPrompt, held: boolean)
	local fx = outlines[prompt]
	if not fx then return end
	local color = if held or prompt.ActionText == "Revive" then teal else amber
	fx.OutlineColor = color
	fx.FillColor = color
	fx.OutlineTransparency = if held then 0.05 else 0.35
	fx.FillTransparency = if held then 0.86 else 0.971
end
Prompts.PromptShown:Connect(function(prompt)
	local part = prompt.Parent
	if part and part:IsA("Attachment") then part = part.Parent end
	if not part or not part:IsDescendantOf(workspace) then return end
	local subject = part:FindFirstAncestorWhichIsA("Model") or part
	if subject.Name=="Roundhouse" then subject=part end
	if part:IsA("Model") then subject = part end
	if subject == player.Character then return end
	hidePrompt(prompt)
	local fx = Instance.new("Highlight")
	fx.Name = "Interact"
	fx.DepthMode = Enum.HighlightDepthMode.Occluded
	fx.Adornee = subject
	outlines[prompt] = fx
	focus(prompt, false)
	fx.Parent = subject
end)
Prompts.PromptHidden:Connect(hidePrompt)
Prompts.PromptButtonHoldBegan:Connect(function(prompt) focus(prompt, true) end)
Prompts.PromptButtonHoldEnded:Connect(function(prompt) focus(prompt, false) end)

type Plate = {
	gui: BillboardGui,
	bar: Frame,
	bleed: Frame,
	value: TextLabel,
	prev: number,
	trail: Tween?,
	since: number,
}
type Target = {
	model: Model,
	part: BasePart,
	delta: Vector3,
	point: Vector3,
	screen: Vector3,
	enemy: boolean,
	elite: boolean,
	building: boolean,
	hp: number,
	color: Color3,
	distance: number,
	priority: number,
}
local plates: { [Model]: Plate } = {}
local subjects: { [Model]: boolean } = {}
local aiming: Model? = nil
local untilTime = 0

local function frame(
	parent: Instance,
	name: string,
	x: number,
	y: number,
	w: number,
	h: number,
	color: Color3
): Frame
	local f = Instance.new("Frame")
	f.Name = name
	f.BorderSizePixel = 0
	f.BackgroundColor3 = color
	f.Size = offset(w, h)
	f.Position = offset(x, y)
	f.Parent = parent
	return f
end
local function label(parent: Instance, x: number, width: number, text: string, color: Color3): TextLabel
	local l = Instance.new("TextLabel")
	l.Name = "Caption"
	l.BackgroundTransparency = 1
	l.Position = offset(x, 0)
	l.Size = offset(width, 19)
	l.Font = Enum.Font.GothamBold
	l.TextColor3 = color
	l.TextSize = 11
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.Text = text
	l.Parent = parent
	return l
end
local function make(t: Target): Plate
	local meter = t.building or t.enemy
	local width = if t.building then 188 elseif t.elite then 180 elseif t.enemy then 138 else 127
	local h = if meter then 24 else 19
	local g = Instance.new("BillboardGui")
	g.Name = "Field signal"
	g.Adornee = t.part
	g.StudsOffsetWorldSpace = t.delta
	g.Size = offset(width, h)
	g.AlwaysOnTop = false
	g.Brightness = 1.15
	g.LightInfluence = 0
	g.MaxDistance = 175
	g.ResetOnSpawn = false
	local back = frame(g, "Face", 0, 0, width, h, ink)
	back.BackgroundTransparency = 0.12
	frame(back, "Accent", 0, 0, 2, 19, t.color)
	local pip = frame(back, "Pip", 8, 7, 5, 5, t.color)
	pip.Rotation = 45
	local title = if t.building and t.model:GetAttribute("Building") == nil
		then "ROUNDHOUSE"
		elseif t.model.Name == "Warboss" then "BULLHORN"
		else string.upper(t.model.Name)
	if t.elite then title = "ELITE  /  " .. title end
	label(back, 19, if meter then width - 63 else width - 21, title, cream)
	local value = label(back, width - 42, 36, "", t.color)
	value.TextXAlignment = Enum.TextXAlignment.Right
	local track = frame(back, "Track", 2, 20, width - 4, 3, hex("4B4640"))
	track.Visible = meter
	local bleed = frame(track, "Loss", 0, 0, 0, 3, cream)
	local bar = frame(track, "Health", 0, 0, 0, 3, t.color)
	if t.elite then
		for i = 1, 3 do
			frame(track, "Division", math.floor((width - 4) * i / 4), 0, 2, 3, ink).ZIndex = 3
		end
	end
	g.Parent = ui
	return { gui = g, bar = bar, bleed = bleed, value = value, prev = -1, since = 0, trail = nil }
end
local function show(t: Target, now: number)
	local plate = plates[t.model]
	if not plate then
		plate = make(t)
		plates[t.model] = plate
	end
	plate.since = now
	plate.gui.Enabled = true
	if plate.prev == t.hp or not (t.building or t.enemy) then return end
	plate.value.Text = tostring(math.ceil(t.hp * 100)) .. "%"
	local color = if t.hp < 0.3 then ember else t.color
	plate.value.TextColor3 = color
	plate.bar.BackgroundColor3 = color
	local size = UDim2.fromScale(t.hp, 1)
	plate.bar.Size = size
	if plate.trail then plate.trail:Cancel() end
	if t.hp < plate.prev then
		local tw = Tween:Create(
			plate.bleed,
			TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, false, 0.11),
			{ Size = size }
		)
		plate.trail = tw
		tw:Play()
	else
		plate.bleed.Size = size
	end
	plate.prev = t.hp
end
local function hide(model: Model)
	local p = plates[model]
	if p then
		if p.trail then p.trail:Cancel() end
		p.gui:Destroy()
		plates[model] = nil
	end
end

local function untrack(inst: Instance)
	if inst:IsA("Model") then
		subjects[inst] = nil
		if aiming == inst then aiming = nil end
		hide(inst)
	end
end
local function actor(inst: Instance)
	if inst:IsA("Model") then subjects[inst] = false end
end
Collection:GetInstanceAddedSignal("FrontierUnit"):Connect(actor)
Collection:GetInstanceRemovedSignal("FrontierUnit"):Connect(untrack)
for _, inst in Collection:GetTagged("FrontierUnit") do
	actor(inst)
end

local function structure(inst: Instance)
	if inst:IsA("Model") then subjects[inst] = true end
end
local function district(inst: Instance)
	if inst.Name == "Frontier" then
		local function pump(child: Instance)
			if child.Name == "Roundhouse" then structure(child) end
		end
		for _, child in inst:GetChildren() do
			pump(child)
		end
		inst.ChildAdded:Connect(pump)
		inst.ChildRemoved:Connect(untrack)
	elseif inst.Name == "Construction" then
		for _, child in inst:GetChildren() do
			structure(child)
		end
		inst.ChildAdded:Connect(structure)
		inst.ChildRemoved:Connect(untrack)
	end
end
workspace.ChildAdded:Connect(district)
for _, child in workspace:GetChildren() do
	district(child)
end

local ray = RaycastParams.new()
ray.FilterType = Enum.RaycastFilterType.Exclude
ray.IgnoreWater = true
local heights: { [string]: number } = { Howler = 6.55, Spitter = 6.6, Colossus = 7.2, ["Iron Chief"] = 7 }
local function consider(model: Model, building: boolean, camera: Camera, storm: boolean): Target?
	local part = model.PrimaryPart
	if not part or model:GetAttribute("Dead") then return nil end
	local delta = part.Position - camera.CFrame.Position
	local distance = delta.Magnitude
	if distance > 175 then return nil end
	local selected = aiming == model
	local hp, cap = model:GetAttribute("Health"), model:GetAttribute("MaxHealth")
	local ratio = if type(hp) == "number"
			and type(cap) == "number"
			and cap > 0
		then math.clamp(hp / cap, 0, 1)
		else 1
	if ratio == 0 then return nil end
	local enemy = model:GetAttribute("Mutant") == true
	local kind = tostring(model:GetAttribute("Kind"))
	local elite = kind == "Iron Chief" or kind == "Colossus" or kind == "Warboss" or kind == "Patchwork"
	local top, point
	if building then
		if ratio >= 1 or distance > (if selected then 72 else 28) then return nil end
		local tower = model:GetAttribute("Building") == nil
		local height = if tower then 10.6 else math.clamp(model:GetExtentsSize().Y + 0.9, 3, 14)
		top = v(part.Position.X, height, part.Position.Z)
		point = v(top.X, math.max(1.2, height * 0.5), top.Z)
	else
		local reach = if selected then 160 elseif ratio < 1 then 88 else 24
		if enemy then
			if distance > reach or (storm and distance > 70) then return nil end
		elseif not selected or distance > 60 then
			return nil
		end
		local size = model:GetAttribute("RigScale")
		local scale = if type(size) == "number" then size else 1
		top = part.Position + v(0, (model:GetAttribute("NameplateHeight") or (heights[kind] or 6.05) * scale) + 0.58, 0)
		point = part.Position + v(0, (if enemy then 4.08 else 3.74) * scale, 0)
	end
	local pos, onScreen = camera:WorldToViewportPoint(top)
	if not onScreen then return nil end
	return {
		model = model,
		part = part,
		delta = top - part.Position,
		point = point,
		screen = pos,
		enemy = enemy,
		elite = elite,
		building = building,
		hp = ratio,
		color = if elite then ember elseif enemy then amber elseif building then brass else teal,
		distance = distance,
		priority = if selected then -2 elseif elite then -1 else distance,
	}
end
local function draw(camera: Camera, now: number, storm: boolean)
	local eye = camera.CFrame.Position
	local hit = workspace:Raycast(eye, camera.CFrame.LookVector * 165, ray)
	local object: Instance? = if hit then hit.Instance else nil
	while object and object ~= workspace do
		if object:IsA("Model") and subjects[object] ~= nil then
			aiming = object
			untilTime = now + 0.12
			break
		end
		object = object.Parent
	end
	if now > untilTime then aiming = nil end
	local candidates: { Target } = {}
	for model, building in subjects do
		local candidate = consider(model, building, camera, storm)
		if candidate then table.insert(candidates, candidate) end
	end
	table.sort(candidates, function(a: Target, b: Target) return a.priority < b.priority end)
	local drawn: { Vector3 } = {}
	-- Prefer the sighted target. Avoid overlapping captions on a dense front.
	for i, candidate in candidates do
		if i > 12 or #drawn >= 6 then break end
		local blocked = false
		for _, p in drawn do
			if math.abs(p.X - candidate.screen.X) < 161 and math.abs(p.Y - candidate.screen.Y) < 28 then
				blocked = true
				break
			end
		end
		if blocked then continue end
		local occluder = workspace:Raycast(eye, candidate.point - eye, ray)
		if occluder and not occluder.Instance:IsDescendantOf(candidate.model) then continue end
		show(candidate, now)
		table.insert(drawn, candidate.screen)
	end
end

-- Two sparse, camera-local bursts share a single source. The volume follows
-- gusts in world space instead of sticking to the player's view.
local function dustSource()
	local part = Instance.new("Part")
	part.Name = "Windblown sand"
	part.Size = v(3, 8, 25)
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Transparency = 1
	part.CastShadow = false
	local dust = Instance.new("ParticleEmitter")
	dust.Name = "Haze"
	dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
	dust.Rate = 0
	dust.Lifetime = NumberRange.new(0.66, 1.3)
	dust.Speed = NumberRange.new(14, 23)
	dust.EmissionDirection = Enum.NormalId.Right
	dust.SpreadAngle = Vector2.new(6, 10)
	dust.Color = ColorSequence.new(hex("E6BB85"), hex("C58A5B"))
	dust.Size = NumberSequence.new(3, 7)
	dust.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.81),
		NumberSequenceKeypoint.new(1, 1),
	})
	dust.Parent = part
	local sand = dust:Clone()
	sand.Name = "Streaks"
	sand.Size = NumberSequence.new(0.17, 0.29)
	sand.Orientation = Enum.ParticleOrientation.VelocityParallel
	sand.Squash = NumberSequence.new(-0.92)
	sand.Speed = NumberRange.new(23, 33)
	sand.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, 0.38),
		NumberSequenceKeypoint.new(1, 1),
	})
	sand.Parent = part
	part.Parent = workspace
	return { part = part, dust = dust, sand = sand }
end
local gusts: typeof(dustSource())? = nil
local timer, nextGust = 0, 0
Run.Heartbeat:Connect(function(dt)
	timer += dt
	if timer < 0.08 then return end
	timer = 0
	local now = os.clock()
	local camera = workspace.CurrentCamera
	if not camera then return end
	for prompt, fx in outlines do
		if not fx.Parent or not prompt.Enabled or not prompt:IsDescendantOf(workspace) then hidePrompt(prompt) end
	end
	local storm = workspace:GetAttribute("Sandstorm") == true
	local visible = camera.CameraType ~= Enum.CameraType.Scriptable
	if visible then
		local skip: { Instance } = { camera }
		if player.Character then table.insert(skip, player.Character) end
		ray.FilterDescendantsInstances = skip
		draw(camera, now, storm)
	end
	for model, p in plates do
		if now - p.since > 1.4 then
			hide(model)
		elseif p.since ~= now then
			p.gui.Enabled = false
		end
	end
	if not storm then
		if gusts then
			gusts.part:Destroy()
			gusts = nil
		end
	elseif visible and now > nextGust then
		nextGust = now + random:NextNumber(0.55, 1.28)
		if workspace:Raycast(camera.CFrame.Position, v(0, 30, 0), ray) then return end
		local fx = gusts or dustSource()
		gusts = fx
		local forward = camera.CFrame.LookVector
		fx.part.CFrame = CFrame.new(camera.CFrame.Position + v(forward.X * 12 - 11, -2, forward.Z * 12))
		fx.dust:Emit(4)
		fx.sand:Emit(random:NextInteger(8, 16))
	end
end)
