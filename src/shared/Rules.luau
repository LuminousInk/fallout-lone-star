--!strict
local R={}
function R.player():any
 return {class=0,spoken=false,stats={3,3,3,3,3,3,3},points=7,perks=table.create(12,false),level=1,xp=0,perkPoints=0,caps=95,bag=0,
 weapon=1,owned=1,mags={10,24,6,16,5},reserve=80,meds=2,armor=false,plates=0,kills=0}
end
function R.town():any
 return {day=1,cycle=3,phase=1,core=1200,maxCore=1200,scrap=22,pop=0,faction=0,allies=0,sponsored=0,pactDays=table.create(7,0),regions=1,claimed={true,false,false,false,false,false,false,false,false},
  name="",folio=0,flagBase=1,flagInk=2,flagMark=1,difficulty=2,won=false,awake=false,shed=false,generator=false,
  reactorTier=0,shelterDay=0,powerDay=0,firstBand=0,pledgeDay=0,orders=false,readDay=0,refuge=0,refugeDay=0,dropX=140,dropZ=153,
  buggy=false,truck=false,market=false,compact=0,compactDay=0,
  crew={},order=3,job=1,recipe=1,frame=false,frameTier=0,defeats=0,attempt=1,inspectDay=0,units=0,call=0,relief=false,priority=0}
end
local pairsById={4,6,5,1,3,2,4}
local function bit(id:number):number return bit32.lshift(1,id-1) end
function R.allied(t:any,id:number):boolean return bit32.btest(t.allies,bit(id)) end
-- Only the requesting player sees their timer. Reconsider a new riders'
-- pact immediately, including during a wait already in progress.
function R.travelWait(t:any,last:number?,now:number):number
 if not last then return 0 end
 local duration=if R.allied(t,6) then 7.5 else 15
 return math.ceil(math.clamp(last+duration-now,0,duration))
end
function R.travelBlock(t:any,id:number,remaining:number?,seated:any,down:any):string?
 if t.won then return "TravelWon" end
 if not t.claimed[id] then return "TravelClaim" end
 if t.phase==3 then return "TravelSiege" end
 if down then return "TravelDown" end
 if seated then return "TravelSeat" end
 if (remaining or 0)>0 then return "TravelHint" end
 return nil
end
function R.sponsored(t:any,id:number):boolean return bit32.btest(t.sponsored,bit(id)) end
function R.allyCount(t:any):number
 local n=0
 for id=1,7 do if R.allied(t,id) then n+=1 end end
 return n
end
-- Tier labels, base generation and radii follow the Brazos build sheet.
-- Later installations are permanent even if a well or forge is destroyed.
R.cores={
 [0]={name="Cold Iron",radius=25,power=0},
 [1]={name="Pilot Light",radius=45,power=4},
 [2]={name="Governor Online",radius=70,power=12},
 [3]={name="Overdrive Core",radius=95,power=24,item="Alloy Core",cost=60},
 [4]={name="Lone Star Beacon",radius=120,power=40,item="Masterwork Capacitors",cost=90},
}
function R.tier(t:any):number
 return if t.generator then math.max(2,t.reactorTier or 0) else (t.reactorTier or 0)
end
function R.radius(t:any):number return R.cores[R.tier(t)].radius end
function R.siegeRadius(t:any):number return math.max(111,R.radius(t)+19) end
function R.prime(t:any,buildings:any):boolean
 if R.tier(t)>0 or not t.shed then return false end
 for _,b in buildings do
  if b.id==8 and not b.off then t.reactorTier=1 return true end
 end
 return false
end
function R.canForge(t:any,counts:any,nextTier:number):boolean
 return not t.won and t.generator and nextTier==R.tier(t)+1 and (counts[17] or 0)>0
  and ((nextTier==3 and R.allyCount(t)>=2) or (nextTier==4 and t.day>=45))
end
function R.rival(t:any,id:number):number
 -- The Syndicate protects an existing corporate contract, otherwise takes the water market first.
 if id==7 and R.allied(t,4) then return 1 end
 return pairsById[id]
end
function R.blocker(t:any,id:number):number
 for other=1,7 do
  if R.allied(t,other) and R.rival(t,other)==id then return other end
 end
 return 0
