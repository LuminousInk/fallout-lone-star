-- Run the production boss hit and spawn callbacks. Substitute empty scene
-- models and a radio log so the test doesn't need a Studio server.
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local rb=require("@lune/roblox")
local R=require("../src/shared/Rules")
local C=require("../src/shared/Catalog")
local W=require("../src/server/DialogueText")
local Siege=require("../src/server/Siege")
local services={
	ReplicatedStorage={Shared={Rules=R,Catalog=C,ActionClock=require("../src/shared/ActionClock")}},
	Debris={AddItem=function(_,model) model:Destroy() end},
}
local env={
	Vector3=rb.Vector3,CFrame=rb.CFrame,Enum=rb.Enum,RaycastParams={new=function() return {} end},
	workspace={GetServerTimeNow=function() return 10 end},
	game={GetService=function(_,name) return services[name] end},
	script={Parent={DialogueText=W,Siege=Siege,WorkerRoute={},
		Units={create=function() return rb.Instance.new("Model") end}}},
	require=function(value) return assert(value) end,
}
local Combat=luau.load(fs.readFile("src/server/Combat.luau"),{environment=env,debugName="Combat"})()
local cues={W.CallTankRats,W.CallStampede,W.CallDogBoys,W.RatsOnDeath}
local function session(t,crew,radio)
	local s={t=t,raidPlayers=crew}
	function s.all(kind,data)
		assert(kind=="Bullhorn")
		assert(data.speaker==(if #radio==3 then "TANK RATS" else "BULLHORN"))
		assert(data.text and data.text==cues[#radio+1],"Duplicate or out of order")
		table.insert(radio,data.text)
	end
	Combat.install(s)
	return s
end

local cases=0
local function check(t,crew,mode)
	local radio={}
	local s=session(t,crew,radio)
	local x,z=R.approach(t,math.pi)
	local boss=s.enemy("Warboss",rb.Vector3.new(x,0,z),0)
	local function lower(to,count)
		assert(to<boss.hp)
		s.hit(boss,boss.hp-to,nil)
		assert(#radio==count and boss.call==math.min(3,count))
	end
	if mode=="steady" then
		for i=1,3 do
			local at=math.floor(boss.maxHp*(4-i)/4)
			lower(at+1,i-1)
			lower(at,i)
		end
	elseif mode=="restore" then
		lower(math.floor(boss.maxHp*.39),2)
		local raid=Siege.validate(Siege.capture(s,{},11,10,72),t,C.enemies)
		s.clearEnemies()
		s=session(t,crew,radio)
		Siege.resume(s,raid,20,rb.Vector3.new)
		boss=nil
		for _,e in s.enemies do if e.kind=="Warboss" then boss=e end end
		assert(boss and boss.call==2 and not s.warlord)
		lower(boss.hp-1,2)
	end
	-- The burst case crosses all three thresholds and zero in one hit.
	lower(0,4)
	s.hit(boss,1,nil)
	assert(#radio==4 and s.warlord and not t.orders and s.count(0)==3)
	local seen={}
	for _,e in s.enemies do
		assert(not seen[e.kind] and e.zone==0)
		assert(math.abs(e.pos.Magnitude-R.siegeRadius(t))<.01)
		assert(not R.yardObstacle(e.pos.X,e.pos.Z,3,3))
		seen[e.kind]=true
	end
	assert(seen.Patchwork and seen["Scrap Hauler"] and seen.Howler)
	s.clearEnemies()
	cases+=1
end
for tier=0,4 do
	for crew=1,4 do
		for difficulty=1,3 do
			for _,mode in {"steady","restore","burst"} do
				local t=R.town()
				t.day,t.phase,t.reactorTier,t.difficulty=50,3,tier,difficulty
				check(t,crew,mode)
			end
		end
	end
end
print("PASS boss calls, threshold order, interrupted raid and clear reinforcement positions",cases)

-- Put a single model almost on the south feeder. A defender by the bridge
-- can intervene, but the whole party waiting at spawn cannot draw it away.
local function feeder(defenderZ,down)
	local t=R.town()
	t.phase=3
	local s=session(t,1,{})
	s.runtime={a={deployed=true,down=down}} s.people={a=R.player()} s.leader="a" s.b={}
	s.root=function() return {Position=rb.Vector3.new(R.feeder.x,3,defenderZ)} end
	local struck
	s.damageBuilding=function(b,n) assert(not b and n>0) struck="feeder" end
	s.hurt=function(pl,n) assert(pl=="a" and n>0) struck="defender" end
	local unit=s.enemy("Scrapper",rb.Vector3.new(R.feeder.x,0,R.feeder.z+5),0)
	local pad=rb.Instance.new("Part")
	pad.Parent=unit.m unit.m.PrimaryPart=pad
	unit.cool=-1
	s.tickFight(.1)
	s.clearEnemies()
	return struck
end
assert(feeder(36)=="feeder" and feeder(13)=="defender" and feeder(13,12)=="feeder")
print("PASS south feeder target selection, nearby defender and downed defender")
