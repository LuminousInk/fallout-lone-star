--!nonstrict
-- Work orders only. The workshop remains a separate first-person mode.
local Shared=game:GetService("ReplicatedStorage").Shared
local C,R=require(Shared.Catalog),require(Shared.Rules)
local U=require(script.Parent.Yardmaster)
local rect,label,button=U.rect,U.label,U.button
local dim,soft,paper,green,gold=U.dim,U.soft,U.paper,U.phosphor,U.warning
local W=C.copy
local center=Enum.TextXAlignment.Center
local Board={}

local function statusColor(key)
 if key=="ShiftWork" or key=="ShiftFinish" then return green end
 if key=="ShiftWait" or key=="ShiftTop" or key=="ShiftHalt" then return soft end
 return gold
end

function Board.draw(panel,s,ctx,back)
 local t=s.town
 local current=R.grid(t,s.buildings,C.buildings,s.grid.tech)
 local night=R.night(t,s.buildings,C.buildings,s.grid.tech,current)
 local items={}
 local done=0
 local closed=t.day==60 or t.won
 local priority=t.priority
 for _,b in s.buildings do
  if not R.plot(b.id) then continue end
  local future=R.workForecast(t,night,b)
  if future=="ShiftFinish" then done+=1 end
  table.insert(items,{lot=b,now=if closed then future else R.workStatus(current,b),future=future})
 end
 -- Keep the player's place as teammates change assignments.
 table.sort(items,function(a,b) return a.lot.uid<b.lot.uid end)
 local header=rect(panel,7,1,874,40,dim,.68)
 label(header,9,0,163,40,string.upper(W.ShiftBoard),20,paper,true)
 label(header,175,0,251,40,W.ShiftSpare.."    "..night.staff,18,green,true).Name="Spare"
 label(header,444,0,221,40,W.ShiftGoal.."    "..done,18,green,true).Name="Finishing"
 button(header,684,1,189,38,W.ShiftBack,back).Name="BackToYard"
 label(panel,10,42,871,31,if closed then W.ShiftNoDay else W.ShiftNote,16,if closed then gold else paper)
 rect(panel,7,73,874,1,dim)
 for _,cell in {{10,226,W.ShiftLot},{245,153,W.ShiftCurrent},{406,149,W.ShiftMorning}} do
  label(panel,cell[1],74,cell[2],27,string.upper(cell[3]),15,soft,true)
 end
 if #items==0 then
  label(panel,24,177,836,65,W.ShiftEmpty,19,soft,false,center).TextWrapped=true
  return
 end
 local f=Instance.new("ScrollingFrame")
 f.Name="PlotQueue"
 f.Position=UDim2.fromOffset(5,101)
 f.Size=UDim2.fromOffset(883,324)
 f.CanvasSize=UDim2.fromOffset(0,65*#items)
 f.ScrollingDirection=Enum.ScrollingDirection.Y
 f.BorderSizePixel=0 f.BackgroundTransparency=1
 f.ScrollBarThickness=5 f.ScrollBarImageColor3=green
 f.Parent=panel
 for i,item in items do
  local b,now,future=item.lot,item.now,item.future
  local uid=b.uid
  local chosen=priority==uid and not closed
  local row=rect(f,1,(i-1)*65,873,63,dim,if chosen then .53 elseif i%2==1 then .8 else 1)
  row.Name="Lot"..uid
  if chosen then rect(row,0,0,3,62,gold) end
  local name=C.buildings[b.id][1].."   T"..b.tier
  label(row,10,3,224,28,name,18,if chosen then gold else paper,true)
  label(row,10,31,115,26,("[%d, %d]"):format(b.x,b.z),15,soft)
  if b.tier<3 then
   local count=R.plotDays(b.tier)
   for k=1,count do rect(row,129+(k-1)*31,42,26,6,green,if k<=(b.dawns or 0) then 0 else .75) end
  end
  label(row,239,3,155,28,W[now],16,statusColor(now),true).Name="Current"
  label(row,400,3,151,28,W[future],16,statusColor(future),true).Name="Dawn"
  if closed or b.tier>=3 then continue end
  local who=if chosen then W.ShiftPin elseif R.needsWorker(b.id) then W.ShiftFree else W.ShiftShop
  label(row,239,31,155,26,who,15,if chosen then gold else soft)
  label(row,400,31,151,26,(b.dawns or 0).." / "..R.plotDays(b.tier),16,paper).Name="Progress"
  if R.mayPrioritize(b) then
   local mode=if chosen then "Unpin" else "Prioritize"
   button(row,551,10,145,42,if chosen then W.ShiftDrop else W.ShiftPick,function()
    ctx.send("Service",{id=uid,mode=mode,prior=priority})
   end,chosen).Name=mode
  end
  local action=if b.assigned then "Release" else "Assign"
  button(row,708,10,157,42,W["Plot"..action],function()
   ctx.send("Service",{id=uid,mode=action})
  end,not b.assigned).Name=action
 end
end
return Board