end
function R.structureHP(t:any,rows:any,id:number,tier:number):number
 local strength=if id<=3 and R.allied(t,1) then 140 else 100
 local perception=if id<=5 and R.allied(t,2) then 150 else 100
 return math.floor(rows[id][5]*(100+65*(tier-1))*strength*perception/1000000)
end
-- The Syndicate's extra percentage applies only while defending.
function R.ricochet(t:any):number
 return if t.phase==3 and not t.won and R.allied(t,7) then 15 else 0
end
function R.forgeYield(t:any):number
 return if t.generator and R.allied(t,5) then 2 else 1
end
function R.maxCore(t:any):number
 return (if t.shed then 18 else 12)*(if R.allied(t,1) then 140 else 100)
end
function R.repairCost(hp:number,maximum:number):number
 return math.max(0,math.ceil((maximum-hp)/28))
end
function R.available(t:any,f:any):boolean
 return f~=nil and not t.won and t.day>=3 and t.claimed[f.target] and not R.allied(t,f.stat)
  and R.allyCount(t)<4 and R.blocker(t,f.stat)==0
end
function R.sponsor(t:any,f:any,p:any):boolean
 if not R.available(t,f) or p.stats[f.stat]~=10 or R.sponsored(t,f.stat) then return false end
 t.sponsored=bit32.bor(t.sponsored,bit(f.stat))
 return true
end
function R.onBallot(t:any,f:any):boolean return R.available(t,f) and R.sponsored(t,f.stat) end
function R.sign(t:any,f:any):boolean
 if not R.onBallot(t,f) then return false end
 local id=f.stat
 if t.faction==0 then t.faction=id t.pledgeDay=t.day end
 t.allies=bit32.bor(t.allies,bit(id))
 t.pactDays[id]=t.day
 if id==1 then
  t.maxCore=R.maxCore(t)
  t.core=math.min(t.maxCore,math.floor(t.core*1.4+.5))
 end
 return true
end
function R.origin(p:any,id:number)
 if p.class~=0 or id%1~=0 or id<1 or id>9 then return end
 p.class=id
 if id<=7 then p.stats[id]+=3 p.points-=3 end
end
-- The server commits the gift before opening another dialogue. The return
-- value is an optional map marker, using stable location IDs from FLS2.
function R.ticket(t:any,p:any,coin:()->number):(boolean,number?)
 if p.spoken or p.class<1 or p.class>9 or t.won then return false,nil end
 p.spoken=true
 if p.class==1 then t.scrap+=12
 elseif p.class==2 then return true,2
 elseif p.class==3 then p.meds+=2
 elseif p.class==4 then p.caps+=40
 elseif p.class==5 then return true,5
 elseif p.class==6 then p.reserve+=45
 elseif p.class==7 then p.caps+=if coin()<.5 then 15 else 65
 elseif p.class==8 then p.meds+=3
 else p.plates=math.min(3,p.plates+1) end
 return true,nil
end
function R.capacity(p:any):number return 38+(if p.class==1 then 30 else 0)+p.stats[1]*6+(if p.perks[1] then 40 else 0)+(if p.armor then 70 else 0) end
function R.health(p:any):number return 88+(if p.class==3 then 45 else 0)+p.stats[3]*9+(if p.perks[4] then 35 else 0) end
function R.nextXP(p:any):number return 80+40*p.level end
function R.experience(p:any,n:number):boolean
 local level=p.level
 p.xp+=n
 while p.xp>=R.nextXP(p) do
  p.xp-=R.nextXP(p)
  p.level+=1
  p.points+=1
  if p.level%2==0 then p.perkPoints+=1 end
 end
 return level~=p.level
end
function R.price(p:any,base:number):number
 return math.max(1,math.ceil(base*(1-p.stats[4]*.03-(if p.class==4 then .12 else 0)-(if p.perks[5] then .15 else 0))))
end
-- The two sides of this spread must also hold between *different* players
-- sharing a stockpile. Even nine bundles sold as sixteen shipments lose caps.
R.bundle=18
R.shipment=10
function R.ask(p:any):number return math.max(27,R.price(p,35)) end
function R.bid(p:any):number return 8+math.floor(p.stats[4]*.6) end

