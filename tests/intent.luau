--!strict
local I=require("../src/client/EquipIntent")
local p=I.new()
assert(not I.request(p,1,2,3,0,0))
local forward=assert(I.request(p,1,2,2,0,0))
local back=assert(I.request(p,1,2,1,0,.025))
assert(forward.id==2 and back.id==1)
assert(I.resolve(p,1,nil,.03)=="waiting")
assert(I.resolve(p,2,forward.serial,.04)=="waiting")
assert(I.resolve(p,1,back.serial,.06)=="confirmed")
assert(I.resolve(p,1,back.serial,.11)=="idle")
local skip=assert(I.request(p,1,5,nil,1,.2))
local nextSlot=assert(I.request(p,1,5,nil,1,.25))
assert(skip.id==2 and nextSlot.id==3)
assert(I.resolve(p,2,skip.serial,.32)=="waiting")
assert(I.resolve(p,3,nextSlot.serial,.36)=="confirmed")
local denied=assert(I.request(p,3,5,4,0,.4))
assert(I.resolve(p,3,denied.serial,.45)=="cancelled")
local lost=assert(I.request(p,1,5,nil,-1,1))
assert(lost.id==5 and I.resolve(p,1,nil,1.74)=="waiting")
assert(I.resolve(p,1,nil,1.75)=="cancelled" and p.target==nil)
local tests=0
for owned=2,5 do
	for current=1,owned do
		for _,step in {-1,1} do
			local queue={}
			local expected=current
			for i=1,25 do
				local r=assert(I.request(p,current,owned,nil,step,i*.01))
				expected=(expected-1+step)%owned+1
				assert(r.id==expected)
				table.insert(queue,r)
			end
			for i,r in queue do
				assert(I.resolve(p,r.id,r.serial,.3+i*.01)==(if i==25 then "confirmed" else "waiting"))
				tests+=1
			end
		end
	end
end
print("PASS rapid selections, delayed confirmations, rejection and expiry",tests)
