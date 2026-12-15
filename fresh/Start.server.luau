local services=script.Parent.Parent
local Players=game:GetService("Players")
Players.CharacterAutoLoads=false
local terrain=require(services.world.TerrainBuilder)
local kit=require(services.world.ArchKit)
local scatter=require(services.world.ClutterScatter)
local slots=require(script.Parent.Slots)(require(services.Bible))
local cfg=require(script.Parent.Plan)(slots)
local root=Instance.new("Folder")
root.Name="Strawn"
root.Parent=workspace
terrain.ConfigureAtmosphereAndPalette()
local built={}
local function tile(x,z)
 if x < -64 or x >=64 or z < -64 or z>=64 then return end
 local key=(x+64)*128+z
 if built[key] then return end
 built[key]=true
 local c=table.clone(cfg)
 c.minChunkX,c.maxChunkX,c.minChunkZ,c.maxChunkZ=x,x,z,z
 terrain.BuildRegion(c)
 scatter.RunScatterPass(root,{seed=c.seed+key,minX=x*128+12,maxX=x*128+116,minZ=z*128+12,maxZ=z*128+116,roads={},pads=c.pads},5)
end
local function around(x,z,r)
 local a,b=math.floor(x/128),math.floor(z/128)
 for i=-r,r do
  for j=-r,r do
   if math.max(math.abs(i),math.abs(j))==r then tile(a+i,b+j) end
  end
 end
end
local home,oil=slots[1],slots[5]
for _,site in {home,oil} do
 for r=0,1 do around(site.x,site.z,r) end
end
workspace.Terrain:FillBlock(CFrame.new(0,-2,0),Vector3.new(44,4,44),Enum.Material.Air)
local station=kit.BuildRoundhouseDistrict(root,CFrame.new(home.x,0,home.z),0,false)
station.hub:SetAttribute("RegionKey",home.key)
kit.BuildPerdidoRefineryRuins(root,CFrame.new(oil.x,0,oil.z)):SetAttribute("RegionKey",oil.key)
local spawnPoint=Instance.new("SpawnLocation")
spawnPoint.Anchored=true
spawnPoint.Neutral=true
spawnPoint.Size=Vector3.new(8,1,8)
spawnPoint.Position=Vector3.new(19,0.5,22)
spawnPoint.Transparency=1
spawnPoint.Duration=0
spawnPoint.Parent=root
local function travel(from,to)
 local post=Instance.new("Part")
 post.Name="Dispatch"
 post.Anchored=true
 post.Material=Enum.Material.CorrodedMetal
 post.Color=Color3.fromRGB(195,130,50)
 post.Size=Vector3.new(2,6,2)
 post.Position=from
 post.Parent=root
 local ticket=Instance.new("ProximityPrompt")
 ticket.ObjectText="Rail dispatch"
 ticket.ActionText="Ride to "..to.name
 ticket.HoldDuration=0.45
 ticket.Parent=post
 ticket.Triggered:Connect(function(player)
  local char=player.Character
  if not char or (char:GetPivot().Position-from).Magnitude>14 then return end
  local arrival=if to==oil then Vector3.new(oil.x,5,oil.z+48) else spawnPoint.Position+Vector3.yAxis*4
  player:RequestStreamAroundAsync(arrival,5)
  if player.Character==char then char:PivotTo(CFrame.new(arrival)) end
 end)
end
travel(Vector3.new(25,3,22),oil)
travel(Vector3.new(oil.x+6,3,oil.z+48),home)
local function join(player)
 player.CharacterAdded:Connect(function(char)
  char:WaitForChild("Humanoid").Died:Once(function()
   task.wait(Players.RespawnTime)
   if player.Parent then player:LoadCharacterAsync() end
  end)
 end)
 player:LoadCharacterAsync()
end
Players.PlayerAdded:Connect(join)
for _,player in Players:GetPlayers() do task.spawn(join,player) end
-- Generate near ground before distant scenery. Only one writer owns the tile cache.
while true do
 local started=os.clock()
 for r=0,5 do
  for _,player in Players:GetPlayers() do
   local char=player.Character
   if char then
    local p=char:GetPivot().Position
    around(p.X,p.Z,r)
    if os.clock()-started>0.012 then task.wait() started=os.clock() end
   end
  end
 end
 task.wait(0.4)
end