-- Road phones sit beyond the final construction radius. One contract per
-- calendar day. A new attempt keeps both the call and any payment already made.
local lines={{-8,148},{-156,27},{165,16},{45,216},{-220,72},{167,170}}
R.lines=#lines
R.payBox=table.freeze({x=-28,z=16.5})
R.wages=12
-- One pair per attempt. No discount, daily payroll or permanent hire slots.
R.reliefPrice=90
function R.reliefOffer(t:any,p:any):string?
 if t.won or not R.allied(t,4) then return nil end
 if t.phase~=3 or t.core<=0 then return "WattzDay" end
 if t.relief then return "WattzPaid" end
 return if p.caps>=R.reliefPrice then "WattzBuy" else "WattzShort"
end
R.recoveryScrap=26
function R.phone(day:number):any
 local n=(day-1)%#lines+1
 return {id=n,x=lines[n][1],z=lines[n][2]}
end
function R.contract(t:any,posts:number):number
 return (30+8*math.min(3,posts))*(if R.allied(t,7) then 2 else 1)
end
function R.callMarker(t:any,copy:any):any
 if t.won or t.phase==3 or t.call==2 then return nil end
 local ring=t.call==0
 local point=if ring then R.phone(t.day) else R.payBox
 return {guide="Exchange",name=if ring then copy.RunField else copy.RunHome,x=point.x,z=point.z,
  title=copy.RunTitle,detail=if ring then copy.RunFirst else copy.RunSecond}
end
function R.cost(p:any,base:number):number return math.ceil(base*(if p.class==5 then .85 else 1)*(if p.perks[6] then .8 else 1)) end
function R.dim(row:any,r:number):(number,number)
 if r%2==1 then return row[3],row[2] end
 return row[2],row[3]
end
R.cargo=20
function R.lotCount(lots:any):number
 local total=0
 for _,b in lots do if b.id~=R.cargo then total+=1 end end
 return total
end
function R.towRadius(t:any):number
 return math.max(55,R.radius(t))
end
function R.container(lots:any,uid:number,revision:number):any
 for _,b in lots do
  if b.uid==uid and b.id==R.cargo and b.rev==revision and b.hp>0 then return b end
 end
 return nil
end
-- Same clearance for purchases and towing on both sides of the network.
R.playerPad=1.4
R.crewPad=1.6
R.hostilePad=2.5
function R.insideLot(pos:any,x:number,z:number,w:number,d:number,pad:number):boolean
 return math.abs(pos.X-x)<w*.5+pad and math.abs(pos.Z-z)<d*.5+pad
end
function R.unitInLot(bank:any,x:number,z:number,w:number,d:number,pad:number):boolean
 if not bank then return false end
 for _,unit in bank:GetChildren() do
  if unit:IsA("Model") and unit.PrimaryPart and R.insideLot(unit.PrimaryPart.Position,x,z,w,d,pad) then return true end
 end
 return false
end
function R.clear(rows:any,lots:any,x:number,z:number,w:number,d:number,except:number?):boolean
 for _,b in lots do
  if except and b.uid==except then continue end
  local a,c=4,4
  if b.id then a,c=R.dim(rows[b.id],b.r) end
  if math.abs(x-b.x)<(w+a)/2 and math.abs(z-b.z)<(d+c)/2 then return false end
 end
 return true
end
-- The rolling stock lies tangent to a broken semicircle. The box test uses
-- both sets of axes, so a diagonal car does not reserve an entire square.
R.wrecks={}
R.oldWrecks={}
for i,degrees in {9,45,63,101,119,137,172} do
 local r=if i%2==1 then 90 else 87
 local a=math.rad(degrees)
 local car=table.freeze({x=r*math.cos(a),z=r*math.sin(a),angle=-a,cos=math.cos(a),sin=math.sin(a)})
 table.insert(R.oldWrecks,car)
 -- The two cars at the throat are on their sides along the siding.
 -- Leave the full width of the through track open at both ends.
 if i==2 or i==6 then
  car=table.freeze({x=if i==2 then 69 else -69,z=69,angle=-math.pi/2,cos=0,sin=1})
 end
 table.insert(R.wrecks,car)
end
table.freeze(R.wrecks)
table.freeze(R.oldWrecks)
function R.inWreck(x:number,z:number,w:number,d:number,prior:boolean?):boolean
 for _,v in (if prior then R.oldWrecks else R.wrecks) do
  local dx,dz=x-v.x,z-v.z
  local c,s=math.abs(v.cos),math.abs(v.sin)
  if math.abs(dx)<w/2+6*c+12.3*s and math.abs(dz)<d/2+6*s+12.3*c
   and math.abs(dx*v.cos+dz*v.sin)<6+(w*c+d*s)/2
   and math.abs(dz*v.cos-dx*v.sin)<12.3+(w*s+d*c)/2 then return true end
 end
 return false
