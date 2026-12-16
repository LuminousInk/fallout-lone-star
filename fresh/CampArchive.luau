-- One private checkpoint per owner. The caller validates the game codec
-- and decides who can save. No player-controlled keys or implicit retries.
local MAX_INTEGER = 9007199254740991

local function integer(n)
	return type(n) == "number" and n >= 0 and n <= MAX_INTEGER and n % 1 == 0
end

local function keyFor(userId)
	if integer(userId) and userId > 0 then
		return string.format("camp:%.0f", userId)
	end
	return nil
end

local function checkpoint(code)
	return type(code) == "string" and #code > 0 and #code <= 256 and utf8.len(code) ~= nil
end

local function revisionOf(record, owner)
	if record == nil then
		return 0
	end
	if type(record) == "table" and record.owner == owner
		and integer(record.revision) and record.revision > 0 and checkpoint(record.code)
	then
		return record.revision
	end
	return nil
end

return function(store)
	local archive = {}

	function archive.read(userId)
		local key = keyFor(userId)
		if not key then
			return nil, nil
		end
		local ok, record = pcall(function()
			return store:GetAsync(key)
		end)
		if not ok then
			return nil, nil
		end
		local revision = revisionOf(record, userId)
		return revision, if revision and revision > 0 then record.code else nil
	end

	function archive.write(userId, expectedRevision, code)
		local key = keyFor(userId)
		if not key or not integer(expectedRevision) or expectedRevision == MAX_INTEGER or not checkpoint(code) then
			return "failed"
		end
		local nextRevision = expectedRevision + 1
		local conflict, proposed = false, false
		local ok, result = pcall(function()
			return store:UpdateAsync(key, function(record)
				-- Roblox can re-run this transform against a newer record.
				-- Only the last invocation and its acknowledgment count.
				local current = revisionOf(record, userId)
				conflict = current ~= nil and current ~= expectedRevision
				proposed = current == expectedRevision
				if not proposed then
					return nil
				end
				return { owner = userId, revision = nextRevision, code = code }
			end)
		end)
		if not ok then
			return "failed"
		end
		if conflict then
			return "conflict"
		end
		if proposed and revisionOf(result, userId) == nextRevision and result.code == code then
			return "saved"
		end
		return "failed"
	end

	return archive
end
