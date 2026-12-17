-- Extract only the supplied catalog, plot, UI and reviewed dependencies.
local fs, rb = require("@lune/fs"), require("@lune/roblox")
local luau = require("@lune/luau")
local file = "build/supplied/98083575356220.rbxm"
local payload = rb.deserializeModel(fs.readFile(file))[1].Fallout4CampBuildPackage.Payload
local server = payload:FindFirstChild("ServerScriptService")
local kit = payload:FindFirstChild("ReplicatedStorage").CampBuild
local plot = payload:FindFirstChild("Workspace").Plots.Plot1
local client = payload.StarterPlayerScripts.CampBuildClient
local bank = rb.Instance.new("Folder")
bank.Name = "WorkshopPayload"
assert(#kit.Catalog:GetChildren() == 77 and plot.Base.Size.X == 64)
for _, folder in {plot, kit.Catalog} do
	for _, v in folder:GetDescendants() do
		assert(not v:IsA("LuaSourceContainer"))
		if v:IsA("BasePart") then
			v.Anchored = true
			v.CanTouch = false
		end
	end
end
local function patch(s, before, after)
	local a,b = string.find(s,before,1,true)
	assert(a, before)
	return s:sub(1,a-1)..after..s:sub(b+1)
end
local function block(s, first, last)
	local a = assert(s:find(first,1,true))
	local b = assert(s:find(last,a+1,true))
	return s:sub(a,b-1)
end
local source = server.CampBuildService.Source
local logic = rb.Instance.new("ModuleScript")
logic.Name = "Placement"
logic.Source = [[return function(kit, sessions, limits)
local Http = game:GetService("HttpService")
local G = require(kit.Geometry)
]] .. block(source,"local function spawnBuild","local function joined") ..
	block(source,"local function finite","request.OnServerInvoke") ..
	"return spawnBuild, publish, handle end"
logic.Source = patch(logic.Source, "candidate.Parent=workspace", "-- Validate before replication.")
local ui = client.Source
ui = patch(ui, 'local G=require(kit.Geometry)', [[kit:WaitForChild("Request")
local G=require(kit:WaitForChild("Geometry"))]])
ui = patch(ui, 'local S=require(kit.Settings)', 'local S=require(kit:WaitForChild("Settings"))')
ui = patch(ui, 'local plot', 'local plots=workspace:WaitForChild("Plots")\nlocal plot')
ui = patch(ui, 'workspace.Plots:FindFirstChild(name)', 'plots:FindFirstChild(name)')
ui = patch(ui, 'enabled=on panel.Visible', [[if on and (not plot or not gui.Enabled) then return end
 player:SetAttribute("WorkshopOpen",on)
 enabled=on panel.Visible]])
ui = patch(ui, 'UDim2.new(0,16,0,14)', 'UDim2.new(1,-202,0.5,-84)')
ui = patch(ui, 'player:SetAttribute("WorkshopOpen",on)', [[player:SetAttribute("WorkshopOpen",on)
 if on and player.Character then
  local h=player.Character:FindFirstChildOfClass("Humanoid")
  if h then h:UnequipTools() end
 end]])
ui = patch(ui, 'enabled=on panel.Visible', [[catalogToggle.Visible=on
 lowerButton.Visible=on
 raiseButton.Visible=on
 resetHeightButton.Visible=on
 status.Visible=on and workspace.CurrentCamera.ViewportSize.X>950
 enabled=on panel.Visible]])
ui = patch(ui, 'status.Visible=width>950','status.Visible=enabled and width>950')
client.Source = ui .. [[

setEnabled(false)
local pass=button(gui,"PASS BUILD TO NEXT",UDim2.new(1,-202,0.5,-42),UDim2.fromOffset(180,34),function()
 if not busy then invoke("Pass",{}) end
end)
local function sync()
 updateBudget()
 local allowed = plot and player:GetAttribute("WorkshopBuilder")==true
 if not allowed then setEnabled(false) end
 gui.Enabled = allowed == true
 pass.Visible = #Players:GetPlayers()>1
end
for _,key in {"WorkshopBuilder","PlotName"} do player:GetAttributeChangedSignal(key):Connect(sync) end
plots.ChildAdded:Connect(sync)
Players.PlayerAdded:Connect(sync)
Players.PlayerRemoving:Connect(function() task.defer(sync) end)
sync()
]]
client.Disabled = false
client.Parent = kit
for _, item in {kit, plot, server.ProfileStore, logic} do item.Parent = bank end
for _, v in bank:GetDescendants() do
	if v:IsA("LuaSourceContainer") then
		assert(v==client or v==logic or v==kit.Settings or v==kit.Geometry or v==bank.ProfileStore)
		luau.compile(v.Source)
	end
end
fs.writeFile("kit/WorkshopPayload.rbxm",rb.serializeModel({bank}))
print("Workshop packaged",#kit.Catalog:GetChildren(), "templates, one co-op plot")
