-- lune run tests/camp-compat <current.rbxl> <baseline.rbxl>
-- STR1 stores camp counters. FLS2 uses the independent, fixed region order.
local fs = require("@lune/fs")
local rb = require("@lune/roblox")
local luau = require("@lune/luau")
local args = require("@lune/process").args
local keys = { "roundhouse", "mission", "wattz", "webb", "perdido", "phantom", "sinkhole", "loop", "rustmaw" }

local function module(instance)
	return luau.load(instance.Source, { environment = table.clone(rb) })()
end
local function read(path)
	local service = rb.deserializePlace(fs.readFile(path)):GetService("ServerScriptService")
	local slots = module(service.Strawn.Slots)(module(service.Bible))
	local count = 0
	for index, slot in slots do
		assert(keys[index] and slot.key == keys[index], path .. " region " .. tostring(index))
		count += 1
	end
	assert(count == 9, path .. " wrong region count")
	return module(service.Strawn.Round)
end

local current = read(args[1] or "../County-Crew-08.rbxl")
local baseline = read(args[2] or "../County-Crew-06.rbxl")
local function transfer(writer, reader, state, expected)
	local code = writer.save(state)
	assert(code == expected, "Unexpected checkpoint " .. code)
	local loaded = assert(reader.load(code), "Cannot read " .. code)
	local active = reader.new()
	assert(reader.begin(active, 2), "Cannot seed existing state")
	reader.restore(active, loaded)
	assert(active.remaining == 0 and reader.save(active) == expected, "Restore drift " .. code)
	assert(writer.load(reader.save(active)), "Cannot return " .. code)
end

for _, pair in { { baseline, current }, { current, baseline } } do
	local writer, reader = pair[1], pair[2]
	transfer(writer, reader, writer.new(), "STR1-0-0-0-100")
	local camp = assert(writer.load("STR1-16-3-2-73"), "Missing test camp")
	assert(writer.build(camp) and writer.begin(camp, 4), "Failed camp setup")
	writer.resolve(camp, true)
	transfer(writer, reader, camp, "STR1-13-3-3-64")
	while camp.remaining > 0 do
		writer.resolve(camp, false)
	end
	transfer(writer, reader, camp, "STR1-20-4-3-64")
	transfer(writer, reader, assert(writer.load("STR1-999999-99999-4-1"), "Maximum counters"), "STR1-999999-99999-4-1")
	assert(not reader.load("STR1-5-2-1-0") and not reader.load("STR1-1-100000-0-100"), "Accepted invalid camp")
end
local cap = assert(current.load("STR1-999999-99999-4-100"), "Maximum camp")
assert(current.begin(cap, 1), "Failed final wave")
while cap.remaining > 0 do
	current.resolve(cap, false)
end
transfer(current, baseline, cap, "STR1-999999-99999-4-100")
print("PASS nine ordered region keys in both builds, STR1 both directions, capped wave readable by baseline")
