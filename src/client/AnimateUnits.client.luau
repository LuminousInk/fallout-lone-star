--!strict
-- The server owns combat and a single root pose per actor. Motors only change
-- what this client draws between those poses. No per-joint remotes are needed.
local Tags = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local rot, cf = CFrame.Angles, CFrame.new
local sin, cos, abs, clamp = math.sin, math.cos, math.abs, math.clamp
local rng = Random.new()

type Actor = {
	root: BasePart, motor: {[string]: Motor6D}, previous: Vector3,
	kind: string, scale: number, mutant: boolean, elapsed: number,
	speed: number, stride: number, offset: number, death: number?,
}
local actors: {[Model]: Actor} = {}
local function attach(model: Instance)
	if not model:IsA("Model") or actors[model] or not model:IsDescendantOf(workspace) then return end
	local root = model.PrimaryPart or model:FindFirstChild("Root")
	if not root or not root:IsA("BasePart") then return end
	local joints: {[string]: Motor6D} = {}
	for _, obj in model:GetDescendants() do
		if obj:IsA("Motor6D") and obj.Name:sub(1,5) == "Drive" then
			joints[obj.Name:sub(6)] = obj
		end
	end
	for _, name in {"Hips","Chest","Head","ArmL","ArmR","ElbowL","ElbowR","ThighL","ThighR","ShinL","ShinR"} do
		if not joints[name] then return end
	end
	local phase = rng:NextNumber(0,math.pi*2)
	actors[model] = {
		root=root, motor=joints, previous=root.Position, kind=model:GetAttribute("Kind"),
		scale=model:GetAttribute("RigScale") or 1, mutant=model:GetAttribute("Mutant")==true,
		elapsed=0, speed=0, stride=phase, offset=phase,
	}
end
local function register(model: Instance)
	-- Atomic streaming normally supplies the whole rig at once. Allow a tag to
	-- arrive one replication pass earlier than the joints on a congested link.
	task.defer(function()
		attach(model)
		if model:IsA("Model") and not actors[model] then
			task.delay(.25,function()
				if Tags:HasTag(model,"FrontierUnit") then attach(model) end
			end)
		end
	end)
end
Tags:GetInstanceAddedSignal("FrontierUnit"):Connect(register)
Tags:GetInstanceRemovedSignal("FrontierUnit"):Connect(function(unit)
	if unit:IsA("Model") then actors[unit] = nil end
end)
for _, unit in Tags:GetTagged("FrontierUnit") do register(unit) end

