-- Exercise the production ring loop with a simulated driver crossing tile
-- boundaries during terrain yields and a second player at another district.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local source = fs.readFile("fresh/Start.server.luau")
local ring = assert(source:match("(local function around%b().-\nend)"), "missing ring builder")
local pass = assert(
	source:match("%-%- Generate near ground.-while true do(.-)local crew = Players:GetPlayers"),
	"missing crew pass"
)
local crew = {}
local starts = { { X = 127, Z = 127 }, { X = -2500, Z = -3100 }, { X = 3601, Z = -679 }, { X = 1100, Z = 4250 } }
local function region(x, z)
	return math.floor(x / 128), math.floor(z / 128)
end
local function key(cx, cz)
	return cx * 10000 + cz
end
for count = 1, 4 do
	local reads, loaded, landmarks = 0, {}, 0
	local function complete()
		for i = 1, count do
			local cx, cz = region(starts[i].X, starts[i].Z)
			for x = cx - 5, cx + 5 do
				for z = cz - 5, cz + 5 do
					assert(loaded[key(x, z)], string.format("player %d missing tile %d,%d", i, x, z))
				end
			end
		end
	end
	local function tile(x, z)
		loaded[key(x, z)] = true
	end
	local function landmark()
		complete()
		landmarks += 1
	end
	for i = 1, count do
		local start = starts[i]
		crew[i] = {
			Character = {
				GetPivot = function()
					reads += 1
					local shift = if next(loaded) then 130 else 0
					return { Position = { X = start.X + shift, Z = start.Z } }
				end,
			},
		}
	end
	luau.load(
		ring .. "\n" .. pass,
		{
			environment = {
				Players = {
					GetPlayers = function()
						return crew
					end,
				},
				tile = tile,
				buildNear = landmark,
			},
		}
	)()
	complete()
	assert(landmarks == count, "missing district checks")
	assert(reads == count, "expected one position sample per player")
end
print("PASS moving crew, complete 11x11 near rings before landmarks for 1-4 players")
