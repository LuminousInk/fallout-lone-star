--!strict
-- Crew leadership is temporary. The save always belongs to the original owner.
local Party = {}
-- Preserve only the durable character. Never carry a Player instance,
-- action timer, prompt or vote into the next connection.
function Party.recovery(p:any)
	p.bag=math.floor(p.bag*.6)
	p.reserve=math.max(20,p.reserve)
end
function Party.archive(p:any,q:any):any
	local copy=table.clone(p)
	if q.down then
		-- The server won't have a body to revive after a disconnect. Use
		-- the normal return-to-yard cost, exactly once, on the saved copy.
		Party.recovery(copy)
	elseif p.class>0 then
		copy.resumeHp=q.hp
	end
	return copy
end
function Party.depart(s:any,pl:any)
	local q=s.runtime[pl]
	local saved=Party.archive(s.people[pl],q)
	-- This bit stays in memory. The save codec drops it so a cold server
	-- still waits for the crew to press Resume before starting its clock.
	saved.returning=q.deployed==true
	s.offline[tostring(pl.UserId)]=saved
	s.runtime[pl],s.people[pl],s.votes[pl]=nil,nil,nil
end
function Party.profile(s:any,pl:any,rules:any,now:number)
	local key=tostring(pl.UserId)
	local p=s.offline[key] or rules.player()
	s.offline[key]=nil
	for i=1,12 do p.perks[i]=p.perks[i]==true end
	local active=p.returning==true and p.class>0
	local hp=p.resumeHp or rules.health(p)
	p.resumeHp,p.returning=nil,nil
	s.people[pl]=p
	s.runtime[pl]={stream={},hp=hp,grace=now+3,last=-1,limit=0,ready=false,deployed=active}
end
function Party.count(runtime: any): number
	local count=0
	for _,q in runtime do if q.deployed then count+=1 end end
	return count
end
-- Heartbeat dt includes time spent loading before the campaign starts.
-- Use the same monotonic instant for the display and any paused save.
function Party.remaining(deadline:number,duration:number,now:number,pausedAt:number?,readyAt:number?):number
	local untilTime=if readyAt and not pausedAt then math.min(deadline,readyAt) else deadline
	return math.clamp(untilTime-(pausedAt or now),0,duration)
end
-- A one-second ready countdown can be cancelled by a new deployment or a vote change.
function Party.countdown(runtime: any, prior: number?, now: number): number?
	local present=false
	for _,q in runtime do
		if q.deployed then
			if not q.ready then return nil end
			present=true
		end
	end
	return if present then prior or now+1 else nil
end
function Party.elect(runtime: any, leader: any): any
	if leader and runtime[leader] then return leader end
	local active,waiting=nil,nil
	for pl,q in runtime do
		if q.deployed then
			if not active or pl.UserId<active.UserId then active=pl end
		elseif not waiting or pl.UserId<waiting.UserId then waiting=pl end
	end
	return active or waiting
end
-- The campaign owner can be on the registration screen during dawn.
-- Preserve their rights but take wages only from a deployed member.
function Party.payer(runtime: any, leader: any): any
	if leader and runtime[leader] and runtime[leader].deployed then return leader end
	local member=Party.elect(runtime,nil)
	return if member and runtime[member].deployed then member else nil
end
function Party.complete(session: any)
	table.clear(session.votes)
	for pl,q in session.runtime do
		if q.car then session.exitCar(pl,q.car) end
		if q.down then session.revive(pl,false) end
		q.dialog=nil
		q.sprint=false
		q.crouch=false
		q.ready=false
		q.reloading=nil q.refillSlot=nil
	end
end
return Party
