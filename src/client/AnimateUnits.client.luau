--!strict
-- The server owns combat and a single root pose per actor. Motors only change
-- what this client draws between those poses. No per-joint remotes are needed.
local Tags = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local rot, cf = CFrame.Angles, CFrame.new
local sin, cos, clamp = math.sin, math.cos, math.clamp
local rng = Random.new()

type Actor = {
	root: BasePart,
	motor: { [string]: Motor6D },
	previous: Vector3,
	kind: string,
	scale: number,
	mutant: boolean,
	elapsed: number,
	speed: number,
	stride: number,
	travel: number,
	wake: number,
	awake: boolean,
	started: number,
	offset: number,
	death: number?,
	portrait: any?,
}
local Skin=require(script.Parent.CastSkin)
local actors: { [Model]: Actor } = {}
local riderJoints = {
	"Hips",
	"Driver",
	"RiderL",
	"RiderR",
	"Flag",
	"WheelL1",
	"WheelL2",
	"WheelL3",
	"WheelR1",
	"WheelR2",
	"WheelR3",
}
local ticketJoints =
	{ "Hips", "Chest", "Head", "Hat", "Slip", "WheelL", "WheelR", "ArmL", "ArmR", "ElbowL", "ElbowR" }
local walkerJoints =
	{ "Hips", "Chest", "Head", "ArmL", "ArmR", "ElbowL", "ElbowR", "ThighL", "ThighR", "ShinL", "ShinR" }
local function attach(model: Instance)
	if not model:IsA("Model") or actors[model] or not model:IsDescendantOf(workspace) then return end
	local root = model.PrimaryPart or model:FindFirstChild("Root")
	if not root or not root:IsA("BasePart") then return end
	local joints: { [string]: Motor6D } = {}
	for _, obj in model:GetDescendants() do
		if obj:IsA("Motor6D") and obj.Name:sub(1, 5) == "Drive" then joints[obj.Name:sub(6)] = obj end
	end
	local kind, scale = model:GetAttribute("Kind"), model:GetAttribute("RigScale")
	local rig = if kind == "Scrap Hauler"
		then riderJoints
		elseif kind == "Conductor" then ticketJoints
		else walkerJoints
	for _, name in rig do
		if not joints[name] then return end
	end
	local phase = rng:NextNumber(0, math.pi * 2)
	local active = model:GetAttribute("Awake") == true
	actors[model] = {
		root = root,
		motor = joints,
		previous = root.Position,
		kind = if type(kind) == "string" then kind else model.Name,
		scale = if type(scale) == "number" and scale > 0 then scale else 1,
		mutant = model:GetAttribute("Mutant") == true,
		elapsed = 0,
		speed = 0,
		stride = phase,
		travel = 0,
		wake = if active then 1 else 0,
		awake = active,
		started = -100,
		offset = phase,
	}
end

local function truck(actor: Actor, now: number, hit: number)
	local m = actor.motor
	local rolling = clamp(actor.speed / 12, 0, 1)
	local bump = sin(actor.travel * 1.27) * rolling
	local sway = cos(actor.travel * 0.72) * rolling
	local engine = 0.009 * sin(now * 28 + actor.offset)
	local collapse = if actor.death then clamp((now - actor.death) * 1.95, 0, 1) else 0
	-- The large front tires share the same road speed as the smaller rears.
	local front = rot(-actor.travel / 1.373, 0, 0)
	local rear = rot(-actor.travel / 1.208, 0, 0)
	m.WheelL1.Transform = front
	m.WheelR1.Transform = front
	m.WheelL2.Transform = rear
	m.WheelR2.Transform = rear
	m.WheelL3.Transform = rear
	m.WheelR3.Transform = rear
	m.Hips.Transform = cf(0, bump * 0.09 + engine - 0.61 * collapse, -0.58 * hit)
		* rot(0.021 * bump - 0.103 * hit - 0.12 * collapse, 0, 0.024 * sway + 0.29 * collapse)
	m.Driver.Transform =
		rot(-0.07 + 0.04 * bump - 0.1 * hit - 0.67 * collapse, 0.099 * sin(now * 0.81), -0.06 * sway)
	m.RiderL.Transform = rot(-0.14 - 0.09 * bump + 0.37 * hit + 0.64 * collapse, -0.138 * cos(now), -0.13 * sway)
	m.RiderR.Transform =
		rot(-0.09 + 0.088 * bump + 0.19 * hit - 0.96 * collapse, 0.18 * sin(now * 0.87), -0.10 * sway - 0.05)
	m.Flag.Transform =
		rot(0.03 * sin(now * 5.2) + 0.12 * rolling, 0.092 * sin(now * 6.9), 0.11 * sway - 0.095 * hit)
