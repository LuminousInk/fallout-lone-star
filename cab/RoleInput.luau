-- Which presses reach the ability. Pure, so the rules are tested without a
-- client: no trade, a seat, a focused text box or the pump's Gate watch prompt
-- on L1 all leave the press for someone else.
local Input = {}
Input.roles = { Scout = true, Guard = true, Mechanic = true }

-- ctx: role, onFoot, typing, key ("Q" or "ButtonL1"), watching (L1 prompt shown),
-- over (the yard has fallen). Returns "use" or "pass".
function Input.decide(ctx)
	if ctx.over or not Input.roles[ctx.role or ""] or not ctx.onFoot or ctx.typing then
		return "pass"
	end
	if ctx.key == "ButtonL1" and ctx.watching then
		return "pass"
	end
	if ctx.key ~= "Q" and ctx.key ~= "ButtonL1" then
		return "pass"
	end
	return "use"
end

-- The touch button only shows to touch or gamepad users who can use it.
function Input.showButton(role, onFoot, touch, gamepad, over)
	return not over and Input.roles[role or ""] == true and onFoot and (touch or gamepad)
end

return Input
