--!strict
-- A raid is checkpointed independently of its scene models. Only the siege
-- lane is durable. Patrols and zone guards still follow district ownership.
local Siege={}

function Siege.horns(hp:number,maximum:number):number
	if hp*4<=maximum then return 3 end
	if hp*2<=maximum then return 2 end
	if hp*4<=maximum*3 then return 1 end
	return 0
end

-- Spread the remaining queue across the night. A full lane pauses spawning,
-- and a late wave can run past the clock until every unit has been cleared.
function Siege.gap(seconds:number,remaining:number):number
	return math.clamp(seconds/math.max(remaining,1),.6,36)
end

-- Index from the tail. After removing an arrival (or resuming the same
-- save with a different crew) every remaining entry keeps its lane.
-- The armored column always uses the widest, central approach.
function Siege.bearing(t:any,kind:string,left:number):(number,number)
 if kind=="Warboss" or kind=="Scrap Hauler" then return 3,math.pi end
 local seed=(t.day*71+(t.attempt or 1)*133+t.difficulty*97)%65521
 local mix=bit32.bxor(seed*38117,left*79843)
 mix=bit32.bxor(mix,bit32.rshift(mix,7),bit32.lshift(mix,9))
 local roads=math.min(5,2+math.floor(t.day/12))
 local lane=(seed+((mix%roads)*3))%5
 local f=.08+(bit32.rshift(mix,5)%997)*.84/997
 return lane+1,(lane+f)*2*math.pi/5
end

function Siege.forecast(t:any,pending:{string},rules:any):any
 if t.phase==1 or t.won or not rules.allied(t,2) or #pending==0 then return nil end
 local scan:any={counts={0,0,0,0,0},total=#pending}
 for i,kind in pending do
  local lane,angle=Siege.bearing(t,kind,#pending-i+1)
  scan.counts[lane]+=1
  if i==1 then
   local x,z=rules.approach(t,angle)
   scan.first=lane scan.x=x scan.z=z
   scan.degrees=math.round(90+math.deg(math.atan2(z,x)))%360
  end
 end
 return scan
end

function Siege.health(t:any,kind:string,row:any,crew:number):number
	local hp=math.floor(row[1]*(1+math.min(3,(t.day-1)*.041))*({.77,1,1.24})[t.difficulty])
	if kind=="Warboss" then hp=math.floor(hp*(1+.45*(crew-1))) end
	return hp
end

function Siege.capture(s:any,pending:{string},spawnAt:number,now:number,seconds:number?):any
	if s.t.phase~=3 or s.t.won then return nil end
	local live={}
	for _,e in s.enemies do
		if e.zone==0 and e.hp>0 then
			table.insert(live,{kind=e.kind,x=e.pos.X,z=e.pos.Z,hp=e.hp,call=e.call,
				wait=math.clamp(e.cool-now,0,1.35)})
		end
	end
	return {crew=s.raidPlayers,defeated=s.warlord==true,pending=table.clone(pending),
		live=live,wait=math.clamp(spawnAt-now,0,36),seconds=math.clamp(seconds or 0,0,180)}
end

-- Reject holes, NaN, invalid kinds and impossible boss states. Rebuild
-- whitelisted rows only. The caller runs this inside the save codec's pcall.
local function number(x:any,lo:number,hi:number,integral:boolean?):number
	assert(type(x)=="number" and x>=lo and x<=hi and (not integral or x%1==0),"raid value")
	return x
end
local function count(rows:any,limit:number):number
	assert(type(rows)=="table","raid list")
	local n=0
	for k in rows do
		number(k,1,limit,true)
		n+=1
	end
	assert(n==#rows,"sparse raid")
	return n
end
function Siege.validate(raw:any,t:any,types:any):any
	if raw==nil then return nil end -- Legacy FLS2 campaigns lack checkpoints.
	assert(t.phase==3 and not t.won and type(raw)=="table" and type(raw.defeated)=="boolean","raid phase")
	local crew=number(raw.crew,1,4,true)
	local n=count(raw.pending,81)
	local m=count(raw.live,21) -- up to 18 regular spawns plus three boss calls
	assert(n+m<=84,"raid size")
	local boss=if raw.defeated then 1 else 0
	local function kind(value:any):string
		assert(type(value)=="string" and types[value] and value~="Collector","raid kind")
		if value=="Warboss" then boss+=1 end
		return value
	end
	local pending,live={},{}
	for i=1,n do pending[i]=kind(raw.pending[i]) end
	for i=1,m do
		local row=raw.live[i]
		local id=kind(row.kind)
		local max=Siege.health(t,id,types[id],crew)
		live[i]={kind=id,x=number(row.x,-512,512),z=number(row.z,-512,512),
			hp=number(row.hp,1,max,true),call=number(row.call,0,if id=="Warboss" then 3 else 0,true),
			wait=number(row.wait,0,1.35)}
	end
	assert(boss==(if t.day==50 then 1 else 0),"raid boss")
	return {crew=crew,pending=pending,live=live,defeated=raw.defeated,wait=number(raw.wait,0,36),
		seconds=if raw.seconds==nil then 0 else number(raw.seconds,0,180)}
end

function Siege.resume(s:any,raid:any,now:number,vec:any):({string},number)
	s.raidPlayers=raid.crew
	s.warlord=raid.defeated
	for _,row in raid.live do
		local e=s.enemy(row.kind,vec(row.x,0,row.z),0)
		e.hp,e.call,e.cool=row.hp,row.call,now+row.wait
		e.m:SetAttribute("Health",e.hp)
	end
	return table.clone(raid.pending),now+raid.wait
end
return table.freeze(Siege)
