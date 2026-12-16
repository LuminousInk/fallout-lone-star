-- Local Studio client, new camp, standing at the desk before the siege.
assert(game.PlaceId == 0 and game:GetService("RunService"):IsStudio() and game:GetService("RunService"):IsClient(), "Local Studio client only")
local event = game.ReplicatedStorage.CampLedger
local name = event:GetAttribute("crewMilitia")
assert(name and name ~= "" and not name:find(",") and event:GetAttribute("crewFree") == "", "Need starter crew")
local function move(job, delta)
	local revision = event:GetAttribute("crewRevision")
	event:FireServer(job, delta, revision)
	task.wait(0.28)
	assert(event:GetAttribute("crewRevision") ~= revision, job)
end
local function worker()
	for _, model in game:GetService("CollectionService"):GetTagged("CampCrew") do
		if model:GetAttribute("ResidentName") == name then
			return model
		end
	end
	error("Missing resident " .. name)
end
local function position()
	return worker().LowerTorso.Position
end
local start = position()
move("militia", -1)
move("drivers", 1)
task.wait(1.2)
local before = position()
move("drivers", -1)
move("militia", 1)
local after = position()
task.wait(2.7)
local moved, gap, miss = (start - before).Magnitude, (before - after).Magnitude, (position() - start).Magnitude
print(name, moved, gap, miss)
assert(moved > 4 and moved < 16 and gap < 4 and miss < 0.1 and worker():GetAttribute("PostRole") == "Militia", "Interrupted transfer missed its route")