end
function R.inDock(x:number,z:number,w:number,d:number):boolean
 local distance=math.max(0,math.abs(x)-w/2)^2+math.max(0,math.abs(z+44)-d/2)^2
 return distance<46.5^2 or (z-d/2 < -40 and distance<156^2)
end
-- The placement exclusion includes space behind the masonry. For
-- people, test the *inside* of the nine flat rear wall sections instead.
function R.shopFloor(x:number,z:number):boolean
 local run=-44-z
 if run<0 then return false end
 local n=x*x+run*run
 if n<46.5^2 or n>153^2 then return false end
 local angle=math.rad(20*math.clamp(math.round(math.deg(math.atan2(x,run))/20),-4,4))
 return x*math.sin(angle)+run*math.cos(angle)<=150.14
end
-- Solid cabinet on the east shoulder. It sits inside the existing 17-stud
-- reserve, so no saved lots move and the old distribution radius is unchanged.
R.feeder=table.freeze({x=10.5,z=8,w=5,d=3.5})
function R.yardObstacle(x:number,z:number,w:number,d:number):boolean
 local f=R.feeder
 return (math.abs(x-f.x)<(w+f.w)/2 and math.abs(z-f.z)<(d+f.d)/2)
  or R.inDock(x,z,w,d) or R.inWreck(x,z,w,d)
end
-- Northbound waves on the old circular lane would begin inside the shop.
-- Use the road mouths between wrecks, with room for the haulers at center.
R.lanes=table.freeze({"ESE","SSE","S","WSW","W"})
function R.approach(t:any,angle:number):(number,number)
 local f=angle/(math.pi*2)%1*5
 local lane=math.floor(f)
 local center=({26,79,90,154,181})[lane+1]
 local a=math.rad(center+(f-lane-.5)*(if lane==2 then 4 else 7))
 local r=R.siegeRadius(t)
 return r*math.cos(a),r*math.sin(a)
end
-- Nil radius is reserved for validating the original 74-unit save format.
function R.legal(rows:any,buildings:any,id:number,x:number,z:number,r:number,radius:number?,boundary:string?,stock:any?,beforeDock:boolean?,except:number?):(boolean,string)
 local w,d=R.dim(rows[id],r)
 if radius then
  if (math.abs(x)+w/2)^2+(math.abs(z)+d/2)^2>radius^2 then return false,boundary or "radius" end
  -- Keep the approach to the interchange and the western service strip open.
  if (math.abs(x-90)<17+w/2 and math.abs(z-80)<16+d/2)
   or (math.abs(x+92)<12+w/2 and math.abs(z+12)<23+d/2) then return false,"Inside the roundhouse reserve" end
 elseif x*x+z*z>74*74 then return false,"Place inside the 74 stud town boundary" end
 if math.max(0,math.abs(x)-w/2)^2+math.max(0,math.abs(z-12)-d/2)^2<17^2 then return false,"Keep the turntable clear" end
 if not beforeDock then
  if R.inDock(x,z,w,d) then return false,"Inside the roundhouse reserve" end
  if R.inWreck(x,z,w,d) then return false,"Derailed cars" end
 end
 local wellSite=radius~=nil and id==8 and math.abs(x)==19 and z==3
 if not wellSite and z-d/2<6 and z+d/2> (if beforeDock then -45 else -5) and math.abs(x)<54+w/2 then return false,"Inside the roundhouse reserve" end
 if math.abs(math.abs(x)-57)<6+w/2 and z-d/2<43 and z+d/2> -19 then return false,"Derailed cars" end
 if math.abs(math.abs(x)-32)<5+w/2 and math.abs(z-38)<8+d/2 then return false,"Vehicle yard" end
 if math.abs(x+24)<6+w/2 and math.abs(z-21)<6+d/2 then return false,"Trader pitch" end
 if math.abs(x-12)<4+w/2 and math.abs(z-24)<4+d/2 then return false,"Flagstaff" end
 if math.abs(x)<6+w/2 and math.abs(z-36)<6+d/2 then return false,"Arrival point" end
 if not R.clear(rows,buildings,x,z,w,d,except) or (stock and not R.clear(rows,stock,x,z,w,d)) then return false,"Occupied footprint" end
 return true,"Place"
