--!nonstrict
local rows=require("../src/shared/Catalog").weapons
local Clock=require("../src/shared/ActionClock")
for i,r in rows do
 local p={weapon=i,reserve=4,mags={[i]=r.clip-5}}
 local q={}
 assert(Clock.begin(p,q,rows,4))
 assert(not Clock.begin(p,q,rows,4.1))
 assert(Clock.settle(p,q,rows,4+r.refill-.001)==0 and p.reserve==4)
 assert(Clock.settle(p,q,rows,4+r.refill)==4 and p.reserve==0)
 assert(Clock.settle(p,q,rows,7)==0 and p.mags[i]==r.clip-1)
 assert(not Clock.begin(p,q,rows,8))
 p.reserve=30
 for _,interrupt in {"car","down","swap"} do
  assert(Clock.begin(p,q,rows,8))
  if interrupt=="swap" then p.weapon=i%5+1 else q[interrupt]=true end
  assert(Clock.settle(p,q,rows,10)==0 and not q.reloading and p.reserve==30)
  q[interrupt]=nil p.weapon=i
 end
 assert(Clock.begin(p,q,rows,14))
 assert(Clock.settle(p,q,rows,17)==1)
 assert(p.reserve==29 and p.mags[i]==r.clip and not Clock.begin(p,q,rows,19))
end
print("PASS all five slots, no double debit, interruptions and partial refill")
