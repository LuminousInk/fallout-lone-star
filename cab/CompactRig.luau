-- Freeze topology after import. Existing animation still writes positions.
-- A copy may yield, run out of memory or change vertex order. In those
-- cases the caller keeps ownership of the original, including on unload.
return function(assets, source, ids, base)
	local copy
	local ok, mapped = pcall(function()
		copy = assets:CreateEditableMeshAsync(Content.fromObject(source), { FixedSize = true })
		if not copy then
			return nil
		end
		local order = copy:GetVertices()
		local count = #ids + (if base == 0 then 1 else 0)
		if #order ~= count then
			return nil
		end
		local result = table.create(count)
		for i, id in order do
			local slot = i - 1 + base
			if (copy:GetPosition(id) - source:GetPosition(ids[slot])).Magnitude > 0.0001 then
				return nil
			end
			result[slot] = id
		end
		return result
	end)
	if ok and mapped then
		return copy, mapped
	end
	if copy then
		copy:Destroy()
	end
	return nil
end
