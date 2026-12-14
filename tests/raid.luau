-- Exercise the production FLS2 codec with real wave data, including a cold
-- server restore before any of the four original players has deployed.
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local serde=require("@lune/serde")
local rb=require("@lune/roblox")
local R=require("../src/shared/Rules")
local C=require("../src/shared/Catalog")
local Siege=require("../src/server/Siege")
local Stock=require("../src/server/Stock")
local Fleet=luau.load(fs.readFile("src/server/Fleet.luau"),{environment={CFrame=rb.CFrame},debugName="Fleet"})()
local shared={Rules=R,Catalog=C}
function shared:WaitForChild(k) return self[k] end
local services={RunService={IsStudio=function() return true end},ReplicatedStorage={Shared=shared,WaitForChild=shared.WaitForChild},
 HttpService={JSONEncode=function(_,v) return serde.encode("json",v) end,JSONDecode=function(_,v) return serde.decode("json",v) end}}
local env={game={GetService=function(_,k) return services[k] end},script={Parent={Siege=Siege,Stock=Stock,Fleet=Fleet}},require=function(v) return v end}
local Saves=luau.load(fs.readFile("src/server/Saves.luau"),{environment=env,debugName="Saves"})()
local function session(day,crew)
	local t=R.town()
	t.day=day t.phase=3
	local s={t=t,raidPlayers=crew,enemies={},runtime={},warlord=false}
	function s.enemy(kind,pos,zone)
		local max=Siege.health(t,kind,C.enemies[kind],s.raidPlayers)
		local e={m={SetAttribute=function(self,key,value) self[key]=value end},
			kind=kind,pos=pos,zone=zone,call=0,cool=0,hp=max,maxHp=max}
		table.insert(s.enemies,e)
		return e
	end
	return s
