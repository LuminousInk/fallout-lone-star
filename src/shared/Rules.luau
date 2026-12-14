--!strict
local R={}
function R.player():any
 return {stats={3,3,3,3,3,3,3},points=7,perks=table.create(12,false),level=1,xp=0,perkPoints=0,caps=95,bag=0,
 weapon=1,owned=1,mags={10,24,6,16,5},reserve=80,meds=2,armor=false,plates=0,kills=0}
end
function R.town():any
 return {day=1,phase=1,core=1200,maxCore=1200,scrap=85,pop=2,faction=0,claimed={true,false,false,false,false,false,false},
  crew={},order=3,job=1,recipe=1,frame=false,frameTier=0,defeats=0,units=0}
end
function R.capacity(p:any):number return 38+p.stats[1]*6+(if p.perks[1] then 40 else 0)+(if p.armor then 70 else 0) end
function R.health(p:any):number return 88+p.stats[3]*9+(if p.perks[4] then 35 else 0) end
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
 return math.max(1,math.ceil(base*(1-p.stats[4]*.03-(if p.perks[5] then .15 else 0))))
end
function R.cost(p:any,base:number):number return math.ceil(base*(if p.perks[6] then .8 else 1)) end
function R.dim(row:any,r:number):(number,number)
 if r%2==1 then return row[3],row[2] end
 return row[2],row[3]
end
function R.legal(rows:any,buildings:any,id:number,x:number,z:number,r:number):(boolean,string)
 local w,d=R.dim(rows[id],r)
 if x*x+z*z>74*74 then return false,"Place inside the 74 stud town boundary" end
 if math.abs(x)<10+w/2 and math.abs(z)<10+d/2 then return false,"Keep clear of the reservoir" end
 if math.abs(x)<6+w/2 and math.abs(z-36)<6+d/2 then return false,"Arrival point" end
 for _,b in buildings do
  local a,c=R.dim(rows[b.id],b.r)
  if math.abs(x-b.x)<(w+a)/2 and math.abs(z-b.z)<(d+c)/2 then return false,"Occupied footprint" end
 end
 return true,"Place"
end
function R.grid(t:any,buildings:any,rows:any,tech:number):any
 local g:any={power=0,load=0,demand=0,water=2,food=2,beds=2,income=0,active={},counts=table.create(18,0),staff=t.pop}
 local total=table.create(18,0)
 for _,b in buildings do if not b.off then total[b.id]+=b.tier end end
 g.power=math.floor((6*total[10]+(if t.phase==4 then 4*total[12] else 5*total[11]))*(1+tech*.04))+(if t.faction==2 then 5 else 0)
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
 g.beds+=s[6]*3+s[7]*6
 g.support=math.min(g.beds,g.food,g.water)
 g.happiness=math.clamp(85+5*s[15]+math.min(10,g.support-t.pop)-math.max(0,t.pop-g.support)*15,0,100)
 g.income=math.floor(math.min(t.pop,g.beds)*4+(s[14]*24+(if t.claimed[3] then 35 else 0)+math.max(0,g.water-t.pop)*2)*(if t.faction==3 then 2 else 1)*(if t.job==3 then 1.5 else 1))
 g.production=(if t.faction==2 then 2 else 1)*(if t.job==2 then 1.5 else 1)
 return g
end
function R.wave(day:number,players:number,wealth:number):{string}
 local list={}
 local variety={"Scrapper","Runner","Scrapper","Brute","Spitter","Wrecker","Howler","Iron Chief"}
 for i=1,math.min(80,5+day*3+(players-1)*4+math.floor(wealth/6)) do
  table.insert(list,variety[1+(i-1)%math.min(#variety,2+day)])
 end
 if day%5==0 then table.insert(list,"Colossus") end
 return list
end
return R

