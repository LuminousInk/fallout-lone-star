-- Asphalt Comanches trade out of a stalled highway shelter under the east deck.
local Market = { name = "Last Exit Market" }

function Market.install(root, g, site, prompt, grant, trade, commerce, survey)
	local zone = Instance.new("Folder")
	zone.Name = Market.name
	zone.Parent = root
	local function put(id, x, z, yaw, scale, mode)
		return g.put(zone, id, site.x + x, site.z + z, yaw, scale, mode)
	end

	put("Shop", 35, 81, 180, 0.84, "building")
	put("Stop", 63, 85, 180, 0.88, "solid")
	put("Bench", 66, 79, 180, 0.94, "solid")
	put("Drum", 54, 79, 0, 0.92, "solid")
	put("Drum", 57, 78, 4, 0.9)
	put("Drum", 54, 75, 0, 1)
	put("Crate", 45, 86, 12, 0.87, "solid")
	put("Crate", 46, 81, -8, 1, "solid")
	put("Fence", 26, 66, 86, 1, "solid")
	put("Fence", 32, 56, 2, 1, "solid")
	put("Bin", 72, 73, 10, 0.49, "solid")
	put("Brush", 29, 60, 32, 1.85)
	put("Brush", 27, 58, 12, 1.4)
	put("Sign", 40, 56, 177, 1.15, "upright")
	local wreck = put("Taxi", 65, 63, 73, 1, "solid")
	local board = put("Sign", 52, 56, 177, 1.55, "upright")
	local trader = put("Scrapper", 36, 69, 0, 1, "upright")

	local post = board:FindFirstChildWhichIsA("BasePart")
	local display = Instance.new("BillboardGui")
	display.Name = "LastExit"
	display.Size = UDim2.fromOffset(260, 55)
	display.StudsOffsetWorldSpace = Vector3.new(0, 8, 0)
	display.MaxDistance = 156
	display.Parent = post
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 0.1
	label.BackgroundColor3 = Color3.fromRGB(42, 32, 27)
	label.Font = Enum.Font.GothamMedium
	label.TextSize = 14
	label.Parent = display
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 189, 102)
	light.Range = 22
	light.Brightness = 1.8
	light.Enabled = false
	light.Parent = post

	-- Common server prompt enforces range, health and Enabled. Stages belong
	-- to the party, never to a player who could disconnect with the relay.
	local phase = "wreck"
	local salvage, repair, shop
	local plan, hint
	local plans = {
		[0] = "Choose a route at Strawn ledger / Allies",
		[1] = "Freight lane / Auto caravans +20% speed",
		[2] = "Race circuit / Player vehicles +10% speed",
	}
	local function announce(message)
		hint = message
		local choice = if phase == "open" then plans[plan] else nil
		display.Size = if choice then UDim2.fromOffset(316, 66) else UDim2.fromOffset(260, 55)
		label.Text = Market.name .. "\n" .. hint .. (if choice then "\n" .. choice else "")
	end
	local function stage(nextPhase, message)
		phase = nextPhase
		zone:SetAttribute("Stage", phase)
		salvage.Enabled = phase == "wreck"
		repair.Enabled = phase == "relay"
		shop.Enabled = phase == "open"
		if survey then
			local target = if salvage.Enabled then salvage.Parent elseif repair.Enabled then repair.Parent else nil
			local relay = if repair.Enabled then "Fit relay" else nil
			survey:SetAttribute("Job_loop", if target then target.CFrame.Position else nil)
			survey:SetAttribute("JobHint_loop", if salvage.Enabled then "Stranded taxi" else relay)
			survey:SetAttribute("InProgress_loop", relay)
		end
		light.Enabled = shop.Enabled
		label.TextColor3 = if shop.Enabled then Color3.fromRGB(175, 246, 193) else Color3.fromRGB(255, 207, 132)
		announce(message)
	end
	-- Restores can arrive after a trade. Reopening the shop would cancel its cooldown.
	local function apply(progress)
		if progress == 2 and phase == "wreck" then
			stage("relay", "Fit the relay to the market sign")
		elseif progress == 3 and phase ~= "open" then
			stage("open", "Open for camp repairs")
		end
	end
	salvage = prompt(wreck, "Stranded taxi", "Pull sign relay", function()
		if phase == "wreck" then
			apply(2)
			if commerce then
				commerce.beginJob("loop")
			end
		end
	end, 12)
	repair = prompt(board, "Dark sign", "Fit relay for 2 scrap", function()
		if phase ~= "relay" then
			return
		end
		apply(3)
		grant(2)
	end)
	shop = prompt(trader, "Camp repairs", "4 scrap for 18 hull", function()
		if not shop.Enabled or phase ~= "open" then
			return
		end
		shop.Enabled = false
		local success = trade(4, 18)
		announce(if success then "Repair crew dispatched" else "Check camp damage and scrap")
		task.delay(2, function()
			if not zone.Parent then
				return
			end
			announce("Open for camp repairs")
			shop.Enabled = true
		end)
	end)
	salvage.HoldDuration = 0.78
	repair.HoldDuration = 1.05
	shop.HoldDuration = 0.7
	stage("wreck", "Power out. Salvage the taxi relay")
	if commerce then
		commerce.bindJob("loop", apply)
		if commerce.bindLoop then
			commerce.bindLoop(function(value)
				if not zone.Parent or not plans[value] or plan == value then
					return
				end
				plan = value
				zone:SetAttribute("LoopPlan", plan)
				-- Relabel only. A restored route cannot unlock a pending repair.
				announce(hint)
			end)
		end
	end
end
return Market
