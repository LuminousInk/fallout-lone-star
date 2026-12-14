--!strict
-- Delayed snapshots may acknowledge an older request. Never interpret one
-- of those snapshots as consent to predict an action with the new slot.
local Intent={}
export type Pending={serial:number,target:number?,started:number}
function Intent.new():Pending
	return {serial=0,target=nil,started=0}
end
function Intent.request(p:Pending,current:number,owned:number,direct:number?,step:number,now:number)
	local base=p.target or current
	local target=if step==0 then direct else (base-1+step)%math.max(1,owned)+1
	if not target or target==base or target<1 or target>owned then return nil end
	p.serial=p.serial%1000000000+1
	p.target,p.started=target,now
	return {id=target,serial=p.serial}
end
function Intent.resolve(p:Pending,slot:number,ack:number?,now:number):string
	if not p.target then return "idle" end
	if ack~=p.serial and now-p.started<.75 then return "waiting" end
	local matched=ack==p.serial and p.target==slot
	p.target=nil
	return if matched then "confirmed" else "cancelled"
end
return table.freeze(Intent)
