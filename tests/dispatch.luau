local rb = require("@lune/roblox")
local dispatch = require("@lune/luau").load(
	require("@lune/fs").readFile("fresh/RailDispatch.luau"),
	{ environment = table.clone(rb) }
)()
local origin, destination = rb.Vector3.zero, rb.Vector3.new(4000, 50, 800)
local moves = 0
local char = {}
function char:FindFirstChildOfClass()
	return self
end
function char:GetPivot()
	return rb.CFrame.new(self.pos)
end
function char:PivotTo(cf)
	assert(cf.Position == destination, "wrong station")
	moves += 1
end
local player = { Character = char, Parent = true }
function player:RequestStreamAroundAsync()
	self.change()
end
for _, change in
	{
		function()
			char.Sit = true
		end,
		function()
			char.SeatPart = {}
		end,
		function()
			char.Health = 0
		end,
		function()
			char.pos = destination
		end,
		function()
			player.Character = {}
		end,
		function()
			player.Parent = nil
		end,
		function()
			error("stream failed")
		end,
		function()
			dispatch(player, origin, destination)
		end,
	}
do
	char.Health, char.pos, char.Sit, char.SeatPart = 100, origin, false, nil
	player.Character, player.Parent, player.change = char, true, change
	dispatch(player, origin, destination)
end
assert(moves == 1, "unsafe transfer or duplicate")
print("PASS dispatch rechecks life, seat, station range, character, disconnect, streaming errors and reentry")
