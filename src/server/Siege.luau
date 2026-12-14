--!strict
-- A raid is checkpointed independently of its scene models. Only the siege
-- lane is durable. Patrols and zone guards still follow district ownership.
local Siege={}

function Siege.health(t:any,kind:string,row:any,crew:number):number
	local hp=math.floor(row[1]*(1+math.min(3,(t.day-1)*.041))*({.77,1,1.24})[t.difficulty])
	if kind=="Warboss" then hp=math.floor(hp*(1+.45*(crew-1))) end
	return hp
end

function Siege.capture(s:any,pending:{string},spawnAt:number,now:number):any
	if s.t.phase~=4 or s.t.won then return nil end
	local live={}
	for _,e in s.enemies do
		if e.zone==0 and e.hp>0 then
			table.insert(live,{kind=e.kind,x=e.pos.X,z=e.pos.Z,hp=e.hp,call=e.call,
				wait=math.clamp(e.cool-now,0,1.35)})
		end
	end
	return {crew=s.raidPlayers,defeated=s.warlord==true,pending=table.clone(pending),
		live=live,wait=math.clamp(spawnAt-now,0,3)}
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
	assert(t.phase==4 and not t.won and type(raw)=="table" and type(raw.defeated)=="boolean","raid phase")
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
	return {crew=crew,pending=pending,live=live,defeated=raw.defeated,wait=number(raw.wait,0,3)}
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
