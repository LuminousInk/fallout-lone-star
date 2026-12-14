--!nonstrict
-- One shared interface for field logistics, squad orders, map and the building catalogue.
local Shared=game:GetService("ReplicatedStorage").Shared
local C,R=require(Shared.Catalog),require(Shared.Rules)
local Studio=game:GetService("RunService"):IsStudio()
local Desk={}
local rgb=Color3.fromRGB
local ink,shade,brass,mint,paper,dust=rgb(17,27,28),rgb(30,45,45),rgb(255,191,86),rgb(141,218,191),rgb(245,237,211),rgb(170,188,179)
local function place(o,x,y,w,h)
 o.Position=UDim2.fromOffset(x,y) o.Size=UDim2.fromOffset(w,h)
 return o
end
local function rect(parent,x,y,w,h,c)
 local o=Instance.new("Frame") o.BackgroundColor3=c o.BorderSizePixel=0 o.Parent=parent
 return place(o,x,y,w,h)
end
local function label(parent,x,y,w,h,str,size,col,bold)
 local t=Instance.new("TextLabel")
 t.Font=if bold then Enum.Font.GothamBold else Enum.Font.GothamMedium
 t.BackgroundTransparency=1 t.TextSize=size t.TextColor3=col or paper
 t.TextXAlignment=Enum.TextXAlignment.Left t.Text=tostring(str) t.Parent=parent
 return place(t,x,y,w,h)
end
local function button(parent,x,y,w,h,text,handler,marked)
 local b=Instance.new("TextButton")
 b.Name=string.sub(text,1,45) b.Font=Enum.Font.GothamBold
 b.BorderSizePixel=0 b.TextSize=14 b.Text=text
 b.TextColor3=if marked then ink else paper b.BackgroundColor3=if marked then brass else shade
 b.AutoButtonColor=false b.Parent=parent
 b.MouseEnter:Connect(function() b.TextColor3=ink b.BackgroundColor3=if text=="" then rgb(53,87,81) else mint end)
 b.MouseLeave:Connect(function() b.TextColor3=if marked then ink else paper b.BackgroundColor3=if marked then brass else shade end)
 b.Activated:Connect(handler)
 return place(b,x,y,w,h)
