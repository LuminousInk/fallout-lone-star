-- One shared lot. The founding player owns the save even if the tools change hands.
local Players = game:GetService("Players")
local storage = game:GetService("ServerStorage")
local rules = require(script.Parent.WorkshopRules)
local studio = game:GetService("RunService"):IsStudio()

local function survey(ground, home)
	local best, score
	for radius = 120, 360, 40 do
		for _, deg in { 45, 135, 225, 315, 65, 115, 245, 295 } do
			local x = home.x + radius * math.cos(math.rad(deg))
			local z = home.z + radius * math.sin(math.rad(deg))
			local lo, hi = math.huge, -math.huge
			for dx = -32, 32, 8 do
				for dz = -32, 32, 8 do
					local pos = ground.sample(x+dx,z+dz)
					if not pos then hi = math.huge break end
					lo, hi = math.min(lo,pos.Y), math.max(hi,pos.Y)
				end
			end
			if hi == math.huge then continue end
			local cf = CFrame.new(x,hi,z)
			local value = hi-lo + radius/80
			if score and score <= value then continue end
			local clear = true
			for _, part in workspace:GetPartBoundsInBox(cf, Vector3.new(68,24,68)) do
				if part.CanCollide then clear = false break end
			end
			if clear then best,score = cf,value end
		end
		if score and score < 6 then break end
		task.wait()
	end
	return best
end

