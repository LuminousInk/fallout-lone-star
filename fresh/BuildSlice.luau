-- The terrain writer and the single district builder run in separate tasks.
-- Keep the builder's waits private so a district cannot pause a driver or a job.
return function(ground, pause, clock)
	local now = clock or os.clock
	local g = table.clone(ground)
	local spent = 0
	local deadline = now() + 0.004
	local function checkpoint(weight)
		local cost = weight or 1
		-- Check before starting a part or a prop. Its final transform and parenting
		-- stay together even if the preceding work exhausted the allowance.
		if spent + cost > 96 or now() >= deadline then
			pause()
			spent = 0
			deadline = now() + 0.004
		end
		spent += cost
	end
	g.checkpoint = checkpoint
	g.required = function(x, z)
		checkpoint()
		return ground.required(x, z)
	end
	g.put = function(...)
		-- Cloning a stock model includes a terrain query, fitting, tint and pivot.
		checkpoint(8)
		return ground.put(...)
	end
	local function finish()
		-- Job callbacks may retain this table after construction.
		g.checkpoint = nil
		g.required, g.put = ground.required, ground.put
	end
	return g, finish
end