end
-- Place walls, gates and freight in runs or L corners. The survey
-- suggests an ordinary integer position and the server checks it normally.
-- Signed spans count the extra pieces after a pinned wall. Both ends
-- of the network derive every center from the same unit dimensions.
R.maxRun=8
function R.canExtend(id:number):boolean
 return id==1 or id==2
end
function R.runSteps(row:any,r:number,dx:number,dz:number):number
 local width,depth=R.dim(row,r)
 local distance=if width>depth then dx/width else dz/depth
 return math.clamp(math.round(distance),1-R.maxRun,R.maxRun-1)
end
function R.runPoint(row:any,r:number,x:number,z:number,step:number):(number,number)
 local width,depth=R.dim(row,r)
 if width>depth then return x+width*step,z end
 return x,z+depth*step
end
function R.edgePiece(id:number):boolean
 return id==1 or id==2 or id==3 or id==R.cargo
end
function R.snap(rows:any,lots:any,id:number,r:number,x:number,z:number,except:number?,test:(number,number)->boolean):(number,number,number?)
 if not R.edgePiece(id) then return x,z,nil end
 local w,d=R.dim(rows[id],r)
 local bx,bz,uid,best=x,z,nil :: number?,10
 for _,b in lots do
  if b.uid==except or not R.edgePiece(b.id) or math.abs(x-b.x)>17 or math.abs(z-b.z)>17 then continue end
  local a,c=R.dim(rows[b.id],b.r)
  local dx,dz=math.ceil((w+a)/2),math.ceil((d+c)/2)
  local function propose(i:number,j:number)
   local nx,nz=math.round(b.x+i),math.round(b.z+j)
   local score=(x-nx)^2+(z-nz)^2
   if score<best and test(nx,nz) then
    bx,bz,uid,best=nx,nz,b.uid,score
   end
  end
  for direction=-1,1,2 do
   if (w>d)==(a>c) then
    if w>d then propose(direction*dx,0) else propose(0,direction*dz) end
   else
    for side=-1,1,2 do
     propose(direction*dx,side*math.round((d-c)/2))
     propose(side*math.round((w-a)/2),direction*dz)
    end
   end
  end
 end
 return bx,bz,uid
end
-- Circuit nodes live at footprint centers in X/Z. A parent of zero is No. 6.
-- Tier improvements extend a relay's outbound range. Consumers never bridge a gap.
R.relay=19
R.rootReach=44
function R.reach(tier:number):number return 36+8*(tier-1) end
function R.electric(rows:any,id:number):boolean
 return rows[id][7]>0 or (id>=10 and id<=12) or id==R.relay
end
function R.unlock(t:any,id:number):string?
 if id==2 and not t.generator then return "WallLocked" end
 if id>=10 and id<=12 and not t.generator then return "GovernorHint" end
 if id==R.relay and R.tier(t)==0 then return "RelayLocked" end
 return nil
end
function R.routes(t:any,buildings:any):any
 local links:any={}
 if R.tier(t)==0 then return links end
 -- Expand one hop at a time. At equal depth choose the closest source,
 -- then the lowest persistent uid. Reordering a save cannot change a route.
 local frontier:any={{uid=0,x=0,z=12,reach=R.rootReach}}
 while #frontier>0 do
  local queue:any={}
  for _,b in buildings do
   if b.off or links[b.uid]~=nil then continue end
   local best,dist=nil,math.huge
   for _,node in frontier do
    local d=(node.x-b.x)^2+(node.z-b.z)^2
    if d<=node.reach^2 and (d<dist or (d==dist and node.uid<best)) then
     best,dist=node.uid,d
    end
   end
   if best~=nil then
    links[b.uid]=best
    if b.id==R.relay then
     table.insert(queue,{uid=b.uid,x=b.x,z=b.z,reach=R.reach(b.tier)})
    end
   end
  end
  frontier=queue
 end
 return links
end
-- A resident can improve a home, utility, farm or business. Defensive
-- pieces, generators, poles and movable freight stay under player control.
function R.plot(id:number):boolean
 return (id>=6 and id<=9) or (id>=13 and id<=18)
end
function R.plotDays(tier:number):number return tier+1 end
-- Businesses can develop on their normal shift. Only a home, a water
-- source or a farm competes for a resident left over after staffing.
function R.needsWorker(id:number):boolean return R.plot(id) and id<14 end
function R.mayPrioritize(b:any):boolean
 return R.needsWorker(b.id) and b.assigned==true and b.tier<3