end
local function cycle(s,pending)
	local snap=Siege.capture(s,pending,51.375,50,104.25)
	local people={}
	for i=1,s.raidPlayers do people[tostring(i)]=R.player() end
	local stock=Stock.fresh(s.t,10000+s.t.day)
	assert(Stock.open(stock,8) and Stock.collect(stock,1,people["1"],70))
	local save={town=s.t,people=people,buildings={},raid=snap,stock=stock}
	local code,err=Saves.encode(save)
	assert(code,err)
	local restored=assert(Saves.decode(code))
	assert(Stock.taken(restored.stock,1) and not Stock.crate(restored.stock,8))
	assert(not Stock.collect(restored.stock,1,people["1"],70))
	local expected=assert(Stock.collect(table.clone(stock),8,people["1"],70))
	local found=assert(Stock.collect(restored.stock,8,people["1"],70))
	assert(found.scrap==expected.scrap and found.rare==expected.rare and found.caps==expected.caps)
	assert(restored.raid.seconds==104.25)
	local runtime=session(s.t.day,1)
	local queue,at=Siege.resume(runtime,restored.raid,100,rb.Vector3.new)
	assert(runtime.raidPlayers==s.raidPlayers and runtime.warlord==s.warlord)
	assert(at==101.375 and #queue==#pending and table.concat(queue,"/")==table.concat(pending,"/"))
	assert(#runtime.enemies==#snap.live)
	for i,row in snap.live do
		local e=runtime.enemies[i]
		assert(e.m.Health==row.hp and e.hp==row.hp and e.call==row.call and e.cool==100+row.wait)
		assert(e.kind==row.kind and e.pos.X==row.x and e.pos.Z==row.z and e.hp<=e.maxHp)
	end
	return save,runtime,queue
end
local s=session(30,4)
local queue=R.wave(30,4,54,2)
local initial=#queue
for _=1,math.floor(.6*initial) do table.remove(queue,1) end
local remaining=#queue
for i=1,6 do
	local e=s.enemy(table.remove(queue,1),rb.Vector3.new(52+i*.5,0,-6),0)
	e.hp-=13 e.cool=50.625
end
s.enemy("Collector",rb.Vector3.zero,8)
local save,resumed,pending=cycle(s,queue)
assert(#pending+#resumed.enemies==remaining and remaining<initial)
local old=table.clone(save)
old.raid=nil
old.stock=nil
local legacyCode=Saves.decode(assert(Saves.encode(old)))
assert(not legacyCode.raid and not legacyCode.stock)
local function reject(record,mutate)
	local data=serde.decode("json",serde.encode("json",record))
	mutate(data)
	assert(not Saves.encode(data))
end
for legacy=1,4 do
	local legacyTown=table.clone(save.town)
	legacyTown.cycle=nil legacyTown.phase=legacy
	local migrated=Saves.decode(assert(Saves.encode({town=legacyTown,buildings={},people=save.people})))
	assert(migrated.town.phase==math.max(1,legacy-1) and migrated.town.cycle==3)
end
local early=table.clone(save)
early.raid=table.clone(save.raid)
early.raid.seconds=nil
assert(Saves.decode(assert(Saves.encode(early))).raid.seconds==0)
reject(save,function(r) r.raid.seconds=181 end)
reject(save,function(r) r.stock.day-=1 end)
reject(save,function(r) r.stock.taken=3 end)
reject(save,function(r) r.stock.taken=2^31 end)
reject(save,function(r) r.stock.opened=1 end)
reject(save,function(r) r.stock.taken=128 r.stock.opened=0 end)
reject(save,function(r) r.stock.locks=0 end)
reject(save,function(r) r.stock.seed=0 end)
reject(save,function(r) r.stock.seed=.5 end)
reject(save,function(r) r.preparation=2 end)
for phase=1,2 do
	local prep=table.clone(old)
	prep.town=table.clone(old.town)
	prep.town.phase=phase
	for _,seconds in {0,37.25,C.seconds[phase]} do
		prep.preparation=seconds
		local loaded=Saves.decode(assert(Saves.encode(prep)))
		assert(loaded.preparation==seconds and loaded.town.phase==phase)
	end
	reject(prep,function(r) r.preparation+=1 end)
	reject(prep,function(r) r.preparation=-1 end)
end
reject(save,function(r) r.raid.seconds=-1 end)
reject(save,function(r) r.raid.wait=37 end)
reject(save,function(r) r.town.cycle=4 end)
reject(save,function(r) r.raid.crew=5 end)
reject(save,function(r) r.raid.live[1].kind="Collector" end)
reject(save,function(r) r.raid.live[1].hp=999999 end)
reject(save,function(r) r.raid.live[1].x=-1000 end)
reject(save,function(r) r.raid.pending[1]="Warboss" end)
reject(save,function(r) r.raid.live[1].call=3 end)
reject(save,function(r) r.raid.pending=table.create(82,"Runner") end)
reject(save,function(r) r.town.phase=1 end)
for d=1,60 do
	for team=1,4 do
		local a=session(d,team)
		local list=R.wave(d,team,90,2)
		cycle(a,list)
		if d==50 then
			local index=assert(table.find(list,"Warboss"))
			table.remove(list,index)
			local boss=a.enemy("Warboss",rb.Vector3.new(-98.5,0,64),0)
			boss.hp=math.floor(.52*boss.maxHp) boss.call=2
			local mid,loaded=cycle(a,list)
			assert(loaded.enemies[1].maxHp==boss.maxHp and loaded.enemies[1].call==2)
			reject(mid,function(r) r.raid.defeated=true end)
			reject(mid,function(r) r.raid.live={} end)
			reject(mid,function(r) r.raid.live[1].call=4 end)
			a.warlord=true table.clear(a.enemies)
			local _,cleared=cycle(a,{})
			assert(R.finish(cleared.t,true,cleared.warlord) and cleared.t.day==51 and not cleared.t.orders)
		end
	end
end
local last=session(60,4)
local _,cleared=cycle(last,{})
assert(R.finish(cleared.t,true,false) and cleared.t.won)
assert(Siege.capture(cleared,{},0,0)==nil)
print("PASS FLS2 raid checkpoints, 240 wave starts, legacy fallback, day 50 gating and victory",initial,remaining)
-- A loaded truck remains out on the road after a cold restore. A different
-- campaign must not inherit its cargo, its riders, or its fuel state.
local stored=table.clone(old)
stored.town=table.clone(old.town)
stored.town.truck,stored.town.buggy=true,true
stored.people={["-2"]=R.player()}
local person=stored.people["-2"]
R.origin(person,9)
person.resumeHp=32
person.returning=true
local truck={key="truck",home=rb.CFrame.new(32,0,36),cf=rb.CFrame.new(112,0,57)*rb.CFrame.Angles(0,-1.25,0),
	fuel=7.125,condition=16,cargo=47,driver="Alice",passenger="Ben",turn=1,throttle=1,speed=22,last=1,
	m={PivotTo=function(self,at) self.pos=at end}}
local buggy={key="buggy",cf=rb.CFrame.new(-32,0,38),fuel=100,condition=100,cargo=0}
stored.fleet=Fleet.capture({truck,buggy},stored.town)
local valid=assert(Saves.decode(assert(Saves.encode(stored))))
assert(valid.people["-2"].resumeHp==32 and not valid.people["-2"].returning)
Fleet.leave(truck,"Alice")
assert(truck.driver=="Ben" and not truck.passenger and truck.throttle==0 and truck.speed==0 and not truck.last)
local before=truck.cf
Fleet.restore(truck,nil)
assert(not truck.driver and not truck.passenger and truck.cf==truck.home and truck.cargo==0 and truck.fuel==100)
Fleet.restore(truck,valid.fleet)
assert((truck.cf.Position-before.Position).Magnitude<.01 and truck.cf.LookVector:Dot(before.LookVector)>.999)
assert(truck.m.pos==truck.cf and truck.cargo==47 and truck.fuel==7.125 and truck.condition==16)
reject(stored,function(r) r.people["-2"].resumeHp=9999 end)
reject(stored,function(r) r.fleet.truck.cargo=-5 end)
reject(stored,function(r) r.fleet.truck.cargo=.1 end)
reject(stored,function(r) r.fleet.truck.x=424 end)
reject(stored,function(r) r.fleet.truck.fuel=101 end)
reject(stored,function(r) r.fleet.buggy.cargo=1 end)
reject(stored,function(r) r.fleet.version=2 end)
reject(stored,function(r) r.town.truck=false end)
assert(not legacyCode.fleet)
print("PASS returning HP, vehicle handoff, cargo, fuel, wear, pose and legacy reset")
local stock={scrap=7}
local pack={bag=80}
assert(Fleet.load(buggy,pack) and pack.bag==80 and buggy.cargo==0)
assert(not Fleet.load(truck,pack) and truck.cargo==100 and pack.bag==27)
assert(Fleet.unload(truck,stock)==0 and stock.scrap==7)
truck.driver=nil truck.passenger=nil truck.cf=truck.home
assert(Fleet.unload(truck,stock)==100 and Fleet.unload(truck,stock)==0 and stock.scrap==107)
assert(Fleet.load(truck,pack) and pack.bag==0 and truck.cargo==27)
truck.cargo=165 pack.bag=3
assert(not Fleet.load(truck,pack) and truck.cargo==165 and pack.bag==3)
stock.won=true
assert(Fleet.unload(truck,stock)==0 and truck.cargo==165)
stock.won=false
assert(Fleet.unload(truck,stock)==165 and stock.scrap==272)
print("PASS cargo capacity, excess in pack, old loads, no-driver deposit, victory freeze")
