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
local rig = load("Runner")
local plan = load("Horde").plan
local approach = load("Approach")
local roles = {}
for _, wave in { 1, 2, 3, 4, 5, 50 } do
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
		for _, obj in bot:GetDescendants() do
			if obj:IsA("Motor6D") then
				joints += 1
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
		assert(joints == 14 and plates <= 8, "rig budget")
		roles[p.role] = plates
	end
end
assert(
	roles.Bullhorn == 8
		and roles.Scrapper == 0
		and roles.Brute == 3
		and roles.Runner == 1
		and roles.Wrecker == 3
		and roles.Colossus == 5,
	"role mismatch"
)
print("PASS six Ironhide silhouettes, 14 linked joints each and salvaged trim")
