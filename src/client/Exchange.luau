--!nonstrict
-- Personal purse, town stock and the next shift are separate accounts.
-- Both views render prices and forecasts from the same rules the server uses.
local Shared=game:GetService("ReplicatedStorage").Shared
local C,R=require(Shared.Catalog),require(Shared.Rules)
local U=require(script.Parent.Yardmaster)
local label,button,rect=U.label,U.button,U.rect
local paper,soft,dim,ink,green,gold=U.paper,U.soft,U.dim,U.ink,U.phosphor,U.warning
local center,right=Enum.TextXAlignment.Center,Enum.TextXAlignment.Right
local W=C.copy
local Exchange={}

local function call(panel,s,ctx)
 local t=s.town
 local posts=s.grid.posts or 0
 local phone=R.phone(t.day)
 local paid=t.call==2
 local active=not paid and t.phase~=3 and not t.won
 local slip=rect(panel,566,53,322,368,dim,.84)
 slip.Name="ExchangeCall"
 U.rim(slip,dim,1)
 rect(slip,0,0,322,36,if active then gold else soft)
 label(slip,8,0,240,36,string.upper(W.RunTitle),18,ink,true)
 label(slip,240,0,73,36,("#%02d-%02d"):format(t.day,phone.id),16,ink,true,right)
 -- A stub with two punches, one at each end of the line.
 rect(slip,32,58,258,2,dim)
 for i,key in {W.RunField,W.RunHome} do
  local x=if i==1 then 25 else 281
  local color=if i<=t.call then green elseif i==t.call+1 and active then gold else dim
  local mark=rect(slip,x,50,18,18,ink,0,9)
  U.rim(mark,color,2)
  if i<=t.call then rect(mark,3,3,12,12,color,0,6) end
  label(slip,if i==1 then 14 else 169,74,138,24,string.upper(key),16,color,true,if i==1 then Enum.TextXAlignment.Left else right)
 end
 local line=if paid then W.RunDone elseif t.won then W.BooksStopped elseif not active then W.RunLimit elseif t.call==0 then W.RunFirst else W.RunSecond
 label(slip,15,101,294,69,line,17,paper).TextWrapped=true
 for i=1,21 do rect(slip,3+i*14,177,7,1,dim) end
 if paid or t.won then
  local stamp=label(slip,18,192,286,60,if t.won and not paid then W.ArchiveTitle else string.upper(W.RunDone),23,green,true,center)
  stamp.Rotation=-4
  U.rim(stamp,green,2,.3)
 else
  local take=R.contract(t,posts)
  label(slip,16,184,173,29,string.upper(W.RunCash),18,green,true)
  label(slip,186,184,118,29,"+"..take,21,green,true,right)
  label(slip,16,211,244,23,W.RunPosts.."   /   "..math.min(3,posts).." of 3",16,soft)
  label(slip,249,211,55,23,"+"..(take-R.contract(t,0)),16,soft,false,right)
  label(slip,16,239,204,29,string.upper(W.BooksShared),18,paper,true)
  label(slip,218,239,86,29,"+"..R.recoveryScrap,21,paper,true,right)
 end
 if active then
  local b=button(slip,16,279,290,38,string.upper(W.RunTrack),function() ctx.waypoint(99) ctx.close() end,true)
  b.Name="TrackCall"
 end
 if not t.won and t.day<60 then label(slip,9,322,304,43,W.RunNew,15,soft,false,center).TextWrapped=true end
end