end
function R.workStatus(g:any,b:any):string
 if b.tier>=3 then return "ShiftTop" end
 if not b.assigned then return "ShiftWait" end
 local plot=g.plots[b.uid]
 if plot=="PlotProgress" then return "ShiftWork" end
 if plot=="PlotStaff" then return "ShiftStaff" end
 if plot=="PlotDamage" then return "ShiftHalf" end
 if b.off then return "ShiftOff" end
 return if g.reason[b.uid]=="GridLink" then "ShiftLink" else "ShiftPower"
end
function R.workForecast(t:any,night:any,b:any):string
 if b.tier>=3 then return "ShiftTop" end
 if t.day==60 or t.won then return "ShiftHalt" end
 local status=R.workStatus(night,b)
 if status=="ShiftWork" and (b.dawns or 0)+1>=R.plotDays(b.tier) then return "ShiftFinish" end
 return status
end
local function allocatePlots(g:any,t:any,buildings:any,rows:any)
 if t.day>=60 or t.won then return end
 local plots:any={}
 for _,b in buildings do
  if b.assigned and b.tier<3 and R.plot(b.id) then table.insert(plots,b) end
 end
 table.sort(plots,function(a:any,b:any)
  local left,right=a.uid==t.priority,b.uid==t.priority
  if left~=right then return left end
  return a.uid<b.uid
 end)
 for _,b in plots do
  -- The regular operator can improve their own shop. Other lots may
  -- only use people left over after production and defense staffing.
  local needsWorker=R.needsWorker(b.id)
  local key
  if not g.active[b.uid] then key=if g.reason[b.uid]=="GridStaff" then "PlotStaff" else "PlotOff"
  elseif b.hp*2<R.structureHP(t,rows,b.id,b.tier) then key="PlotDamage"
  elseif needsWorker and g.staff<=0 then key="PlotStaff"
  else
   if needsWorker then g.staff-=1 end
   table.insert(g.worksites,b)
   key="PlotProgress"
  end
  g.plots[b.uid]=key
 end
