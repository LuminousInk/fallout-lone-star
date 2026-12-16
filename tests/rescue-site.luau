local rb, fs, luau = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau")
local V, enum = rb.Vector3.new, rb.Enum
local world, ignore = { Terrain = {} }, { {} }
local scenario, calls
local function checkParams(params)
	calls += 1
	assert(calls <= 108, "unbounded search")
	assert(params.FilterType == enum.RaycastFilterType.Exclude and params.FilterDescendantsInstances == ignore, "filters")
end
local avatar = {}
function avatar:FindFirstAncestorOfClass()
	return { FindFirstChildOfClass = function()
		return {}
	end }
end
function world:Raycast(origin, delta, params)
	checkParams(params)
	assert(params.RespectCanCollide and params.IgnoreWater == false, "floor filter")
	if delta.Y ~= -10 then
		if scenario == "wall" and delta.Y == 0 then
			return {}
		elseif scenario == "partition" and delta.Magnitude >= 4 then
			return {}
		end
		return nil
	end
	if scenario == "void" or (scenario == "edge" and origin.X % 1 ~= 0) then
		return nil
	end
	local y = if scenario == "drop" then -6 elseif scenario == "ledge" and origin.Z % 1 ~= 0 then 2 else 0
	return {
		Instance = if scenario == "standing" then avatar else self.Terrain,
		Position = V(origin.X, y, origin.Z),
		Normal = if scenario == "slope" then V(0.6, 0.8, 0) else V(0, 1, 0),
		Material = if scenario == "water" then enum.Material.Water else enum.Material.Rock,
	}
end
function world:GetPartBoundsInBox(cf, size, params)
	checkParams(params)
	assert(params.MaxParts == 1 and not params.RespectCanCollide, "include avatars")
	assert(size.X >= 3 and size.Y >= 6 and size.Z >= 3, "room to stand")
	if scenario == "crowded" or ((scenario == "rescuer" or scenario == "partition") and cf.Position.X == 0) then
		return { avatar }
	end
	return {}
end
function world:Blockcast(cf, size, delta, params)
	checkParams(params)
	assert(cf.Position.Y > 0 and size.X >= 3 and delta.Y > 5, "ceiling sweep")
	return if scenario == "ceiling" then {} else nil
end
local params = { new = function()
	return {}
end }
local rescue = luau.load(fs.readFile("fresh/RescueSite.luau"), { environment = {
	workspace = world, Vector3 = rb.Vector3, CFrame = rb.CFrame, Enum = enum,
	RaycastParams = params, OverlapParams = params,
} })()
local function try(name, point)
	scenario, calls = name, 0
	return rescue(point or V(0, 3, 0), ignore)
end
scenario, calls = "clear", 0
assert(rescue(V(0, 3, 0), ignore, { V(-7, 0, 0) }) == V(-7, 3.25, 0), "door landing")
scenario = "partition"
assert(not rescue(V(0, 3, 0), ignore, { V(7, 0, 0), V(-7, 0, 0) }), "exit through a wall")
assert(try("clear") == V(0, 3.25, 0), "clear site")
assert(try("rescuer") == V(5, 3.25, 0), "move around teammate")
for _, name in {
	"wall", "partition", "void", "water", "standing", "crowded", "ceiling", "drop", "slope", "edge", "ledge",
} do
	assert(try(name) == nil, name)
end
assert(try("invalid", V(math.huge, 0, 0)) == nil and calls == 0, "non-finite origin")
print("PASS bounded rescue, teammate clearance, obstructions, slopes, water, void and terrain")
