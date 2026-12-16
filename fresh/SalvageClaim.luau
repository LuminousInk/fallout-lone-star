-- The server owns one cooldown per crate, shared across the crew.
return function(box, grant, amount, seconds, onCycle)
	local cooling = false
	local function present(key)
		return key:IsDescendantOf(box) and box:IsDescendantOf(workspace)
	end
	return function(_, key)
		if cooling or not key.Enabled or not present(key) then
			return
		end
		cooling = true
		key.Enabled = false
		task.delay(seconds, function()
			cooling = false
			if present(key) then
				key.Enabled = true
				if onCycle then
					onCycle(false)
				end
			end
		end)
		grant(amount)
		if onCycle then
			onCycle(true)
		end
	end
end
