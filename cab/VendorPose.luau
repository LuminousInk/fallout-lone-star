local reachDuration = 2.4
local maxTurn = math.rad(55)

return function(state, post, stock, playerPosition, now)
	-- The initial stock snapshot is not a sale. Ignore missing attributes
	-- while the streamed counter arrives.
	if stock ~= nil then
		if state.stock ~= nil and stock ~= state.stock then
			state.reach = now
		end
		state.stock = stock
	end
	local reaching = state.reach ~= nil and now - state.reach < reachDuration
	local target = 0
	if playerPosition and not reaching then
		local offset = post:PointToObjectSpace(playerPosition)
		if offset.Z < 0 and offset.Magnitude <= 18 and offset.X ^ 2 + offset.Z ^ 2 >= 1 then
			target = math.clamp(math.atan2(-offset.X, -offset.Z), -maxTurn, maxTurn)
		end
	end
	local dt = math.clamp(now - (state.last or now), 0, 0.15)
	state.last = now
	local yaw = state.yaw or 0
	state.yaw = yaw + (target - yaw) * (1 - math.exp(-5 * dt))
	-- The mesh faces +Z. Turn about the feet and face the counter while speaking.
	local pose = post * CFrame.Angles(0, math.pi + state.yaw, 0)
	if reaching then
		return pose, 3, now - state.reach
	end
	state.idle = if state.reach then state.reach + reachDuration else state.idle or now
	state.reach = nil
	return pose, 1, now - state.idle
end