local function ledger(panel,s)
 local t,g,p=s.town,s.grid,s.p
 if t.won or t.day==60 then
  label(panel,0,91,895,140,W.BooksStopped,21,soft,true,center)
  return
 end
 local now=R.grid(t,s.buildings,C.buildings,g.tech)
 local night=R.night(t,s.buildings,C.buildings,g.tech,now)
 local nextDay=R.growth(t,night)
 local pay=R.shift(t,night,p,s.leader,g.craft)
 local left=rect(panel,7,55,422,361,ink,1)
 left.Name="PayLedger"
 local rhs=rect(panel,462,55,423,361,ink,1)
 rect(panel,445,54,1,359,dim)
 local function entry(host,y,desc,value,tone,tag)
  local strong=tone==green or tone==gold
  if strong then rect(host,0,y,422,32,dim,.69) end
  label(host,10,y,315,32,if strong then string.upper(desc) else desc,18,tone or paper,strong)
  local field=label(host,282,y,128,32,value,18,tone or paper,strong,right)
  if tag then field.Name=tag end
 end
 local function band(host,y,name,subtitle)
  label(host,10,y,263,28,string.upper(name),17,green,true)
  label(host,247,y,165,28,subtitle,16,soft,false,right)
  rect(host,0,y+30,421,1,dim)
 end
 band(left,0,W.BooksTitle,("DAY %02d → %02d"):format(t.day,t.day+1))
 for i,row in {{W.BooksIncome,35},{W.BooksRent,night.rent},{W.BooksCargo,night.waterSales},
   {W.BooksRoute,night.caravan},{W.BooksTrade,night.wattz},{W.BooksDividend,night.dividend}} do
  entry(left,i*34,row[1],"+"..row[2],if row[2]==0 then dim else paper)
 end
 entry(left,242,W.BooksDue,"+"..pay.caps,green,"Gross")
 entry(left,278,W.BooksPay.."   /   "..pay.guards,if s.leader then "-"..pay.wages else "LEADER",soft,"Wages")
 entry(left,317,if s.leader then W.BooksLeft else W.RunCash,("%+d"):format(pay.net),if pay.net<0 then gold else green,"Net")
 band(rhs,0,W.BooksShift,string.upper(C.jobs[t.job]))
 entry(rhs,34,W.BooksStaff,(t.pop-night.staff).." / "..t.pop)
 entry(rhs,68,"Power",night.load.." / "..night.power.." MW",if night.shortfall>0 then gold else paper)
 entry(rhs,102,W.BooksShared,"+"..nextDay.scrap,green)
 band(rhs,147,W.BooksOutput,string.upper(C.recipes[t.recipe]))
 entry(rhs,181,"Reserve","+"..pay.reserve,nil,"Reserve")
 entry(rhs,215,"Field kits","+"..pay.kits,nil,"Kits")
 entry(rhs,249,"Equipment","+"..pay.equipment,nil,"Equipment")
 entry(rhs,283,"Armor plates","+"..pay.plates,nil,"Plates")
 if pay.lost>0 then
  label(rhs,9,317,405,43,W.BooksBroke,16,gold,true).TextWrapped=true
 else
  entry(rhs,317,W.BooksFactory.."   /   "..C.buildings[17][1],"×"..night.counts[17],soft)
 end
end

function Exchange.draw(panel,s,ctx,books,flip)
 local p,t=s.p,s.town
 local head=("PACK  %d/%d    %d KITS    %d RESERVE    %d CAPS"):format(p.bag,R.capacity(p),p.meds,p.reserve,p.caps)
 label(panel,8,0,657,39,head,19,green,true)
 button(panel,682,2,205,34,string.upper(if books then W.BooksClose else W.BooksOpen),flip).Name="ToggleLedger"
 rect(panel,7,43,880,1,dim)
 if books then ledger(panel,s) return end
 call(panel,s,ctx)
 local open=t.market and not t.won
 local line=if t.won then W.ArchiveTitle elseif t.market then "YARD EXCHANGE    /    Select an offer inside the settlement." else "CLOSED   /   House the first band or secure "..C.locations[3].name.."."
 label(panel,8,47,548,39,line,15,if open then soft else gold).TextWrapped=true
 local nextW=C.weapons[p.owned+1]
 local offers={
  {"Ammo parcel","45 reserve",R.price(p,22)},
  {"Field kit","Restore health",R.price(p,18)},
  {"Salvage bundle","+"..R.bundle.." town scrap",R.ask(p)},
  {if nextW then nextW.name else "Equipment",if nextW then nextW.style else "All acquired",if nextW then R.price(p,nextW.cost) else nil},
  {"Contract guard","Leader pays "..R.wages.."/dawn",if #t.crew<8 then R.price(p,70) else nil},
  {"Armor plate","8% each  /  "..p.plates.." of 3",if p.plates<3 then R.price(p,105) else nil},
  {"Salvage shipment","−"..R.shipment.." town scrap",R.bid(p)},
 }
 for i,it in offers do
  local y=87+(i-1)*39
  if i%2==1 then rect(panel,6,y,544,38,dim,.81) end
  label(panel,14,y,179,38,it[1],17,paper,true)
  label(panel,196,y,201,38,it[2],16,soft)
  local sell=i==7
  local value=if not it[3] then "FULL" elseif sell then "Sell   +"..it[3] else it[3].." caps"
  if open and it[3] then
   button(panel,402,y+3,143,31,value,function()
    if sell then ctx.send("Sell",{}) else ctx.send("Buy",{id=i}) end
   end,i==4).Name=if sell then "Sell" else "Buy"..i
  else label(panel,402,y+3,143,31,value,16,soft,false,center) end
 end
 rect(panel,7,364,543,1,dim)
 label(panel,10,370,178,26,"Atlas frame  /  T"..t.frameTier,17,green,true)
 if t.frame and not t.won then
  if t.frameTier<3 then button(panel,193,379,192,36,"Forge "..(30+20*t.frameTier).." scrap",function() ctx.send("Forge",{}) end) end
  if t.frameTier>0 then
   button(panel,395,379,151,36,if p.armor then "Remove Atlas" else "Equip Atlas",function() ctx.send("Armor",{}) end,true)
  end
  label(panel,10,394,178,24,if s.grid.forge>0 then "Forge online" else "Forge offline",15,soft)
 elseif not t.frame then
  label(panel,10,394,515,25,"Recover at "..C.locations[7].name,16,soft)
 end
end
return Exchange
