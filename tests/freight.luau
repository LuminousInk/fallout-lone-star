local seated = require("./rail-surface")
local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local game = rb.deserializePlace(fs.readFile(require("@lune/process").args[1]))
local rail = game:GetService("Workspace").Boneyard["Rail network"]
local bible =
	require("@lune/luau").load(fs.readFile("src/shared/WorldBibleCatalog.luau"), { environment = table.clone(rb) })()
local slots = require("../fresh/Slots")(bible)
local main = require("../fresh/Mainline")
for i, branch in require("../fresh/Spurs")(slots, main) do
	local site = slots[if i == 1 then 3 else 5]
	local segments = {}
	local model = rail[branch.name .. " Spur"]
	for _, p in model:GetChildren() do
		if p.Name == "Ballast" then
			table.insert(segments, p)
		end
	end
	table.sort(segments, function(a, b)
		return a.CFrame.X < b.CFrame.X
	end)
	assert(#segments == #branch.points - 1, "incomplete spur")
	local previous
	for j, p in segments do
		local dir = p.CFrame.LookVector
		seated(p)
		local length = (p.Size.Z - 0.36) * 0.5
		local start = p.CFrame.Position - dir * length + p.CFrame.UpVector * 0.62
		local stop = p.CFrame.Position + dir * length + p.CFrame.UpVector * 0.62
		if previous then
			assert((start - previous).Magnitude < 0.005, "gap")
		else
			local connected = false
			for _, part in rail:GetChildren() do
				if part.Name == "Ballast" then
					local endPoint = part.CFrame.Position
						+ part.CFrame.LookVector * ((part.Size.Z - 0.36) * 0.5)
						+ part.CFrame.UpVector * 0.62
					if (endPoint - start).Magnitude < 0.005 then
						connected = true
						break
					end
				end
			end
			assert(connected, "disconnected turnout")
		end
		previous = stop
		assert((stop.Z - main(stop.X) - branch.main + 254) * (if i == 1 then -1 else 1) > 0, "crosses main")
		assert(math.abs(stop.Z - branch.points[j + 1][2]) < 0.005, "map mismatch")
	end
	assert(math.abs(previous.Z - site.z) < 500 and previous.X > site.x, "misses dock")
	print(branch.name, #segments, "spans connected to main and mapped")
end
