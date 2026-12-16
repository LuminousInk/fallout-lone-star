-- The server owns one cooldown per crate, shared across the crew.
return function(box, grant, amount, seconds, onCycle, keys)
	local cooling = false
	local function present(key)
		return key:IsDescendantOf(box) and box:IsDescendantOf(workspace)
	end
	return function(player, key)
		if cooling or not key.Enabled or not present(key) then
			return
		end
		cooling = true
		if grant(amount, player, key) == false then
			cooling = false
			return
		end
		local prompts = keys or { key }
		for _, prompt in prompts do
			prompt.Enabled = false
		end
		task.delay(seconds, function()
			cooling = false
			local restored = false
			for _, prompt in prompts do
				if present(prompt) then
					prompt.Enabled = true
					restored = true
				end
			end
			if restored and onCycle then
				onCycle(false)
			end
		end)
		if onCycle then
			onCycle(true, if keys then workspace:GetServerTimeNow() + seconds else nil)
		end
	end
end
