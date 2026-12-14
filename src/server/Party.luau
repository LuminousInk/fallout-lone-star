--!strict
-- Crew leadership is temporary. The save always belongs to the original owner.
local Party = {}
function Party.count(runtime: any): number
	local count=0
	for _,q in runtime do if q.deployed then count+=1 end end
	return count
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