local function spall(actor: Actor)
	local position = actor.root.Position + Vector3.yAxis*3.7*actor.scale
	for i = 1, 7 do
		local shard = Instance.new("WedgePart")
		shard.Name = "Salt flake"
		shard.Anchored = true
		shard.CastShadow = false
		shard.CanCollide = false
		shard.CanTouch = false
		shard.CanQuery = false
		shard.Material = if i%3==0 then Enum.Material.Neon else Enum.Material.Slate
		shard.Color = if i%3==0 then Color3.fromRGB(253,166,62) else Color3.fromRGB(202,165,123)
		shard.Size = Vector3.new(.21,.64,.27)*actor.scale
		local longitude = actor.offset+i*2.4
		local origin = cf(position)*rot(0,longitude,0)
		shard.CFrame = origin*cf(0,rng:NextNumber(-1,1),.5)
		shard.Parent = workspace
		local tween = TweenService:Create(shard,TweenInfo.new(rng:NextNumber(.35,.64),Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{
			CFrame=origin*cf(0,rng:NextNumber(-3,2),rng:NextNumber(2,4)*actor.scale)*rot(i*.8,.5,2),
			Transparency=1, Size=Vector3.new(.04,.04,.04),
		})
		tween:Play()
		task.delay(.7,function() shard:Destroy() end)
	end
end

local function pose(unit: Model, actor: Actor, now: number, distance: number)
	local joints, kind = actor.motor, actor.kind
	local dt = actor.elapsed
	actor.elapsed = 0
	local position = actor.root.Position
	local diff = position - actor.previous
	actor.previous = position
	local meters = Vector3.new(diff.X,0,diff.Z).Magnitude / actor.scale
	local speed = math.min(meters/math.max(.001,dt),22)
	-- Smooth the intervals between sparse server moves without adding an
	-- extra delay to the server-owned root, collision or attack feedback.
	local decay = math.exp(-dt*6.5)
	actor.speed = actor.speed*decay+speed*(1-decay)
	actor.stride += math.min(.86,actor.speed*dt*1.69)
	local walk = math.min(1,actor.speed/6)
	local elapsed = now - (unit:GetAttribute("AttackAt") or -100)
	local age = if kind=="Colossus" or kind=="Wrecker" then elapsed*.74 else elapsed
	local strike = if age>=0 and age<.5 then sin(math.pi*(age/.5)^.61)^2 else 0
	local follow = if age>=0 and age<.65 then sin(age*math.pi/.65)^2 else 0
	local arm = if actor.mutant then 0 else .07
	local phase = actor.stride
	local step, lift = sin(phase)*walk,cos(phase)*walk
	local breath = sin(now*2.31 + actor.offset)
	local twist = sin(now*.87 + actor.offset*.69)
	local stance = if kind=="Runner" then .18 elseif actor.mutant then .083 else .013
	local big = actor.mutant
	local death = actor.death
	if not death and unit:GetAttribute("Dead") then
		death = now
		actor.death = death
		if big and distance<185 then spall(actor) end
	end
	if death then
		local fallen = clamp((now-death)/.52,0,1)^1.8
		joints.Hips.Transform = cf(0,fallen*.63*actor.scale,0)*rot(1.45*fallen,0,.29*fallen)
		joints.Chest.Transform = rot(-.34*(1-fallen),0,0)
		joints.Head.Transform = rot(.23,0,0)
		joints.ArmL.Transform = rot(.42*fallen,0,-1.03*fallen)
		joints.ArmR.Transform = rot(.78*fallen,0,.79*fallen)
		joints.ShinL.Transform = rot(-.18*fallen,0,0)
		joints.ShinR.Transform = rot(-.47*fallen,0,0)
		return
	end
	local rise = (lift*lift*.092 - .035*walk + .026*breath)*actor.scale
	local roar = kind=="Howler" or kind=="Spitter"
	local lunge = (if roar then -.25 else .33)*strike
	joints.Hips.Transform = cf(.065*step*actor.scale,rise,-strike*.12*actor.scale)*rot(0,-step*.053,0)
	joints.Chest.Transform = rot(-stance-.09*walk-.02*breath-lunge,step*.14+strike*.3,.051*step)
	joints.Head.Transform = rot(stance+.035*breath+.038*walk+(if roar then strike*.25 else lunge*.62),.10*twist*(1-walk)-step*.09-strike*.19,.032*twist)
	joints.ThighL.Transform = rot(.55*step+.19*math.max(0,lift),0,-.025)
	joints.ThighR.Transform = rot(-.55*step+.19*math.max(0,-lift),0,.025)
	joints.ShinL.Transform = rot(-.71*math.max(lift,0),0,0)
	joints.ShinR.Transform = rot(-.71*math.max(-lift,0),0,0)
	local out = if big then .115 else .05
	local lean = -.04+.037*breath
	local reach = if roar then .61 elseif big then 1.3 else 1.17
	local left = if roar or kind=="Colossus" then 1.23 else -.21
	joints.ArmL.Transform = rot(lean-step*.53 + left*strike,-.03,-out-.038*twist-(if roar then .85 else .2)*follow)
	joints.ArmR.Transform = rot(lean+step*.53 + reach*strike,-.15*follow,out-.038*twist+(if roar then .85 else .34)*follow)
	joints.ElbowL.Transform = rot(arm+.17*walk-.095*step+.23*follow,0,0)
	joints.ElbowR.Transform = rot(arm+.17*walk+.095*step-.53*strike+.33*follow,0,0)
end

RunService.PreSimulation:Connect(function(dt: number)
	local camera = workspace.CurrentCamera
	if not camera then return end
	local eye = camera.CFrame.Position
	local now = workspace:GetServerTimeNow()
	for unit, actor in actors do
		if not unit.Parent or not actor.root.Parent then
			actors[unit] = nil
			continue
		end
		local distance = (actor.root.Position-eye).Magnitude
		local interval = if distance<75 then 0 elseif distance<150 then 1/30 elseif distance<260 then 1/15 else .16
		actor.elapsed += dt
		if actor.elapsed>=interval then pose(unit,actor,now,distance) end
	end
end)