end
local pages={"Map","Build","Town","Trade","Crew","Pacts","Skills","Fieldbook"}
function Desk.new(gui,ctx)
 local modal=Instance.new("TextButton")
 modal.Name="Operations" modal.Text="" modal.Visible=false modal.Size=UDim2.fromScale(1,1) modal.BorderSizePixel=0
 modal.AutoButtonColor=false modal.Modal=true modal.BackgroundColor3=ink modal.BackgroundTransparency=.38 modal.Parent=gui
 local root=rect(modal,0,0,940,574,ink)
 root.AnchorPoint=Vector2.new(.5,.5) root.Position=UDim2.fromScale(.5,.52)
 local scale=Instance.new("UIScale") scale.Parent=root
 local function resize() scale.Scale=math.min(1.25,(gui.AbsoluteSize.X-36)/940,(gui.AbsoluteSize.Y-58)/574) end
 gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize) resize()
 rect(root,0,0,940,4,brass)
 label(root,24,9,410,50,"★   DRYLINE   /   FIELD OFFICE",18,paper,true)
 local balance=label(root,310,12,544,46,"",15,mint,true) balance.TextXAlignment=Enum.TextXAlignment.Right
 button(root,873,15,43,35,"X",ctx.close,false)
 local bar=rect(root,20,62,900,38,ink)
 local panel=rect(root,22,112,896,437,ink)
 local api={page=nil}

 local cached=""
 local function send(act,id,mode) return function() ctx.send(act,{id=id,mode=mode}) end end
 local saveBox

 local function rail(parent,h)
  local f=Instance.new("ScrollingFrame") f.Size=UDim2.fromScale(1,1) f.CanvasSize=UDim2.fromOffset(0,h)
  f.BorderSizePixel=0 f.BackgroundTransparency=1 f.ScrollBarThickness=5 f.ScrollBarImageColor3=brass f.Parent=parent
  return f
 end
 local function card(host,y,title,body,cmd,cb,mark)
  local row=rect(host,0,y,880,58,shade) row.BackgroundTransparency=.51
  label(row,15,3,620,26,title,17,paper,true)
  label(row,15,29,665,23,body,14,dust)
  if cmd then button(row,682,9,185,40,cmd,cb,mark) end
  return row
 end
 local function draw()
  local page=api.page
  local s=ctx.state()
  if not s or not page then return end
  saveBox=nil
  bar:ClearAllChildren() panel:ClearAllChildren()
  for i,p in pages do button(bar,(i-1)*113,0,108,36,string.upper(p),function() api.open(p) end,page==p) end
  local p,t,g=s.p,s.town,s.grid
  if page=="Build" then
   local f=rail(panel,6*79)
   for i,row in C.buildings do
    local col=(i-1)%3
    local x,y=col*295,math.floor((i-1)/3)*79
    local b=button(f,x,y,285,71,"",function() ctx.place(i) end,false)
    b.Name=row[1]
    label(b,11,5,205,27,row[1],16,paper,true).TextStrokeTransparency=.55
    label(b,11,31,270,20,row[6],13,paper).TextStrokeTransparency=.33
    local attr=if row[7]>0 then row[7].." POWER" else row[2].." × "..row[3].." STUDS"
    label(b,11,50,260,17,attr,11,dust,true).TextStrokeTransparency=.32
    local value=R.cost(p,row[4])
    local l=label(b,164,7,109,23,value.." scrap",14,if value>t.scrap then rgb(240,131,97) else brass,true)
    l.TextXAlignment=Enum.TextXAlignment.Right l.TextStrokeTransparency=.4
   end
  elseif page=="Map" then
   local map=rect(panel,0,0,419,419,shade)
   for i=1,9 do rect(map,i*42,0,1,419,rgb(46,63,60)) rect(map,0,i*42,419,1,rgb(46,63,60)) end
   label(map,14,5,110,31,"N   ↑",16,mint,true)
   label(map,14,382,385,24,"WEST TEXAS    /    DRYLINE COUNTY",12,dust,true)
   local you=rect(map,0,0,9,9,paper) you.Rotation=45 you.ZIndex=3
   api.you=you
   local function pin(i)
    ctx.waypoint(i) ctx.close() ctx.notify("Tracking "..C.locations[i].name)
   end
   for i,l in C.locations do
    local x,y=210+l.x*.517,210+l.z*.517
    local known=t.claimed[i]
    button(map,x-14,y-14,28,28,tostring(i),function() pin(i) end,known)
    local rowY=(i-1)*60
    label(panel,436,rowY,370,22,i.."    "..l.name,16,if known then mint else paper,true)
    label(panel,436,rowY+22,355,22,if known then "Secured  /  "..(l.reward or "Headquarters") else l.detail,12,dust)
    button(panel,747,rowY+2,61,36,"Pin",function() pin(i) end)
    if known then button(panel,812,rowY+2,78,36,"Travel",function() send("Travel",i)() ctx.close() end,true)
    else label(panel,816,rowY,80,38,((s.progress[i] or s.progress[tostring(i)]) or 0).." left",14,brass,true) end
   end
   label(panel,438,413,470,20,"Clear each district, then raise its flag. Travel closes during sieges.",12,dust)
  elseif page=="Town" then
   local f=rail(panel,164+#s.buildings*66)
   label(f,0,0,870,27,("Population  %d / %d      Water  %d      Food  %d      Grid  %d / %d      Idle  %d      Mood  %d%%"):format(t.pop,g.beds,g.water,g.food,g.load,g.power,g.staff,g.happiness),16,mint,true)
   label(f,0,28,700,24,"DAILY INCOME   +"..g.income.." caps      /      Unserved power   "..(g.demand-g.load).."      /      Priority",13,dust,true)
   for i,job in C.jobs do button(f,(i-1)*119,57,113,34,job,send("Job",i),t.job==i) end
   button(f,579,53,298,40,("Repair tower     %d / %d"):format(t.core,t.maxCore),send("Repair"),true)
   label(f,0,96,290,43,"FORGE QUEUE AT DAWN",14,dust,true)
   for i,mode in C.recipes do button(f,211+(i-1)*128,101,120,33,mode,send("Recipe",i),t.recipe==i) end
   for i,b in s.buildings do
    local row=C.buildings[b.id]
    local yy=150+(i-1)*66
    local bg=rect(f,0,yy,880,60,shade) bg.BackgroundTransparency=.6
    label(bg,12,1,352,33,row[1].."   /   T"..b.tier.."   ["..b.x..", "..b.z.."]",16,paper,true)
    local on=table.find(s.online,b.uid)
    label(bg,12,30,345,23,math.ceil(b.hp).." HP    "..(if b.off then "OFF" elseif on then "ONLINE" else "NEEDS POWER OR STAFF"),13,if on then mint else brass)
    for j,verb in {"Repair","Upgrade","Toggle","Remove"} do
     local name=if j==2 then (if b.tier>=3 then "Max tier" else "Tier +   "..row[4]*b.tier) elseif j==3 then (if b.off then "Enable" else "Disable") else verb
     if j~=4 or s.leader then button(bg,360+(j-1)*129,11,122,38,name,send("Service",b.uid,verb)) end
    end
   end
  elseif page=="Trade" then
   local f=rail(panel,590)
   local nextW=C.weapons[p.owned+1]
   local items={{"Ammo parcel","45 reserve rounds",22},{"Field kit","Restore health with H",18},{"Salvage bundle","18 scrap for Dryline",35},
    {if nextW then nextW.name else "All equipment acquired",if nextW then nextW.style else "All five loadouts available",if nextW then nextW.cost else 0},
    {"Contract guard","Town leader pays 12 caps at each dawn",70},{"Armor plate","8% protection each   •   "..p.plates.." / 3",105}}
   for i,it in items do
    card(f,(i-1)*64,it[1],it[2],if it[3]>0 then R.price(p,it[3]).." caps" else nil,send("Buy",i),i==4)
   end
   card(f,384,"Salvage shipment","Trade 10 town scrap for "..15+p.stats[4].." caps","Sell",send("Sell"))
   card(f,448,"Atlas frame   /   T"..t.frameTier,if t.frame then "Restore and improve at a powered forge" else "Recover from Facility 19",if t.frameTier<3 then "Forge • "..(30+20*t.frameTier).." scrap" else "Max tier",send("Forge"),true)
   if t.frameTier>0 then button(f,0,518,250,38,if p.armor then "Remove Atlas" else "Equip Atlas",send("Armor")) end
  elseif page=="Crew" then
   local f=rail(panel,352+#t.crew*43)
   for i,order in C.orders do button(f,(i-1)*221,2,214,42,order,send("Order",i),t.order==i) end
   label(f,0,52,870,28,"Rescue companions by securing districts. Hire contracted guards in Trade.",14,dust)
   local yy=86
   for i,l in C.locations do if l.ally then
    local hired=false for _,u in t.crew do if u.kind==l.ally then hired=true end end
    card(f,yy,l.person.."   /   "..l.ally,l.name.."    •    "..l.reward,if hired then "In squad" elseif not t.claimed[i] then "Track district" else R.price(p,40).." caps",
     function() if t.claimed[i] then send("Recruit",i)() else ctx.waypoint(i) ctx.close() end end,t.claimed[i] and not hired)
    yy+=65
   end end
   for i,u in t.crew do label(f,0,yy+(i-1)*43,875,42,u.name.."    /    "..(if u.paid then "12 caps per dawn" else "Ally"),16,mint,true) end
  elseif page=="Pacts" then
   label(panel,0,0,890,35,if t.faction==0 then "Day 3  /  Secure the district, then vote for one permanent alliance." else "Sworn to "..C.factions[t.faction].name,19,brass,true)
   label(panel,0,39,890,33,"The leader breaks ties. Other major alliances close for this campaign.",15,paper)
   for i,faction in C.factions do
    local target=faction.target
    local available=t.day>=3 and t.claimed[target]
    local bg=card(panel,88+(i-1)*108,faction.name,faction.bonus,if t.faction~=0 then (if t.faction==i then "Allied" else "Closed") elseif s.vote==i then "Vote cast" elseif available then "Vote for pact" else "Track district",
    function() if t.faction~=0 then return end if available then send("Vote",i)() else ctx.waypoint(target) ctx.close() end end,s.vote==i or t.faction==i)
    label(bg,14,60,800,26,"Contract  /  "..C.locations[target].name.."   •   "..(if t.claimed[target] then "Secured" else "Eliminate the garrison and claim the site"),13,dust)
   end
  elseif page=="Skills" then
   label(panel,2,0,890,28,("LEVEL %d    /    %d of %d XP       •       %d points       •       %d perks available"):format(p.level,p.xp,R.nextXP(p),p.points,p.perkPoints),17,brass,true)
   for i,name in C.stats do
    local y=37+(i-1)*56
    label(panel,0,y,300,25,name.."    "..p.stats[i].." / 10",17,paper,true)
    label(panel,0,y+24,305,20,C.bonuses[i],13,dust)
    button(panel,298,y,49,40,"+",send("Stat",i),p.points>0 and p.stats[i]<10)
   end
   local area=rect(panel,382,37,516,397,ink)
   local f=rail(area,12*55)
   for i,perk in C.perks do
    local y=(i-1)*55
    label(f,0,y,360,23,perk[1],16,if p.perks[i] then mint else paper,true)
    label(f,0,y+23,354,24,perk[2],14,dust)
    button(f,353,y+3,142,38,if p.perks[i] then "Learned" else "Unlock",send("Perk",i),p.perkPoints>0 and not p.perks[i])
   end
  else
   local keys={"WASD    Move     /     Shift    Sprint     /     C    Crouch     /     E    Interact","Click    Fire     /     RMB    Aim     /     R    Reload     /     1–5    Equip     /     H    Medkit",
    "B    Build     /     T    Manage town     /     M    Map     /     K    Skills     /     J    Crew     /     P    Pacts",
    "V    Trade     /     G    Vote to skip a phase     /     F    Exit vehicle     /     Q    Close panel",
    "Salvage auto-deposits near the tower. Break crates to expose extra cases.",
    "Survive five nights to restore the pipeline. Hire guards and power defenses before sunset."}
   for i,line in keys do label(panel,0,(i-1)*31,888,29,line,15,if i<=4 then paper else mint,i<=4) end
   for i,key in {"fov","shake","sensitivity","volume"} do
    local ranges={{60,100,5},{0,1,.25},{.25,2,.25},{0,1,.25}}
    local r=ranges[i]
    button(panel,(i-1)*223,202,216,40,string.upper(key).."   "..ctx.settings[key],function()
     local value=ctx.settings[key]+r[3] ctx.settings[key]=if value>r[2] then r[1] else value draw()
    end)
   end
   if Studio and s.leader then
    label(panel,0,258,880,30,"STUDIO SAVE   /   Export, copy the text and keep it for the next session.",15,brass,true)
    saveBox=Instance.new("TextBox")
    saveBox.ClearTextOnFocus=false saveBox.PlaceholderText="Paste a campaign code here to restore" saveBox.Text=cached
    saveBox.Font=Enum.Font.Code saveBox.TextSize=15 saveBox.TextColor3=paper saveBox.BackgroundColor3=shade
    saveBox.BorderSizePixel=0 saveBox.TextTruncate=Enum.TextTruncate.AtEnd saveBox.Parent=panel place(saveBox,0,300,880,46)
    button(panel,0,359,180,43,"Export code",send("Export"),true)
    button(panel,190,359,230,43,"Restore campaign",function() ctx.send("Import",{code=saveBox.Text}) end)
   end
  end
 end
 function api.open(page)
  api.page=page modal.Visible=true draw()
 end
 function api.code(value)
  cached=value
  if saveBox then saveBox.Text=value saveBox:CaptureFocus() saveBox.CursorPosition=#value+1 saveBox.SelectionStart=1 end
 end
 function api.close() api.page=nil modal.Visible=false end
 local old=""
 function api.refresh(s)
  if not api.page then return end
  balance.Text=s.p.caps.." CAPS      /      "..s.town.scrap.." SCRAP      /      "..s.town.pop.." SETTLERS"
  local t,p=s.town,s.p
  local serial={#t.crew,t.phase,t.faction,t.order,t.job,t.recipe,t.frameTier,t.pop,t.scrap,p.points,p.perkPoints,p.owned,p.plates,tostring(p.armor),s.vote}
  for i,flag in t.claimed do if flag then table.insert(serial,"C"..i) end end
  for _,b in s.buildings do table.insert(serial,tostring(b.uid).."-"..b.tier..tostring(b.off)) end
  local hash=table.concat(serial,".")
  if hash~=old and api.page~="Fieldbook" then
   local positions={}
   for _,o in panel:GetDescendants() do if o:IsA("ScrollingFrame") then table.insert(positions,o.CanvasPosition) end end
   draw()
   for _,o in panel:GetDescendants() do if o:IsA("ScrollingFrame") and #positions>0 then o.CanvasPosition=table.remove(positions,1) end end
  end
  old=hash
  if api.page=="Map" and api.you then
   local pos=ctx.pos()
   api.you.Position=UDim2.fromOffset(205+pos.X*.517,205+pos.Z*.517)
  end
 end
 return api
end
return Desk

