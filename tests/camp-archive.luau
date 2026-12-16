local make = require("../fresh/CampArchive")
local store, records, keys = {}, {}, {}
local reads, writes, mode = 0, 0, ""
function store:GetAsync(key)
	reads += 1
	assert(type(key) == "string", "owner key")
	if mode == "offline" then
		error("offline")
	end
	return records[key]
end
function store:UpdateAsync(key, transform)
	writes += 1
	if mode == "offline" then
		error("offline")
	end
	local update = transform(records[key])
	if mode == "contended" then
		assert(update, "first proposal")
		records[key] = { owner = update.owner, revision = update.revision, code = "rival" }
		update = transform(records[key])
	elseif mode == "replay" then
		assert(update, "replay proposal")
		update = transform(records[key])
	elseif mode == "corrupt-replay" then
		records[key] = false
		update = transform(records[key])
	end
	if not update then
		return nil
	end
	keys[update.owner] = key
	records[key] = update
	if mode == "lost" then
		error("acknowledgment lost")
	elseif mode == "empty" then
		return nil
	elseif mode == "wrong" then
		return { owner = update.owner, revision = update.revision, code = "other" }
	end
	return update
end
local a, b = make(store), make(store)
local function expect(owner, revision, code)
	local actual, value = a.read(owner)
	assert(actual == revision and value == code, "archive read")
end
for _, owner in { 0, -1, 1.25, math.huge, 0/0, 2^53, "10", true, {} } do
	expect(owner, nil, nil)
	assert(a.write(owner, 0, "camp") == "failed", "bad owner")
end
for _, version in { -1, 1.25, math.huge, 0/0, 2^53 - 1, "0", true, {} } do
	assert(a.write(10, version, "camp") == "failed", "bad version")
end
for _, code in { "", false, {}, "\255", string.rep("x", 257), string.rep("é", 129) } do
	assert(a.write(10, 0, code) == "failed", "bad payload")
end
assert(reads == 0 and writes == 0, "invalid request used store")
expect(10, 0, nil)
assert(a.write(10, 1, "stale") == "conflict", "missing record")
assert(a.write(10, 0, "first") == "saved", "first save")
assert(b.write(10, 0, "rival") == "conflict", "stale write")
expect(10, 1, "first")
expect(11, 0, nil)
local full = string.rep("x", 256)
assert(b.write(11, 0, full) == "saved", "256 bytes")
expect(11, 1, full)
assert(keys[10] ~= keys[11], "owner collision")
mode = "offline"
expect(10, nil, nil)
local before = writes
assert(a.write(10, 1, "lost") == "failed" and writes == before + 1, "offline retry")
mode = "replay"
expect(10, 1, "first")
assert(a.write(10, 1, "second") == "saved", "callback replay")
expect(10, 2, "second")
mode = "contended"
assert(a.write(10, 2, "mine") == "conflict", "late conflict")
expect(10, 3, "rival")
for i, fault in { "lost", "empty", "wrong" } do
	mode = fault
	local previous = 2 + i
	local calls = writes
	assert(a.write(10, previous, fault) == "failed" and writes == calls + 1, "ambiguous confirmation")
	mode = ""
	assert(b.write(10, previous, "overwrite") == "conflict", "stale retry")
	expect(10, previous + 1, fault)
end
mode = "corrupt-replay"
assert(a.write(10, 6, "mine") == "failed" and records[keys[10]] == false, "invalid replay")
mode = ""
for _, bad in {
	false, 0, {}, "camp", { owner = 11, revision = 1, code = "private" },
	{ owner = 10, revision = 0, code = "camp" }, { owner = 10, revision = 1.5, code = "camp" },
	{ owner = 10, revision = 1, code = "" }, { owner = 10, revision = 1, code = full .. "x" },
} do
	records[keys[10]] = bad
	expect(10, nil, nil)
	assert(a.write(10, 1, "mine") == "failed" and records[keys[10]] == bad, "corrupt overwrite")
end
expect(11, 1, full)
print("PASS private archives, stale and repeated writes, corrupt records, offline and lost acknowledgments")