end
function R.grid(t:any,buildings:any,rows:any,tech:number):any
 local tier=R.tier(t)
 local links=R.routes(t,buildings)
 local g:any={power=0,load=0,demand=0,shortfall=0,water=0,food=if tier>=1 then 3 else 0,beds=if tier>=1 then 3 else 0,
  income=0,active={},reason={},plots={},worksites={},links=links,counts=table.create(#rows,0),staff=t.pop,tech=tech}
 local queue:any={}
 local extra=0
 for _,b in buildings do
  local id=b.id
  if b.off then continue end
  local key
  if R.electric(rows,id) then
   if tier~=0 and links[b.uid]==nil then key="GridLink"
   elseif tier==0 or (id>=10 and id<=12 and tier<2) then key="GridCold"
   elseif id==11 and t.phase==3 then key="GridNight"
   elseif id==12 and t.phase~=3 then key="GridDay"
   end
  end
  if key then g.reason[b.uid]=key continue end
  if id==10 then extra+=b.tier*6
  elseif id==11 then extra+=b.tier*5
  elseif id==12 then extra+=b.tier*4 end
  table.insert(queue,b)
 end
 g.power=R.cores[tier].power
 if tier>=2 then
  g.power=math.floor((g.power+extra)*(1+math.max(0,tech-3)*.04))+(if R.allied(t,5) then 5 else 0)
 end
 local function priority(id:number):number
  -- Balanced protects a minimum food supply, then water and housing.
  -- Defense keeps the original tower and turret priority. Explicit work
  -- orders still get first choice of both people and power.
  if t.job==1 then
   if id==13 then return -3 end
   if id==9 then return -2 end
   if id==7 then return -1 end
  end
  if t.job==2 and id>=16 and id<=18 then return id-20 end
  if t.job==3 and id==14 then return 0 end
  return id
 end
 table.sort(queue,function(a:any,b:any)
  local k1,k2=priority(a.id),priority(b.id)
  if k1==k2 then return a.uid<b.uid end
  return k1<k2
 end)
 for _,b in queue do
  local n=rows[b.id][7]
  local staffed=b.id==4 or (b.id>=14 and b.id<=18)
  if staffed and g.staff==0 then
   g.reason[b.uid]="GridStaff"
  else
   g.demand+=n
   if g.power-g.load<n then
    g.reason[b.uid]="GridLow"
   else
    g.active[b.uid]=true
    g.counts[b.id]+=b.tier
    g.load+=n
    if staffed then g.staff-=1 end
   end
  end
 end
 allocatePlots(g,t,buildings,rows)
 g.shortfall=math.max(0,g.demand-g.power)
 local s=g.counts
 g.water+=s[8]*4+s[9]*8
 g.food+=s[13]*6
 g.beds+=s[6]*3+s[7]*6+(if t.compact==2 then 2 else 0)
 g.water=math.max(0,g.water-(if t.refuge==1 then 2 else 0))
 g.support=if t.shed then math.min(g.beds,g.food,g.water) else 0
 g.happiness=math.clamp(85+5*s[15]+math.min(10,g.support-t.pop)-math.max(0,t.pop-g.support)*15,0,100)
 local open=t.market or t.claimed[3]
 local factor=if open then (if R.allied(t,7) then 2 else 1)*(if t.job==3 then 1.5 else 1) else 0
 g.rent=if open then math.min(t.pop,g.beds)*4 else 0
 g.caravan=s[14]*24*factor
 g.waterSales=math.max(0,g.water-t.pop)*2*factor
 g.wattz=if t.claimed[3] then math.floor(35*factor) else 0
 g.dividend=if R.allied(t,4) then 45 else 0
 g.income=g.rent+g.caravan+g.waterSales+g.wattz+g.dividend
 g.production=R.forgeYield(t)*(if t.job==2 then 1.5 else 1)
 return g
end
-- Preview and settlement share the same staffed, night-time counts. Rank
-- and equipment limits are personal. Payroll comes out of the leader's purse.
function R.shift(t:any,g:any,p:any,chief:boolean,craft:number):any
 local gross=35+g.income
 local contracts=0
 for _,u in t.crew do if u.paid then contracts+=1 end end
 local retained=if chief then math.min(contracts,math.floor((p.caps+gross)/R.wages)) else 0
 local wages=retained*R.wages
 local scale=g.production*(1+craft*.05)*(if t.claimed[5] then 1.3 else 1)
 local forge=g.counts[17]
 local crafted=math.floor(forge*g.production)
 local supply=math.floor(g.counts[16]*30*scale)
 if t.recipe==1 then supply+=math.floor(20*scale*forge) end
 return {caps=gross,net=gross-wages,wages=wages,guards=contracts,lost=if chief then contracts-retained else 0,
  reserve=supply,kits=g.counts[15]+(if R.allied(t,3) then 1 else 0)+(if t.compact==1 then 1 else 0),
  equipment=if t.recipe==2 then math.min(5-p.owned,crafted) else 0,
  plates=if t.recipe==3 then math.min(3-p.plates,crafted) else 0}
end
-- Use the settled night grid, before plot upgrades or new staff. The
-- caller controls whether a dawn happens (no payout on defeat or day 60).
-- The first band fills up to three vacancies. After it arrives the
-- Syndicate adds two arrivals to the normal one, subject to capacity.
R.populationLimit=30
function R.growth(t:any,g:any):any
 local room=math.min(R.populationLimit,g.support)
 local rate=if t.pop==0 or R.allied(t,7) then 3 else 1
 local delta=math.clamp(room-t.pop,-1,rate)
 local target=math.min(R.populationLimit,t.pop+rate)
 local needs=0
 local reason="ReadyGrowth"
 if t.pop==0 then reason="ReadyBand" end
 if not t.shed then reason="NeedShed"
 elseif room<t.pop or (room==t.pop and room<R.populationLimit) then
  if g.water==room then needs+=1 reason="NeedWell" end
  if g.food==room then needs+=1 reason="NeedFood" end
  if g.beds==room then needs+=1 reason="NeedBeds" end
  if needs>1 then reason="NeedMix" end
 elseif room==R.populationLimit and t.pop==room then reason="NeedLimit" end
 local population=t.pop+delta
 local salvage=math.min(10,population*2)+(if t.order==4 then #t.crew*5 else 0)+(if t.claimed[4] then 20 else 0)
 return {population=population,change=delta,capacity=room,target=target,reason=reason,
  beds=g.beds,water=g.water,food=g.food,staff=g.staff,load=g.load,power=g.power,
  shortfall=g.shortfall,caps=35+g.income,scrap=salvage}
end
-- An unpowered farm is different from a missing farm. Prefer a free
-- reconnection to suggesting that the player buy another building.
function R.advice(dawn:any,night:any,lots:any):string
 local key=dawn.reason
 local extra=nil
 local fault=nil
 for _,b in lots do
  local id=b.id
  if key=="NeedFood" and id==13 then extra="FixFarm"
  elseif key=="NeedWell" and (id==8 or id==9) then extra="FixWater"
  elseif key=="NeedBeds" and (id==6 or id==7) then extra="FixBeds"
  else continue end
  if b.off then return "FixSwitch" end
  if night.reason[b.uid]=="GridLink" then fault="FixLink"
  elseif not fault and night.reason[b.uid]=="GridLow" then fault="FixPower" end
 end
 return fault or extra or key
end
function R.night(t:any,buildings:any,rows:any,tech:number,now:any):any
 if t.phase==3 then return now end
 local dark=table.clone(t)
 dark.phase=3
 return R.grid(dark,buildings,rows,tech)
end
-- Preview exactly the same priority pass the server applies. The ghost
-- always sorts after existing buildings, including after a save import.
function R.forecast(t:any,buildings:any,rows:any,tech:number,id:number,x:number,z:number):any
 local uid=1
 for _,b in buildings do uid=math.max(uid,b.uid+1) end
 local copy=table.clone(buildings)
 table.insert(copy,{id=id,x=x,z=z,tier=1,uid=uid})
 local town=table.clone(t)
 R.prime(town,copy)
 local function evaluate(phase:number):any
  town.phase=phase
  local g=R.grid(town,copy,rows,tech)
  local oldTown=table.clone(t)
  oldTown.phase=phase
  local before=R.grid(oldTown,buildings,rows,tech)
  local lost=0
  for key in before.active do if not g.active[key] then lost+=1 end end
  local nextDay=phase==3 and t.day<60
  return {power=g.power,load=g.load,reason=g.reason[uid],lost=lost,links=g.links,active=g.active,
   growth=if nextDay then R.growth(town,g) else nil,
   previous=if nextDay then R.growth(oldTown,before) else nil}
 end
 local now=evaluate(t.phase)
 local night=if t.phase==3 then now else evaluate(3)
 return {now=now,night=night,uid=uid}
end
function R.wave(day:number,players:number,wealth:number,difficulty:number?):{string}
 local list={}
 local variety={"Scrapper","Runner","Scrapper","Brute","Spitter","Wrecker","Howler","Iron Chief"}
 local factor=if difficulty==1 then .72 elseif difficulty==3 then 1.23 else 1
 local size=math.min(79,math.ceil((7+day*.84+(players-1)*4+math.floor(wealth/6))*factor))
 for i=1,size do
  local kind=variety[1+(i-1)%math.min(#variety,2+math.ceil(day/2))]
  if day>=6 and i%11==0 then kind="Scrap Hauler" end
  if day>=15 and i%17==0 then kind="Patchwork" end
  table.insert(list,kind)
 end
 if day==2 then list[math.min(#list,5)]="Scrap Hauler" end
 if day%5==0 then table.insert(list,"Colossus") end
 if day==50 then table.insert(list,math.min(12,#list),"Warboss") end
 if day==60 then table.insert(list,"Patchwork") end
 return list
end
-- Commit a loss once. It starts another shift on the same calendar day.
-- No settlement tick, fresh caches, transport recall or faction payout.
function R.breach(t:any):boolean
 if t.won or t.phase~=3 or t.core>0 then return false end
 t.defeats+=1
 t.attempt+=1
 t.relief=false
 t.core=720
 t.scrap=math.max(35,math.floor(t.scrap*7/10))
 t.phase=1
 return true
end
function R.canInspect(t:any):boolean
 return t.day>50 and t.orders and t.readDay>50 and t.readDay<=t.day and not t.won
end
function R.finish(t:any,cleared:boolean,warlord:boolean):boolean
 -- The orders can only exist after a clean defense and Bullhorn's defeat.
 if t.won or t.phase~=3 or t.core<=0 or not cleared or (t.day==50 and not warlord) then return false end
 if t.day==60 then t.won=true else t.day+=1 t.attempt=1 t.call=0 end
 t.relief=false
 t.phase=1
 return true
end
return R

