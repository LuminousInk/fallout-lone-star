--!strict
-- Settle once on the server. The same deadline drives client-side animation.
local Clock={}
function Clock.settle(p:any,q:any,rows:any,now:number):number
	if not q.reloading then return 0 end
	local id=q.refillSlot
	if q.down or q.car or id~=p.weapon then
		q.reloading,q.refillSlot=nil,nil
		return 0
	end
	if now<q.reloading then return 0 end
	q.reloading,q.refillSlot=nil,nil
	local moved=math.max(0,math.min(p.reserve,rows[id].clip-p.mags[id]))
	p.mags[id]+=moved
	p.reserve-=moved
	return moved
end
function Clock.begin(p:any,q:any,rows:any,now:number):boolean
	local id=p.weapon
	if q.down or q.car or q.reloading or p.mags[id]>=rows[id].clip or p.reserve<=0 then return false end
	q.refillSlot=id
	q.reloading=now+rows[id].refill
	return true
end
return table.freeze(Clock)