end

local function ticket(unit: Model, actor: Actor, now: number, dt: number, distance: number)
	local m = actor.motor
	local awake = unit:GetAttribute("Awake") == true
	if awake ~= actor.awake then
		actor.awake = awake
		actor.started = now
	end
	local t = now - actor.started
	local pulse = if awake and t < 1.4 then sin(math.pi * (t / 1.4)) ^ 2 else 0
	actor.wake += ((if awake then 1 else 0) - actor.wake) * (1 - math.exp(-dt * 6.2))
	local on = actor.wake
	local rest = 1 - on
	local bow = sin(now * 2.7 + actor.offset) * on
	local track = 0
	local camera = workspace.CurrentCamera
	if camera and distance < 20 then
		local here = actor.root.CFrame:PointToObjectSpace(camera.CFrame.Position)
		track = clamp(math.atan2(-here.X, -here.Z), -0.77, 0.77) * on
	end
	local drive = rot(-actor.travel / 0.5, 0, 0)
	m.WheelL.Transform = drive
	m.WheelR.Transform = drive
	m.Hips.Transform = rot(-0.015 * bow, 0, 0.02 * bow)
	m.Chest.Transform = cf(0, -0.208 * rest + 0.027 * bow, 0) * rot(-0.153 * rest + 0.051 * pulse, track * 0.29, 0)
	m.Head.Transform = cf(0, -0.25 * rest + 0.013 * bow + 0.11 * pulse, 0)
		* rot(-0.414 * rest + 0.053 * bow + 0.064 * pulse, track * 0.75, 0.078 * bow)
	m.Hat.Transform = cf(0, 0.124 * pulse, 0) * rot(-0.061 * bow, 0.051 * bow, -0.101 * pulse)
	m.ArmL.Transform = rot(0.49 * on - 0.115 * bow, 0, -0.186 * on)
	m.ArmR.Transform = rot(0.31 * on + 0.071 * bow + 1.41 * pulse, 0, 0.051 * on + 0.97 * pulse)
	m.ElbowL.Transform = rot(0.28 * on, -0.16 * on, 0)
	m.ElbowR.Transform = rot(0.379 * on + 0.422 * pulse, 0.2 * on, -0.67 * pulse)
	m.Slip.Transform = cf(0, 0.092 * rest - 0.071 * pulse, 0.019 * rest) * rot(0.04 * bow, 0, 0)
end
local function register(model: Instance)
	-- Atomic streaming normally supplies the whole rig at once. Allow a tag to
	-- arrive one replication pass earlier than the joints on a congested link.
	task.defer(function()
		attach(model)
		if model:IsA("Model") and not actors[model] then
			task.delay(0.25, function()
				if Tags:HasTag(model, "FrontierUnit") then attach(model) end
			end)
		end
	end)
end
Tags:GetInstanceAddedSignal("FrontierUnit"):Connect(register)
Tags:GetInstanceRemovedSignal("FrontierUnit"):Connect(function(unit)
	if unit:IsA("Model") then Skin.remove(actors[unit]) actors[unit] = nil end
end)
for _, unit in Tags:GetTagged("FrontierUnit") do
	register(unit)
end

