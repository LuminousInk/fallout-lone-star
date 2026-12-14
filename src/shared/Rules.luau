--!strict
local R={}
function R.player():any
 return {class=0,spoken=false,stats={3,3,3,3,3,3,3},points=7,perks=table.create(12,false),level=1,xp=0,perkPoints=0,caps=95,bag=0,
 weapon=1,owned=1,mags={10,24,6,16,5},reserve=80,meds=2,armor=false,plates=0,kills=0}
end
function R.town():any
 return {day=1,cycle=3,phase=1,core=1200,maxCore=1200,scrap=22,pop=0,faction=0,allies=0,sponsored=0,pactDays=table.create(7,0),claimed={true,false,false,false,false,false,false},
  name="",folio=0,flagBase=1,flagInk=2,flagMark=1,difficulty=2,won=false,awake=false,shed=false,generator=false,
  reactorTier=0,shelterDay=0,powerDay=0,firstBand=0,pledgeDay=0,orders=false,readDay=0,refuge=0,refugeDay=0,dropX=140,dropZ=153,
  buggy=false,truck=false,market=false,compact=0,compactDay=0,
  crew={},order=3,job=1,recipe=1,frame=false,frameTier=0,defeats=0,units=0}
end
local pairsById={4,6,5,1,3,2,4}
local function bit(id:number):number return bit32.lshift(1,id-1) end
function R.allied(t:any,id:number):boolean return bit32.btest(t.allies,bit(id)) end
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
 -- Wells protects an existing corporate contract, otherwise takes the water market first.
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
function R.maxCore(t:any):number
 return (if t.shed then 18 else 12)*(if R.allied(t,1) then 140 else 100)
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
function R.cost(p:any,base:number):number return math.ceil(base*(if p.class==5 then .85 else 1)*(if p.perks[6] then .8 else 1)) end
function R.dim(row:any,r:number):(number,number)
 if r%2==1 then return row[3],row[2] end
 return row[2],row[3]
end
-- Nil radius is reserved for validating the original 74-unit save format.
function R.legal(rows:any,buildings:any,id:number,x:number,z:number,r:number,radius:number?,boundary:string?):(boolean,string)
 local w,d=R.dim(rows[id],r)
 if radius then
  if (math.abs(x)+w/2)^2+(math.abs(z)+d/2)^2>radius^2 then return false,boundary or "radius" end
  -- Keep the approach to the interchange and the western service strip open.
  if (math.abs(x-90)<17+w/2 and math.abs(z-80)<16+d/2)
   or (math.abs(x+92)<12+w/2 and math.abs(z+12)<23+d/2) then return false,"Inside the roundhouse reserve" end
 elseif x*x+z*z>74*74 then return false,"Place inside the 74 stud town boundary" end
 if math.max(0,math.abs(x)-w/2)^2+math.max(0,math.abs(z-12)-d/2)^2<17^2 then return false,"Keep the turntable clear" end
 local wellSite=radius~=nil and id==8 and math.abs(x)==19 and z==3
 if not wellSite and z-d/2<6 and z+d/2> -45 and math.abs(x)<54+w/2 then return false,"Inside the roundhouse reserve" end
 if math.abs(math.abs(x)-57)<6+w/2 and z-d/2<43 and z+d/2> -19 then return false,"Derailed cars" end
 if math.abs(math.abs(x)-32)<5+w/2 and math.abs(z-38)<8+d/2 then return false,"Vehicle yard" end
 if math.abs(x+24)<6+w/2 and math.abs(z-21)<6+d/2 then return false,"Trader pitch" end
 if math.abs(x-12)<4+w/2 and math.abs(z-24)<4+d/2 then return false,"Flagstaff" end
 if math.abs(x)<6+w/2 and math.abs(z-36)<6+d/2 then return false,"Arrival point" end
 for _,b in buildings do
  local a,c=R.dim(rows[b.id],b.r)
  if math.abs(x-b.x)<(w+a)/2 and math.abs(z-b.z)<(d+c)/2 then return false,"Occupied footprint" end
 end
 return true,"Place"
end
function R.grid(t:any,buildings:any,rows:any,tech:number):any
 local tier=R.tier(t)
 local g:any={power=0,load=0,demand=0,water=0,food=if tier>=1 then 3 else 0,beds=if tier>=1 then 3 else 0,income=0,active={},counts=table.create(18,0),staff=t.pop}
 local total=table.create(18,0)
 for _,b in buildings do if not b.off then total[b.id]+=b.tier end end
 g.power=R.cores[tier].power
 if tier>=2 then
  local extra=6*total[10]+(if t.phase==3 then 4*total[12] else 5*total[11])
  g.power=math.floor((g.power+extra)*(1+math.max(0,tech-3)*.04))+(if R.allied(t,5) then 5 else 0)
 end
 local queue={}
 for _,b in buildings do if not b.off then table.insert(queue,b) end end
 table.sort(queue,function(a:any,b:any)
   local k1,k2=a.id,b.id
   if t.job==2 then if k1>=16 then k1-=20 end if k2>=16 then k2-=20 end end
   if t.job==3 then if k1==14 then k1=0 end if k2==14 then k2=0 end end
   if k1==k2 then return a.uid<b.uid end
   return k1<k2
 end)
 for _,b in queue do
  local n=rows[b.id][7]
  g.demand+=n
  local staffed=b.id==4 or b.id>=14
  if g.power-g.load>=n and (not staffed or g.staff>0) then
   g.active[b.uid]=true
   g.counts[b.id]+=b.tier
   g.load+=n
   if staffed then g.staff-=1 end
  end
 end
 local s=g.counts
 g.water+=s[8]*4+s[9]*8
 g.food+=s[13]*6
 g.beds+=s[6]*3+s[7]*6+(if t.compact==2 then 2 else 0)
 g.water=math.max(0,g.water-(if t.refuge==1 then 2 else 0))
 g.support=if t.shed then math.min(g.beds,g.food,g.water) else 0
 g.happiness=math.clamp(85+5*s[15]+math.min(10,g.support-t.pop)-math.max(0,t.pop-g.support)*15,0,100)
 g.income=if t.market or t.claimed[3] then math.floor(math.min(t.pop,g.beds)*4+(s[14]*24+(if t.claimed[3] then 35 else 0)+math.max(0,g.water-t.pop)*2)*(if R.allied(t,7) then 2 else 1)*(if t.job==3 then 1.5 else 1)) else 0
 if R.allied(t,4) then g.income+=45 end
 g.production=(if t.generator and R.allied(t,5) then 2 else 1)*(if t.job==2 then 1.5 else 1)
 return g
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
function R.finish(t:any,cleared:boolean,warlord:boolean):boolean
 -- The orders can only exist after a clean defense and Bullhorn's defeat.
 if t.won or t.phase~=3 or t.core<=0 or not cleared or (t.day==50 and not warlord) then return false end
 if t.day==60 then t.won=true else t.day+=1 end
 t.phase=1
 return true
end
return R

