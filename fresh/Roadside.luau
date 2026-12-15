-- Shared co-op cache on the north shoulder of the I-20 to Perdido road.
local Roadside = { name = "Dead Letter Exchange", x = 2752, z = 1242 }
Roadside.cx = math.floor(Roadside.x / 128)
Roadside.cz = math.floor(Roadside.z / 128)

-- Keep every footprint inside one prebuilt tile, including the shop footing.
local scene = {
	{ "Stop", -23, -3, 7, 1, "solid" },
	{ "Bench", -24, 4, 7, 1, "solid" },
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
	{ "Pole", -42, 17, 9, 0.86, "upright" },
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
	local bag = put("Crate", -6, 21, 28, 0.78, "solid")
	local box = put("Mail", 13, 7, 7, 1.3, "solid")

	-- The common server prompt checks character health, range and Enabled before
	-- dispatch. Recheck phase here so overlapping party triggers cannot pay twice.
	local label = Instance.new("TextLabel")
	local hints = {
		wreck = "Find the key beside the mail van",
		unlocked = "Key found â€¢ open the lockbox",
		empty = "Cleared â€¢ next delivery pending",
	}
	local phase = "wreck"
	local bagKey, boxKey
	local function show(nextPhase)
		phase = nextPhase
		zone:SetAttribute("Stage", phase)
		bagKey.Enabled = phase == "wreck"
		boxKey.Enabled = phase == "unlocked"
		label.Text = Roadside.name .. "\n" .. hints[phase]
	end
	bagKey = prompt(bag, "Mail van â€¢ lost dispatch", "Take lockbox key", function()
		if phase == "wreck" then
			show("unlocked")
		end
	end)
	boxKey = prompt(box, Roadside.name, "Unlock â€¢ 6 scrap", function()
		if phase ~= "unlocked" then
			return
		end
		show("empty")
		grant(6)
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
	sign.Size = UDim2.fromOffset(255, 54)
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
