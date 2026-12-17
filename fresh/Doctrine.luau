-- Ongoing founding-group doctrine. One table of numbers and one per-server
-- tracker. Pure Luau so the rules can be tested without a place file. The
-- founding grant and the flat speed or health bonus stay in Founders.
local Doctrine = {}
Doctrine.groups = {
	Settlers = {
		hands = 1,
		mend = 6,
		copy = "Extra hands on the benches; yard mends 6% hull every dawn.",
	},
	Raiders = {
		streak = 3,
		jobs = 0.2,
		copy = "Strip what falls. Bonus salvage on wave streaks and field jobs.",
	},
	Pilgrims = {
		firstBreach = 0.5,
		patch = 20,
		copy = "Steady at the wire. First breach blunted; crew patched after watch.",
	},
	Traders = {
		price = 0.2,
		repairEvery = 2,
		copy = "Better paper at every dock. +20% freight and counter margins.",
	},
	Soldiers = {
		gate = 0.25,
		warning = 4,
		copy = "Hardened firing lines. Gates soak heavier hits; early lane warnings.",
	},
}
Doctrine.order = { "Settlers", "Raiders", "Pilgrims", "Traders", "Soldiers" }

-- Numeric modifier, zero for an unknown group or key so callers never branch.
function Doctrine.modifier(group, key)
	local row = Doctrine.groups[group]
	local value = row and row[key]
	return if type(value) == "number" then value else 0
end

-- Adjustments folded into Pacts.effects. Absent group means no change.
function Doctrine.effects(group)
	return { hands = Doctrine.modifier(group, "hands"), price = Doctrine.modifier(group, "price") }
end

function Doctrine.copy(group)
	local row = Doctrine.groups[group]
	return if row then row.copy else ""
end

-- Mutable counters. Each camp keeps one tracker and the group comes from a
-- callback, so a late charter changes behavior on the next call.
function Doctrine.tracker(getGroup)
	local kills, repairs, breached = 0, 0, false
	local self = {}
	local function mod(key)
		return Doctrine.modifier(getGroup(), key)
	end
	function self.waveStart()
		breached = false
	end
	-- Raiders: every third siege kill pays one extra scrap.
	function self.kill()
		local every = mod("streak")
		if every <= 0 then
			return 0
		end
		kills += 1
		if kills % every == 0 then
			return 1
		end
		return 0
	end
	-- Pilgrims: the first breach each wave lands at half hull loss, rounded up.
	function self.breach(hit)
		local share = mod("firstBreach")
		if share <= 0 or breached or hit <= 0 then
			return hit
		end
		breached = true
		return math.max(1, math.ceil(hit * share))
	end
	-- Soldiers: standing gates soak a quarter more. Returns the new protection.
	function self.protection(base)
		return base + math.floor(base * mod("gate") + 0.5)
	end
	function self.warning()
		return mod("warning")
	end
	-- Raiders: field jobs pay a fifth more, rounded to the nearest scrap.
	function self.job(amount)
		return amount + math.floor(amount * mod("jobs") + 0.5)
	end
	-- Traders: every second market repair costs one scrap less (minimum one).
	-- Quote first, then call repaired() only after the purchase went through.
	function self.repair(cost)
		local every = mod("repairEvery")
		if every > 0 and cost > 1 and (repairs + 1) % every == 0 then
			return cost - 1
		end
		return cost
	end
	function self.repaired()
		if mod("repairEvery") > 0 then
			repairs += 1
		end
	end
	-- Settlers mend hull each cleared wave. Pilgrims patch defenders.
	function self.cleared(hull)
		local mend = mod("mend")
		return math.min(100, hull + mend), mend, mod("patch")
	end
	return self
end

return Doctrine
