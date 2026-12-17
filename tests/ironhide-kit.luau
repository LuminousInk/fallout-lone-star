local rb = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local bank = rb.deserializeModel(fs.readFile("kit/Salvage.rbxm"))[1]
local env = table.clone(rb)
env.game = {
	GetService = function()
		return { Salvage = bank }
	end,
}
env.script = { Parent = {} }
env.require = function(m)
	return m
end
local function load(name)
	return luau.load(fs.readFile("fresh/" .. name .. ".luau"), { environment = env })()
end
env.script.Parent.IronhideKit = load("IronhideKit")
env.script.Parent.BodyRig = load("BodyRig")
local rig = load("Runner")
local plan = load("Horde").plan
local approach = load("Approach")
local roles = {}
local actors, jointsByRole = {}, {}
for _, wave in { 1, 2, 3, 4, 5, 30, 40, 50 } do
	for _, p in plan(approach, wave, 4, 12) do
		if roles[p.role] then
			continue
		end
		local bot = bank.Mutant:Clone()
		local base = rb.CFrame.new(90, -17, 45) * rb.CFrame.Angles(0, 0.75, 0)
		for _, piece in bot:GetChildren() do
			local transform = piece.CFrame
			piece.Size *= p.scale
			piece.CFrame = base * rb.CFrame.new(transform.Position * p.scale) * transform.Rotation
			piece.Position = piece.CFrame.Position
		end
		local rest = rig(bot, base, p.index, p.scale, p.role)
		assert((base * rest).Position:FuzzyEq(bot.LowerTorso.CFrame.Position, 0.001), "pelvis drift")
		local joints, plates = 0, 0
		local motors, byName = {}, {}
		for _, obj in bot:GetDescendants() do
			if obj:IsA("Motor6D") then
				joints += 1
				local m = {
					Parent = obj.Parent,
					IsA = function(_, kind)
						return kind == "Motor6D"
					end,
				}
				table.insert(motors, m)
				byName[obj.Parent.Name] = m
				local a = obj.Part0.CFrame * obj.C0
				local b = obj.Part1.CFrame * obj.C1
				assert((a.Position - b.Position).Magnitude < 0.002, "joint detached")
			elseif obj:IsA("WeldConstraint") then
				plates += 1
				local part = obj.Part1
				assert(
					part.Parent == bot
						and not part.Anchored
						and part.Massless
						and not part.CanCollide
						and not part.CanTouch
						and not part.CanQuery,
					"unsafe trim"
				)
				assert((obj.Part0.CFrame.Position - part.CFrame.Position).Magnitude < 1.7 * p.scale, "floating armor")
			end
		end
		assert(joints == 15 and bot.PrimaryPart == bot.HumanoidRootPart and bot.Head.Neck.Part0 == bot.UpperTorso and plates <= 8, "rig budget")
		roles[p.role] = plates
		local actor = { pose = rb.CFrame.new(), bot = bot, basis = base }
		bot:SetAttribute("Role", p.role)
		function actor:GetAttribute(name)
			return bot:GetAttribute(name)
		end
		function actor:GetDescendants()
			return motors
		end
		function actor:GetPivot()
			return self.pose
		end
		jointsByRole[p.role] = byName
		table.insert(actors, actor)
	end
end
assert(
	roles.Bullhorn == 8 and roles.Scrapjaw == 5
		and roles.Scrapper == 0
		and roles.Brute == 3
		and roles.Runner == 1
		and roles.Wrecker == 3
		and roles.Colossus == 5,
	"role mismatch"
)
print("PASS seven Ironhide fallback kits, 15 linked joints each and salvaged trim")

-- Run the streamed client with the real rig's joint names and attributes.
local function signal()
	return {
		Connect = function(self, fn)
			assert(not self.fire, "duplicate tick")
			self.fire = fn
			return {
				Disconnect = function()
					self.fire = nil
				end,
			}
		end,
	}
end
local added, removed, tick = signal(), signal(), signal()
local services = {
	CollectionService = {
		GetInstanceAddedSignal = function()
			return added
		end,
		GetInstanceRemovedSignal = function()
			return removed
		end,
		GetTagged = function()
			return actors
		end,
	},
	RunService = { PreSimulation = tick },
}
env.game = {
	GetService = function(_, key)
		return services[key]
	end,
}
env.workspace = { CurrentCamera = { CFrame = rb.CFrame.new() } }
env.script.Parent.KeyPoses = function() end
luau.load(fs.readFile("cab/Stride.client.luau"), { environment = env })()
local function walk(rate)
	for i = 1, rate do
		for _, actor in actors do
			actor.pose = rb.CFrame.new(0, 0, i * 8 / rate)
		end
		tick.fire(1 / rate)
	end
end
walk(60)
local output = require("@lune/process").args[1]
if output and output:match("ironhide%-poses%.json$") then
	-- Optional offline pose inspection. Only dimensions and rigid transforms
	-- leave the fixture. The original Roblox mesh URLs are never resolved.
	local poses = {}
	for _, actor in actors do
		local bot = actor.bot
		local role = bot:GetAttribute("Role")
		local motors = jointsByRole[role]
		local frames = { LowerTorso = actor.basis:ToObjectSpace(bot.LowerTorso.CFrame) }
		local function resolve(part)
			if not frames[part.Name] then
				local joint = part:FindFirstChildWhichIsA("Motor6D")
				frames[part.Name] = resolve(joint.Part0)
					* joint.C0
					* (motors[part.Name].Transform or rb.CFrame.new())
					* joint.C1:Inverse()
			end
			return frames[part.Name]
		end
		local pieces = {}
		for _, part in bot:GetChildren() do
			local weld = part:FindFirstChildWhichIsA("WeldConstraint")
			local cf = if weld
				then resolve(weld.Part0) * weld.Part0.CFrame:ToObjectSpace(part.CFrame)
				else resolve(part)
			table.insert(
				pieces,
				{ name = part.Name, size = { part.Size.X, part.Size.Y, part.Size.Z }, cf = { cf:GetComponents() } }
			)
		end
		poses[role] = pieces
	end
	fs.writeFile(output, require("@lune/serde").encode("json", poses))
end
local lean = {}
for role, j in jointsByRole do
	lean[role] = j.UpperTorso.Transform.UpVector.Z
	assert(j.LeftUpperLeg.Transform.UpVector.Z * j.RightUpperLeg.Transform.UpVector.Z <= 0.05, "legs out of phase")
end
assert(lean.Runner > lean.Scrapper and lean.Scrapper > lean.Bullhorn, "role posture")
for i = 1, 45 do
	for _, actor in actors do
		actor.pose = rb.CFrame.new(0, math.sin(i) * 0.1, 8)
	end
	tick.fire(1 / 60)
end
for _, j in jointsByRole do
	for _, name in { "LeftUpperLeg", "RightUpperLeg", "LeftFoot", "RightFoot" } do
		assert(math.abs(j[name].Transform.UpVector.Z) < 0.002, "foot frozen in air on stop")
	end
end
for _, actor in actors do
	removed.fire(actor)
end
assert(not tick.fire, "frame callback leaked")
print("PASS client role posture, planted stops with vertical bob and stream cleanup")
