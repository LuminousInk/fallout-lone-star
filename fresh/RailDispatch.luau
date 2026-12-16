-- A seat weld can appear while the destination streams. Check again before moving.
local pending = {}
local function eligible(player, char, from)
	if not char or player.Character ~= char or not player.Parent then
		return false
	end
	local h = char:FindFirstChildOfClass("Humanoid")
	return h and h.Health > 0 and not h.Sit and not h.SeatPart and (char:GetPivot().Position - from).Magnitude <= 14
end
return function(player, from, arrival)
	local char = player.Character
	if pending[player] or not eligible(player, char, from) then
		return
	end
	pending[player] = true
	local ok = pcall(function()
		player:RequestStreamAroundAsync(arrival, 5)
	end)
	pending[player] = nil
	if ok and eligible(player, char, from) then
		char:PivotTo(CFrame.new(arrival))
	end
end
