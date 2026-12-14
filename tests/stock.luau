--!strict
local Stock=require("../src/server/Stock")
local R=require("../src/shared/Rules")
local C=require("../src/shared/Catalog")
local completed=0
for seed=1,100 do
 for difficulty=1,3 do
  for origin=1,9 do
   local town,p=R.town(),R.player()
   R.origin(p,origin)
   town.difficulty=difficulty
   -- Start with every scrap already spent and no Ticket gift.
   town.scrap=0
   local inventory=Stock.fresh(town,seed)
   for slot=1,4 do
    local previous=Stock.validate(inventory,town)
    assert(not Stock.collect(inventory,slot,p,0))
    local reward=assert(Stock.collect(inventory,slot,p,R.capacity(p)))
    assert(reward.scrap>=8 and reward.scrap<=15 and reward.caps>=3 and reward.caps<=10)
    local other=assert(Stock.collect(previous,slot,p,R.capacity(p)))
    assert(other.rare==reward.rare and other.scrap==reward.scrap and other.rounds==reward.rounds)
    assert(not Stock.collect(inventory,slot,p,100))
    town.scrap+=reward.scrap
   end
   assert(town.scrap>=12+R.cost(p,14))
   assert(R.legal(C.buildings,{},8,19,3,1,R.radius(town)))
   assert(not R.legal(C.buildings,{},19,-20,32,0,45,nil,{{x=-18,z=34}}))
   assert(R.legal(C.buildings,{},19,-20,32,0,45,nil,{}))
   town.shed=true
   local buildings={{id=8,uid=1,x=19,z=3,tier=1}}
   assert(R.prime(town,buildings))
   assert(R.grid(town,buildings,C.buildings,p.stats[5]).support==3)
   completed+=1
  end
 end
end
local town=R.town()
local p=R.player()
for i=1,9 do town.claimed[i]=i%2==1 end
for day=1,60 do
 town.day=day
 local stock=Stock.fresh(town,day*57)
 local seen={}
 for i=2,9 do
  for j=1,3 do
   local slot=Stock.slot(i,j)
   assert(not seen[slot] and slot>=7 and slot<=30)
   seen[slot]=true
   assert(Stock.sealed(stock,slot)==(j==1 and not town.claimed[i]))
   assert(Stock.crate(stock,slot)==(j==2))
   if j==2 then
    assert(not Stock.collect(stock,slot,p,20))
    assert(Stock.open(stock,slot) and not Stock.open(stock,slot))
    stock=Stock.validate(stock,town)
    assert(not Stock.crate(stock,slot))
   end
   assert(Stock.collect(stock,slot,p,1).scrap==1)
   assert(not Stock.collect(stock,slot,p,20))
  end
 end
 assert(Stock.taken(Stock.validate(stock,town),30))
end
print("PASS salvage, 30 stable slots, opened crate recovery and opening budgets",completed)

local town=R.town()
local ledger=Stock.fresh(town,75)
ledger.raided=nil
assert(Stock.validate(ledger,town).raided==0)
for id=2,10 do
 assert(Stock.raid(ledger,id) and not Stock.raid(ledger,id))
 assert(Stock.raided(Stock.validate(ledger,town),id))
end
assert(ledger.raided==511 and ledger.taken==0)
ledger.raided=512
assert(not pcall(Stock.validate,ledger,town))
print("PASS district claims and old ledger migration")