local function spall(actor: Actor)
	local position = actor.root.Position + Vector3.yAxis * 3.7 * actor.scale
	for i = 1, 7 do
		local shard = Instance.new("WedgePart")
		shard.Name = "Salt flake"
		shard.Anchored = true
		shard.CastShadow = false
		shard.CanCollide = false
		shard.CanTouch = false
		shard.CanQuery = false
		shard.Material = if i % 3 == 0 then Enum.Material.Neon else Enum.Material.Slate
		shard.Color = if i % 3 == 0 then Color3.fromRGB(253, 166, 62) else Color3.fromRGB(202, 165, 123)
		shard.Size = Vector3.new(0.21, 0.64, 0.27) * actor.scale
		local longitude = actor.offset + i * 2.4
		local origin = cf(position) * rot(0, longitude, 0)
		shard.CFrame = origin * cf(0, rng:NextNumber(-1, 1), 0.5)
		shard.Parent = workspace
		local tween = TweenService:Create(
			shard,
			TweenInfo.new(rng:NextNumber(0.35, 0.64), Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{
				CFrame = origin
					* cf(0, rng:NextNumber(-3, 2), rng:NextNumber(2, 4) * actor.scale)
					* rot(i * 0.8, 0.5, 2),
				Transparency = 1,
				Size = Vector3.new(0.04, 0.04, 0.04),
			}
		)
		tween:Play()
		task.delay(0.7, function() shard:Destroy() end)
	end
end

-- Each delegate keeps their props in hand as they move. Only a nearby player
-- in front of the speaker draws a glance. The patrol bot retains combat aim.
local function delegation(actor: Actor, now: number, distance: number, walk: number, breath: number, twist: number)
	local kind, j = actor.kind, actor.motor
	local clock = now + actor.offset
	if j.Receipt then
		local feed = math.max(0, sin(clock * 0.986)) ^ 20
		j.Receipt.Transform = cf(0, 0.061 * feed, 0)
			* rot(0.17 * feed + 0.083 * sin(clock * 4.07) + walk * 0.13 * breath, 0, 0.039 * twist)
	end
	if kind == "Collector" then return end
	local idle = 1 - walk
	local glance = rot(0.018 * breath, 0.108 * twist, 0.021 * twist)
	local camera = workspace.CurrentCamera
	if camera and distance < 20 then
		local localEye = actor.root.CFrame:PointToObjectSpace(camera.CFrame.Position)
		local forward = -localEye.Z
		local interest = clamp((20 - distance) / 7, 0, 1) * clamp(forward * 0.5, 0, 1)
		local bearing = clamp(-math.atan2(localEye.X, forward), -0.58, 0.58)
		local pitch = clamp(math.atan2(localEye.Y - 5.12 * actor.scale, math.max(1, forward)), -0.21, 0.195)
		glance = glance:Lerp(rot(pitch + 0.013 * breath, bearing, 0.02 * twist), 0.9 * interest)
	end
	local nod = math.max(0, sin(clock * 0.714)) ^ 8
	if kind == "Envoy1" then
		glance *= rot(-0.053 - 0.084 * nod, 0, 0)
		j.Chest.Transform *= rot(-0.02 * breath, 0, 0.013 * twist)
		j.ElbowL.Transform *= rot(0.04 * twist, 0, 0)
	elseif kind == "Envoy2" then
		glance *= rot(-0.042 - 0.27 * nod, -0.096 * nod, -0.063)
		j.ElbowR.Transform *= rot(0.143 * nod, 0, 0.037 * twist)
	elseif kind == "Envoy3" then
		glance *= rot(-0.067 - 0.142 * nod, 0, 0.02)
		j.ElbowL.Transform *= rot(0.033 * breath, 0, 0.048 * twist)
		j.ElbowR.Transform *= rot(0.087 * nod, 0.04 * twist, 0)
	elseif kind == "Envoy4" then
		glance *= rot(0.038 * breath, 0, 0.105 * nod)
		j.ElbowL.Transform *= rot(0.183 * nod, 0, -0.077 * twist)
	elseif kind == "Envoy5" then
		glance *= rot(0.073 - 0.117 * nod, 0.035 * twist, -0.102)
		j.Aureole.Transform = rot(0, 0, 0.055 * sin(clock * 0.396))
		j.Servo.Transform = cf(-0.12 * twist, 0.136 * sin(clock * 2.332), 0.088 * breath)
			* rot(-0.157 + 0.136 * twist, -0.321 + 0.44 * sin(clock * 1.162), 0.098 * breath)
		j.ArmR.Transform *= rot(0.071 * twist, -0.116 * breath, 0.117 + 0.064 * breath)
		j.ElbowR.Transform *= rot(-0.235 - 0.049 * twist, 0.204 * twist, -0.061 * breath)
		j.ElbowL.Transform *= rot(-0.052 + 0.051 * twist, 0, 0.064 * breath)
	elseif kind == "Envoy6" then
		glance *= rot(-0.098 * nod, 0, 0.043)
		j.Streamer.Transform = rot(0.085 * twist, -0.17 * twist, 0.092 * sin(clock * 3.709) + 0.024 * breath)
		j.ElbowL.Transform *= rot(0.129 * nod, -0.048 * twist, 0)
	elseif kind == "Envoy7" then
		glance *= rot(-0.19 * nod, -0.182 * nod, 0)
		j.Cards.Transform = rot(-.17 * nod, .11 * twist, .23 * twist + .048 * sin(clock * 3.8))
		j.ElbowR.Transform *= rot(0.069 * nod, 0.087 * nod, 0)
	end
	j.Head.Transform = j.Head.Transform:Lerp(glance, idle)
end

local function pose(unit: Model, actor: Actor, now: number, distance: number)
	local joints, kind = actor.motor, actor.kind
	local dt = actor.elapsed
	actor.elapsed = 0
	local position = actor.root.Position
	local diff = position - actor.previous
	actor.previous = position
	local meters = Vector3.new(diff.X, 0, diff.Z).Magnitude / actor.scale
	local speed = math.min(meters / math.max(0.001, dt), 22)
	-- Smooth the intervals between sparse server moves without adding an
	-- extra delay to the server-owned root, collision or attack feedback.
	local decay = math.exp(-dt * 6.5)
	actor.speed = actor.speed * decay + speed * (1 - decay)
	actor.travel += actor.speed * dt
	actor.stride += math.min(0.86, actor.speed * dt * (if kind == "Patchwork" then 1.02 else 1.69))
	if kind == "Conductor" then
		ticket(unit, actor, now, dt, distance)
		return
	end
	local walk = math.min(1, actor.speed / 6)
	local attack = unit:GetAttribute("AttackAt")
	local elapsed = now - (if type(attack) == "number" then attack else -100)
	local age = if kind == "Colossus"
			or kind == "Wrecker"
			or kind == "Warboss"
			or kind == "Patchwork"
		then elapsed * 0.74
		else elapsed
	local strike = if age >= 0 and age < 0.5 then sin(math.pi * (age / 0.5) ^ 0.61) ^ 2 else 0
	local follow = if age >= 0 and age < 0.65 then sin(age * math.pi / 0.65) ^ 2 else 0
	local arm = if actor.mutant then 0 else 0.07
	local phase = actor.stride
	local step, lift = sin(phase) * walk, cos(phase) * walk
	local breath = sin(now * 2.31 + actor.offset)
	local twist = sin(now * 0.87 + actor.offset * 0.69)
	local stance = if kind == "Runner" then 0.18 elseif actor.mutant then 0.083 else 0.013
	local big = actor.mutant
	local death = actor.death
	if not death and unit:GetAttribute("Dead") then
		death = now
		actor.death = death
		if big and distance < 185 then spall(actor) end
	end
	if kind == "Scrap Hauler" then
		truck(actor, now, strike)
		return
	end
	if death then
		local fallen = clamp((now - death) / 0.52, 0, 1) ^ 1.8
		joints.Hips.Transform = cf(0, fallen * 0.63 * actor.scale, 0) * rot(1.45 * fallen, 0, 0.29 * fallen)
		joints.Chest.Transform = rot(-0.34 * (1 - fallen), 0, 0)
		joints.Head.Transform = rot(0.23, 0, 0)
		joints.ArmL.Transform = rot(0.42 * fallen, 0, -1.03 * fallen)
		joints.ArmR.Transform = rot(0.78 * fallen, 0, 0.79 * fallen)
		joints.ShinL.Transform = rot(-0.18 * fallen, 0, 0)
		joints.ShinR.Transform = rot(-0.47 * fallen, 0, 0)
		return
	end
	local rise = (lift * lift * 0.092 - 0.035 * walk + 0.026 * breath) * actor.scale
	local roar = kind == "Howler" or kind == "Spitter"
	local lunge = (if roar then -0.25 else 0.33) * strike
	joints.Hips.Transform = cf(0.065 * step * actor.scale, rise, -strike * 0.12 * actor.scale)
		* rot(0, -step * 0.053, 0)
	joints.Chest.Transform =
		rot(-stance - 0.09 * walk - 0.02 * breath - lunge, step * 0.14 + strike * 0.3, 0.051 * step)
	joints.Head.Transform = rot(
		stance + 0.035 * breath + 0.038 * walk + (if roar then strike * 0.25 else lunge * 0.62),
		0.10 * twist * (1 - walk) - step * 0.09 - strike * 0.19,
		0.032 * twist
	)
	joints.ThighL.Transform = rot(0.55 * step + 0.19 * math.max(0, lift), 0, -0.025)
	joints.ThighR.Transform = rot(-0.55 * step + 0.19 * math.max(0, -lift), 0, 0.025)
	joints.ShinL.Transform = rot(-0.71 * math.max(lift, 0), 0, 0)
	joints.ShinR.Transform = rot(-0.71 * math.max(-lift, 0), 0, 0)
	local out = if big then 0.115 else 0.05
	local lean = -0.04 + 0.037 * breath
	local reach = if roar then 0.61 elseif big then 1.3 else 1.17
	local left = if roar or kind == "Colossus" then 1.23 else -0.21
	joints.ArmL.Transform =
		rot(lean - step * 0.53 + left * strike, -0.03, -out - 0.038 * twist - (if roar then 0.85 else 0.2) * follow)
	joints.ArmR.Transform = rot(
		lean + step * 0.53 + reach * strike,
		-0.15 * follow,
		out - 0.038 * twist + (if roar then 0.85 else 0.34) * follow
	)
	joints.ElbowL.Transform = rot(arm + 0.17 * walk - 0.095 * step + 0.23 * follow, 0, 0)
	joints.ElbowR.Transform = rot(arm + 0.17 * walk + 0.095 * step - 0.53 * strike + 0.33 * follow, 0, 0)
	if kind == "Worker" and unit:GetAttribute("Worksite") then
		local clock=now+actor.offset
		local idle=1-walk
		local workReach=idle*(.5-.5*math.cos(clock*2.3))
		local turn=idle*math.sin(clock*2.3)
		joints.Chest.Transform *= rot(-.21*workReach,.12*turn,-.06*workReach)
		joints.Head.Transform *= rot(-.16*idle+.07*workReach,-.12*turn,0)
		joints.ArmL.Transform *= rot(.79*idle+.17*workReach,-.13*idle,-.17*idle)
		joints.ElbowL.Transform *= rot(.62*idle-.29*workReach,0,0)
		joints.ArmR.Transform *= rot(.47*idle+.93*workReach,.16*idle,.13*idle)
		joints.ElbowR.Transform *= rot(.81*idle-.68*workReach,0,0)
	elseif kind == "Collector" or kind:sub(1, 5) == "Envoy" then
		delegation(actor, now, distance, walk, breath, twist)
	elseif kind == "Warboss" then
		joints.Crown.Transform = rot(0, 0, 0.054 * twist - 0.08 * step + 0.189 * follow)
		joints.Chime.Transform = rot(-0.31 * step + 0.49 * follow, 0, 0.101 * breath + 0.36 * strike)
		joints.Banner.Transform = rot(0.193 * math.abs(step) + 0.018 * breath, 0, -0.06 * step)
		joints.ArmL.Transform = rot(lean - step * 0.39 + 1.71 * strike, -0.31 * follow, -0.21 - 0.55 * follow)
		joints.ArmR.Transform = rot(lean + step * 0.46 - 0.33 * strike, 0.16 * follow, 0.151 + 0.37 * follow)
		joints.ElbowL.Transform = rot(0.21 * walk - 0.33 * strike + 0.18 * follow, 0, 0)
	elseif kind == "Patchwork" then
		-- A stiff press cycle, a looser replacement claw and a searching lens.
		local jack = math.min(1, math.max(0, follow * 2))
		joints.Chest.Transform =
			rot(-0.034 - 0.127 * jack + 0.021 * lift, step * 0.083 + 0.23 * strike, 0.068 * step)
		joints.Head.Transform = rot(0.051 * breath, 0.36 * twist * (1 - strike) - 0.128 * step, 0.046 * lift)
		joints.ArmL.Transform = rot(-0.124 - 0.281 * step - 0.25 * follow, 0, -0.126)
		joints.ArmR.Transform = rot(0.23 * step + 0.955 * jack, 0, 0.071)
		joints.ElbowR.Transform = cf(0, 0, -0.508 * strike) * rot(-0.044 - 0.144 * jack, 0, 0)
	end
end

local nextCheck=0
RunService.PreSimulation:Connect(function(dt: number)
	local camera = workspace.CurrentCamera
	if not camera then return end
	local eye = camera.CFrame.Position
	local now = workspace:GetServerTimeNow()
	if now>=nextCheck then Skin.refresh(actors,eye) nextCheck=now+.12 end
	for unit, actor in actors do
		if not unit.Parent or not actor.root.Parent then
			Skin.remove(actor)
			actors[unit] = nil
			continue
		end
		local distance = (actor.root.Position - eye).Magnitude
		local interval = if distance < 75
			then 0
			elseif distance < 150 then 1 / 30
			elseif distance < 260 then 1 / 15
			else 0.16
		actor.elapsed += dt
		if actor.elapsed >= interval then pose(unit, actor, now, distance) Skin.drive(actor,now) end
	end
end)

-- Late-streaming costumes can miss the default camera's initial fade. Apply
-- this local-only override after the first-person camera updates, without ever
-- changing another player's visibility or touching the FPS viewmodel.
local localPlayer = game:GetService("Players").LocalPlayer
local costume: Instance? = nil
local hidden = false
local added: RBXScriptConnection? = nil
local function localVisibility(piece: Instance)
	if piece:IsA("BasePart") then piece.LocalTransparencyModifier = if hidden then 1 else 0 end
end
RunService:BindToRenderStep("DrylineOriginVisibility", Enum.RenderPriority.Camera.Value + 3, function()
	local character = localPlayer.Character
	local nextCostume = if character then character:FindFirstChild("OriginAppearance") else nil
	local changed = nextCostume ~= costume
	if changed then
		if added then
			added:Disconnect()
			added = nil
		end
		costume = nextCostume
		if nextCostume then added = nextCostume.ChildAdded:Connect(localVisibility) end
	end
	if not character or not nextCostume then return end
	local camera = workspace.CurrentCamera
	local head = character:FindFirstChild("Head")
	if not camera or not head or not head:IsA("BasePart") then return end
	local inside = (camera.CFrame.Position - head.Position).Magnitude < 1.53
	local inFPS = inside
		or (
			localPlayer.CameraMode == Enum.CameraMode.LockFirstPerson
			and camera.CameraType ~= Enum.CameraType.Scriptable
		)
	if changed or hidden ~= inFPS then
		hidden = inFPS
		for _, piece in nextCostume:GetChildren() do
			localVisibility(piece)
		end
	end
end)
