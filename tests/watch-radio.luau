local rb, fs, luau = require("@lune/roblox"), require("@lune/fs"), require("@lune/luau")
local lines = require("../cab/WatchLines")
local pacts = require("../fresh/Pacts")
local env = table.clone(rb)
for i = 1, 7 do
	for _, kind in { "idle", "loss", "trip" } do
		local pair = lines[i][kind]
		assert(#pair == 2, "missing exchange")
		if kind == "trip" then
			local _, mentions = (pair[1] .. pair[2]):gsub("{driver}", "")
			assert(mentions == 1, "driver name missing or repeated")
		end
		for _, message in pair do
			assert(utf8.len(message) > 0 and utf8.len(message) <= 64, "caption length")
		end
	end
end
local function signal()
	local s = {}
	function s:Connect(fn)
		assert(not s.fire, "double subscription")
		s.fire = fn
		return {
			Disconnect = function()
				s.fire = nil
			end,
		}
	end
	s.Once = s.Connect
	return s
end
local pulse, added, removed, stop = signal(), signal(), signal(), signal()
local point = rb.Vector3.new(640, 360, 1)
local now, visible = 100, true
local pivot = { Position = rb.Vector3.zero }
local human = { Health = 100 }
local player = {
	Character = {
		FindFirstChild = function()
			return pivot
		end,
		FindFirstChildOfClass = function()
			return human
		end,
	},
}
local ledger = {
	active = 0,
	GetAttribute = function(self, k)
		return self[k]
	end,
}
local obstructed = false
env.RaycastParams = {
	new = function()
		return {}
	end,
}
env.workspace = {
	Raycast = function(_, _, direction, params)
		assert(params.FilterDescendantsInstances[1] == player.Character and params.RespectCanCollide, "sight filters")
		return if obstructed == true or (obstructed == "low" and direction.Y == 0) then {} else nil
	end,
	GetServerTimeNow = function()
		return now
	end,
	CurrentCamera = {
		ViewportSize = rb.Vector2.new(1280, 720),
		CFrame = rb.CFrame.identity,
		WorldToViewportPoint = function()
			return point, visible
		end,
	},
}
local function guard(i, x)
	return {
		WatchFaction = i,
		WatchName = pacts.list[i].name,
		UpperTorso = { Position = rb.Vector3.new(x, 0, 0) },
		GetAttribute = function(self, k)
			return self[k]
		end,
		FindFirstChild = function(self, k)
			return self[k]
		end,
		IsDescendantOf = function(_, world)
			return world == env.workspace
		end,
	}
end
local a, b = guard(1, 5), guard(4, 17)
local services = {
	Players = { LocalPlayer = player },
	RunService = { Heartbeat = pulse },
	ReplicatedStorage = {
		WaitForChild = function(_, name)
			assert(name == "CampLedger", "ledger")
			return ledger
		end,
	},
	CollectionService = {
		GetTagged = function(_, tag)
			assert(tag == "AlliedWatch", "tag")
			return { a, b }
		end,
		GetInstanceAddedSignal = function()
			return added
		end,
		GetInstanceRemovedSignal = function()
			return removed
		end,
	},
}
env.game = {
	GetService = function(_, k)
		return services[k]
	end,
}
env.require = function(m)
	return m
end
local board, shows = nil, 0
local function caption(model)
	assert(not board, "overlapping exchange")
	board = {
		model = model,
		show = function(self, name, text)
			shows += 1
			self.name, self.text = name, text
		end,
		destroy = function()
			board = nil
		end,
	}
	return board
end
env.script = { Parent = { WatchLines = lines, WatchCaption = caption }, Destroying = stop }
luau.load(fs.readFile("cab/WatchRadio.client.luau"), { environment = env })()
local function step(dt)
	now += dt
	pulse.fire(dt)
end
visible = false
step(1)
assert(not board, "offscreen cue consumed")
visible = true
point = rb.Vector3.new(80, 320, 1)
step(1)
assert(not board, "clipped caption consumed")
point = rb.Vector3.new(640, 320, 1)
obstructed = true
step(1)
assert(not board, "exchange consumed behind closed wall")
obstructed = "low"
step(1)
assert(not board, "caption visible above barrier but guard hidden")
obstructed = false
step(1)
assert(board.model == a and board.name == a.WatchName and board.text == lines[1].idle[1], "nearest guard")
obstructed = true
step(2)
assert(not board, "walked behind wall")
obstructed = false
step(12)
assert(board and board.text == lines[1].idle[1], "interrupted exchange spent")
step(4)
assert(board.name == "Strawn radio" and board.text == lines[1].idle[2], "dispatcher")
step(4)
assert(not board, "expired exchange")
removed.fire(a)
added.fire(a)
step(15)
assert(shows == 3, "replayed on stream")
ledger.eta = 95
step(1)
assert(not board, "named an absent driver without a moving caravan")
ledger.caravan, ledger.crewDrivers = pivot.Position, "Imani, Marisol"
step(1)
assert(board and board.text == lines[1].trip[1], "missed crew departure")
step(4)
assert(board.text:find("Imani") and not board.text:find("Marisol"), "wrong lead driver")
ledger.caravan = nil
step(1)
assert(not board, "caption survived a returned shipment")
ledger.caravan = pivot.Position
step(15)
assert(not board, "repeated driver after restore")
ledger.crewDrivers = "Marisol"
step(1)
assert(board and board.text == lines[1].trip[1], "replacement driver ignored")
step(4)
assert(board.text:find("Marisol"), "previous driver retained")
ledger.eta, ledger.caravan = 0, nil
step(10)
ledger.active = 3
ledger.watchLossAt = now
step(1)
assert(not board, "talk during combat")
ledger.active = 0
step(1)
assert(board.text == lines[1].loss[1], "missed overrun")
step(4)
assert(board.text == lines[1].loss[2], "loss reply")
removed.fire(a)
assert(not board, "caption survived unload")
added.fire(a)
step(15)
assert(not board, "loss replayed")
pivot.Position = b.UpperTorso.Position
step(1)
assert(board.model == b and board.text == lines[4].loss[1], "wrong crew response")
ledger.watchLossAt = nil
step(1)
assert(not board, "restore retained loss")
ledger.watchLossAt = now - 80
human.Health = 0
step(14)
assert(not board, "dead listener")
human.Health = 100
step(1)
assert(board.text == lines[4].idle[1], "expired loss")
removed.fire(a)
removed.fire(b)
assert(not pulse.fire and not board, "last guard cleanup")
added.fire(a)
ledger.watchLossAt = now
step(15)
assert(board and board.text == lines[1].loss[1], "second overrun missing")
stop.fire()
assert(not board and not added.fire and not removed.fire and not pulse.fire, "cleanup")
print("PASS seven crews, range, idle and overrun exchange, restore, repeat suppression, streaming cleanup")
