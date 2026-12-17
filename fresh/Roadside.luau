-- Shared co-op cache on the north shoulder of the I-20 to Perdido road.
local Roadside = { name = "Dead Letter Exchange", x = 2752, z = 1242 }
Roadside.cx = math.floor(Roadside.x / 128)
Roadside.cz = math.floor(Roadside.z / 128)

-- Keep every footprint inside one prebuilt tile, including the shop footing.
local scene = {
	{ "Stop", -23, -3, 7, 1, "solid" },
	{ "Bin", -37, -1, 17, 0.48, "solid" },
	{ "Van", -18, 18, 67, 1, "solid" },
	{ "Drum", -9, 12, 0, 1 },
	{ "Drum", -6, 11, 0, 1 },
	{ "Shop", 12, -7, 7, 1, "building" },
	{ "Lamp", 3, 8, 16, 0.78, "upright" },
	{ "Fence", 26, -11, -84, 1, "solid" },
	{ "Fence", 29, -4, -51, 1, "solid" },
	{ "Snag", 34, 4, 28, 1.4 },
	{ "Sign", 39, 18, 72, 1.35, "upright" },
	{ "Pole", -52, 17, 9, 0.86, "upright" },
	{ "Crate", 21, 7, 19, 0.9, "solid" },
	{ "Crate", 26, 10, -12, 0.72, "solid" },
	{ "Brush", -35, 8, 49, 2 },
	{ "Brush", -33, 10, 16, 1.3 },
	{ "Brush", 24, -4, 102, 1.8 },
	{ "Brush", 26, -6, 24, 1.3 },
	{ "Brush", 31, 5, 54, 2 },
}

function Roadside.install(root, g, prompt, grant)
	local zone = Instance.new("Folder")
	zone.Name = Roadside.name
	zone.Parent = root
	local function put(key, dx, dz, yaw, scale, mode)
		return g.put(zone, key, Roadside.x + dx, Roadside.z + dz, yaw, scale, mode)
	end
	for _, entry in scene do
		put(table.unpack(entry))
	end
	local bench = put("Bench", -24, 4, 7, 1, "solid")
	local bag = put("Crate", -6, 21, 28, 0.78, "solid")
	local box = put("Meter", 13, 7, 7, 1.3, "solid")

	-- The common server prompt checks character health, range and Enabled before
	-- dispatch. Recheck phase here so overlapping party triggers cannot pay twice.
	local label = Instance.new("TextLabel")
	local hints = {
		wreck = "Find the key beside the cargo van",
		unlocked = "Box now 6 scrap • West bench 8\nReach box in 12s or get 3",
		rush = "East to box in 12s for 8 • late 3",
		late = "Time up • collect 3 at the box",
		empty = "Cleared • next delivery pending",
	}
	local phase = "wreck"
	local bagKey, boxKey, benchKey
	local deadline
	local function show(nextPhase)
		phase = nextPhase
		zone:SetAttribute("Stage", phase)
		bagKey.Enabled = phase == "wreck"
		benchKey.Enabled = phase == "unlocked" and not deadline
		boxKey.Enabled = phase == "unlocked" or phase == "rush" or phase == "late"
		if boxKey.Enabled then
			local amount = if phase == "rush" then 8 elseif phase == "late" then 3 else 6
			boxKey.ActionText = "Unlock • " .. amount .. " scrap"
		end
		local hint = if phase == "unlocked" and deadline then "Key found • open the lockbox" else hints[phase]
		label.Text = Roadside.name .. "\n" .. hint
	end
	bagKey = prompt(bag, "Cargo van • lost dispatch", "Take lockbox key", function()
		if phase == "wreck" then
			show("unlocked")
		end
	end)
	-- Taking the direct route preserves the normal payout. The bench stakes
	-- part of that same delivery on a timed run shared by the whole crew.
	benchKey = prompt(bench, "12s to box • late 3", "Sort for 8 scrap", function()
		if phase ~= "unlocked" or deadline then
			return
		end
		-- The priority sack is available once per server. Ordinary deliveries resume.
		deadline = os.clock() + 12
		show("rush")
		task.delay(12, function()
			if phase == "rush" and zone.Parent and boxKey.Parent then
				show("late")
			end
		end)
	end)
	benchKey.HoldDuration = 1
	boxKey = prompt(box, Roadside.name, "Unlock • 6 scrap", function()
		if phase ~= "unlocked" and phase ~= "rush" and phase ~= "late" then
			return
		end
		-- A delayed timer cannot extend the bonus. Consume the shared cache
		-- before grant so a second player cannot claim the other outcome.
		local amount = if phase == "unlocked" then 6 elseif os.clock() < deadline then 8 else 3
		show("empty")
		grant(amount)
		task.delay(75, function()
			if zone.Parent and bagKey.Parent and boxKey.Parent then
				show("wreck")
			end
		end)
	end)
	bagKey.HoldDuration = 0.65
	boxKey.HoldDuration = 0.85
	show("wreck")

	local sign = Instance.new("BillboardGui")
	sign.Name = "Dispatch"
	sign.Size = UDim2.fromOffset(260, 62)
	sign.StudsOffsetWorldSpace = Vector3.new(0, 8, 0)
	sign.MaxDistance = 155
	sign.Parent = boxKey.Parent
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(39, 35, 29)
	label.BackgroundTransparency = 0.18
	label.TextColor3 = Color3.fromRGB(250, 222, 158)
	label.Font = Enum.Font.GothamMedium
	label.TextSize = 14
	label.Parent = sign
end
return Roadside