return function(root, ground, home)
	local bank = storage:FindFirstChild("WorkshopPayload")
	if not bank then warn("Missing local WorkshopPayload") return end
	local kit, plot = bank.CampBuild, bank.Plot1
	local cf = survey(ground,home)
	if not cf then warn("No clear workshop site") return end
	plot.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	plot:PivotTo(cf * plot.Base.CFrame:ToObjectSpace(plot:GetPivot()))
	local floor = plot.Base
	floor.CanQuery = true
	local low = cf.Position.Y
	for dx=-32,32,8 do
		for dz=-32,32,8 do
			low = math.min(low, ground.required(cf.X+dx,cf.Z+dz).Y)
		end
	end
	local skirt = Instance.new("Part")
	skirt.Name = "Workshop foundation"
	skirt.Anchored, skirt.CanTouch = true, false
	local depth = cf.Y-low+1
	skirt.Size = Vector3.new(63.95,depth,63.95)
	skirt.CFrame = cf * CFrame.new(0,-depth/2-0.5,0)
	skirt.Material = Enum.Material.Concrete
	skirt.Color = Color3.fromRGB(102,92,78)
	skirt.Parent = plot
	if plot.SpawnPoint:IsA("SpawnLocation") then plot.SpawnPoint.Enabled = false end
	local plots = Instance.new("Folder")
	plots.Name = "Plots"
	plot.Parent = plots
	plots.Parent = workspace
	local marker = Instance.new("BillboardGui")
	marker.Name = "WorkshopMarker"
	marker.Size = UDim2.fromOffset(220,36)
	marker.StudsOffsetWorldSpace = Vector3.new(0,10,0)
	marker.AlwaysOnTop = true
	marker.MaxDistance = 480
	marker.Parent = floor
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1,1)
	label.BackgroundTransparency = 0.25
	label.BackgroundColor3 = Color3.fromRGB(28,32,23)
	label.TextColor3 = Color3.fromRGB(247,199,98)
	label.Text = "WORKSHOP  /  LOADING"
	label.TextSize = 14
	label.Parent = marker
	local client = kit.CampBuildClient
	client.Parent = bank
	kit.Parent = game:GetService("ReplicatedStorage")
	local settings = require(kit.Settings)
	local limits = { Count = settings.BuildLimit }
	local sessions, queue = {}, {}
	local restore, publish, handle = require(bank.Placement)(kit,sessions,limits)
	local profile, builder, session, closing
	local function permitted()
		return not closing and session and session.ready and profile:IsActive()
			and rules.open(root)
	end
	local function sync()
		local allowed = permitted() == true
		if builder then builder:SetAttribute("WorkshopBuilder",allowed) end
		local status = if root:GetAttribute("GameOver") then "CLOSED" elseif not session then "LOADING"
			elseif not allowed then "LOCKED" elseif builder then builder.DisplayName else "VACANT"
		label.Text = "WORKSHOP  /  " .. status
		for _,v in plot.Sign:GetDescendants() do
			if v:IsA("TextLabel") then v.Text=label.Text end
		end
	end
	local function assign(nextBuilder)
		if builder then
			sessions[builder] = nil
			builder:SetAttribute("WorkshopBuilder",false)
			builder:SetAttribute("PlotName",nil)
		end
		builder = nextBuilder
		plot:SetAttribute("OwnerUserId",builder and builder.UserId)
		if builder and session then
			sessions[builder] = session
			builder:SetAttribute("PlotName",plot.Name)
			builder:SetAttribute("BuildStatus",if studio then "Studio test / temporary" else "Shared camp / autosave")
			publish(builder,session)
		end
		sync()
	end
	kit.Request.OnServerInvoke = function(player, action, data)
		if not rules.authorized(player,builder,permitted()) then return {ok=false,message="Workshop closed or assigned to another builder."} end
		if action == "Pass" then
			if #queue < 2 then return {ok=false,message="No other builder available."} end
			assign(rules.successor(queue,player))
			return {ok=true,message="Tools passed."}
		end
		local ok,result = pcall(handle,player,action,data)
		if ok then return result end
		warn("Workshop request failed",result)
		return {ok=false,message="Placement failed."}
	end
	for _, key in {"GameOver","remaining"} do root:GetAttributeChangedSignal(key):Connect(sync) end
	local function join(p)
		if table.find(queue,p) or p.Parent ~= Players then return end
		table.insert(queue,p)
		if session and not builder then assign(p) end
		task.spawn(function()
			local gui=p:WaitForChild("PlayerGui",60)
			if gui and p.Parent == Players then
				local holder = Instance.new("ScreenGui")
				holder.Name = "WorkshopController"
				holder.ResetOnSpawn = false
				client:Clone().Parent = holder
				holder.Parent = gui
			end
		end)
	end
	Players.PlayerRemoving:Connect(function(p)
		local i=table.find(queue,p)
		if i then table.remove(queue,i) end
		if builder == p then assign(queue[1]) end
	end)
	Players.PlayerAdded:Connect(join)
	for _,p in Players:GetPlayers() do join(p) end
	game:BindToClose(function()
		closing=true
		if profile and profile:IsActive() then profile:EndSession() end
	end)
	local ProfileStore=require(bank.ProfileStore)
	local store=ProfileStore.New(settings.StoreName,{Version=1,Builds={}})
	if studio then store=store.Mock end
	while not closing and not root:GetAttribute("GameOver") do
		local owner=queue[1]
		if not owner then task.wait(1) continue end
		local ok,loaded=pcall(function()
			return store:StartSessionAsync("Player_"..owner.UserId,{Cancel=function()
				return closing or owner.Parent ~= Players or root:GetAttribute("GameOver") == true
			end})
		end)
		if ok and loaded then
			profile=loaded
			if closing then profile:EndSession() return end
			profile:AddUserId(owner.UserId)
			profile:Reconcile()
			plot:SetAttribute("SaveOwnerUserId",owner.UserId)
			break
		end
		label.Text="WORKSHOP / SAVE UNAVAILABLE"
		task.wait(10)
	end
	if not profile then return end
	if type(profile.Data.Builds) ~= "table" then profile:EndSession() return end
	profile.OnSessionEnd:Connect(function()
		closing=true
		assign(nil)
	end)
	for _,record in profile.Data.Builds do
		local ok,err=pcall(restore,plot,record)
		if not ok then warn("Workshop restore failed",err) end
	end
	session={profile=profile,plot=plot,last=-1,ready=true}
	assign(queue[1])
end
