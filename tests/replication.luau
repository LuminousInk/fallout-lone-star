-- No Studio or networking required. JSON sizes are a reproducible payload
-- comparison, not Roblox wire traffic. Include periodic full snapshots.
local fs=require("@lune/fs")
local serde=require("@lune/serde")
local Stream=require("../src/shared/StateStream")
local R=require("../src/shared/Rules")
local C=require("../src/shared/Catalog")
local function json(v) return serde.encode("json",v) end
local function check(a,b)
	if a==b then return end
	assert(type(a)=="table" and type(b)=="table","mismatch "..tostring(a).." "..tostring(b))
	for k,v in a do check(v,b[k]) end
	for k in b do assert(a[k]~=nil,"unexpected field "..k) end
end
local t=R.town()
local missing={}
local baseline={buildings={{uid=1}}}
assert(Stream.decode(missing,{full=baseline,seq=1})==baseline)
assert(Stream.decode(missing,{seq=2,clear={"buildings"},rows={{1,{uid=2}}}})==nil)
assert(missing.seq==1 and missing.last==baseline and missing.last.buildings[1].uid==1)
assert(Stream.decode(missing,{seq=3,full={buildings={}}}))
assert(Stream.decode(missing,{seq=4,clear={"buildings"}}))
assert(Stream.decode(missing,{seq=5,drop={1}})==nil and missing.seq==4)
assert(Stream.decode(missing,{seq=6,full=baseline})==baseline)
-- Exercise the three possible update types exactly on refresh packet 120.
for offset=0,2 do
	local w,r={},{}
	local v={buildings={{id=1,uid=1,off=false},{id=8,uid=2,off=false}}}
	for seq=1,119-offset do
		check(v,Stream.decode(r,Stream.encode(w,v)))
	end
	for action=1,3 do
		if action==3 then table.remove(v.buildings,2) else v.buildings[2].off=action==1 end
		local packet=Stream.encode(w,v)
		if packet.seq==120 then assert(packet.full and not packet.rows and not packet.drop)
		elseif action==3 then assert(packet.drop[1]==2)
		else assert(packet.rows[1][1]==2 and packet.rows[1][2].off==(action==1)) end
		check(v,Stream.decode(r,serde.decode("json",json(packet))))
	end
end
t.day=47 t.phase=3 t.shed=true t.generator=true t.claimed[5]=true t.pop=22 t.reactorTier=4
local town={buildings={},town=t,p=R.player(),progress={0,1,2,3,0,3,4,3,6},arrival=54,
	hp=115,clock=0,ready=false,deployed=true,online={},grid={power=64,load=49,water=22},
	decisions={{day=2,choice=2,options={"a","b"}}},objective={title="test"},leader=true}
for z=6,116,4 do
	for x=-112,112,12 do
		if #town.buildings>=90 then break end
		if R.legal(C.buildings,town.buildings,1,x,z,0,R.radius(t)) then
			local uid=#town.buildings+1
			table.insert(town.buildings,{id=1,uid=uid,tier=1,r=0,hp=C.buildings[1][5],x=x,z=z,off=false})
			table.insert(town.online,uid)
		end
	end
end
assert(#town.buildings==90)
local function test(mode)
	local server,client={},{}
	local raw,encoded,fullCount,idle,small=0,0,0,0,0
	local sample
	for frame=1,360 do
		if mode=="mixed" then
			if frame%3==0 then
				local b=town.buildings[1+frame%89]
				b.hp-=2 b.off=not b.off
				town.online[frame%88+1]+=100
			end
			if frame%5==0 then town.p.mags[1]=(town.p.mags[1]+1)%10 end
			if frame%17==0 then t.core-=1 end
			if frame==61 then town.car={name="Truck",cargo=3} end
			if frame==64 then town.car=nil end
			if frame==100 then town.decisions[1].choice=1 end
   if frame==115 then town.progress[8]=0 end
   if frame==116 then t.claimed[8]=true end
   if frame==119 then town.progress[9]=0 end
   if frame==120 then t.claimed[9]=true t.scrap+=60 end
			if frame==220 then table.remove(town.buildings,4) end
			if frame==225 then table.insert(town.buildings,{uid=93,x=0,z=0,id=1,hp=65,off=true,r=0,tier=1}) end
			if frame==257 then t.crew[1]={kind="Medic",paid=false} end
			if frame==300 then town.ending={"test"} end
			if frame==301 then town.ending=nil t.crew={} end
		end
		local packet=Stream.encode(server,town)
		local payload=json(packet)
		raw+=#json(town)
		encoded+=#payload
		local restored=Stream.decode(client,serde.decode("json",payload))
		if packet.full then fullCount+=1 end
		if frame==1 then sample=restored end
		if frame==220 and mode=="mixed" then assert(packet.drop[1]==4 and #payload<1100) end
		if frame==2 then idle=#payload assert(idle<32) end
		if frame==3 and mode=="mixed" then
			small=#payload
			assert(#packet.rows==1 and not packet.set.buildings and not packet.set.decisions)
		end
		check(town,restored)
	end
	assert(fullCount==4 and encoded<raw*.13)
	assert(#sample.buildings==90 and sample.buildings[4].uid==4 and sample.decisions[1].choice==2)
	assert(sample.buildings[4].hp==C.buildings[1][5] and not sample.town.crew[1])
	-- A missing baseline or skipped frame must not display a partial state.
	assert(not Stream.decode({},Stream.encode(server,town)))
	assert(not Stream.decode(client,Stream.encode(server,town)))
	local full=Stream.encode(server,town,true)
	check(town,Stream.decode(client,full))
	check(town,Stream.decode(client,Stream.encode({},town)))
	return {frames=360,originalBytes=raw,streamBytes=encoded,fullFrames=fullCount,idleBytes=idle,oneDamagedAndOnlineChanged=small}
end
-- Ordered removal plus replacement, mass destruction, a fresh layout and
-- exact reconstruction after a gap. All snapshots survive serialization.
local original=town.buildings
town.buildings={}
math.randomseed(98123)
local writer,reader,uid={},{},200
for i=1,400 do
	if i%50==0 then table.clear(town.buildings) end
	for _=1,math.random(0,4) do
		if #town.buildings>0 then table.remove(town.buildings,math.random(1,#town.buildings)) end
	end
	for _=1,math.random(0,5) do
		uid+=1
		table.insert(town.buildings,math.random(1,#town.buildings+1),{uid=uid,id=1,hp=200,tier=1,off=false})
	end
	local packet=Stream.encode(writer,town)
	check(town,Stream.decode(reader,serde.decode("json",json(packet))))
end
town.buildings=original
local data={fixture="90 structures. JSON comparison for one recipient, not measured network traffic.",idle=test("idle")}
data.mixed=test("mixed")
print("PASS replication",json(data))
fs.writeFile("build/stream.json",serde.encode("json",data,true).."\n")
