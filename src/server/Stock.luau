--!strict
-- A shared day's salvage. Slots 1..4 are for the yard, 5..6 for the lower
-- vault and each district has its own permanent group of three (7..30).
-- Keep the seed and the unrecovered inventory off the client state stream.
local Stock={}
local function flag(slot:number):number return bit32.lshift(1,slot-1) end
function Stock.slot(region:number,index:number):number return 6+(region-2)*3+index end
function Stock.fresh(t:any,seed:number):any
 local locks=flag(5)+flag(6)
 for i=2,#t.claimed do
  if not t.claimed[i] then locks+=flag(Stock.slot(i,1)) end
 end
 return {day=t.day,seed=seed,taken=0,opened=0,locks=locks,raided=0}
end
function Stock.validate(raw:any,t:any,legacyCount:number?):any
 if raw==nil then return nil end -- Older FLS2 towns get one fresh inventory.
 assert(type(raw)=="table" and raw.day==t.day,"salvage date")
 assert(type(raw.seed)=="number" and raw.seed%1==0 and raw.seed>=1 and raw.seed<=2147483646,"salvage seed")
 local count=legacyCount or #t.claimed
 local crates,locks=0,flag(5)+flag(6)
 for i=2,count do
  locks+=flag(Stock.slot(i,1))
  crates+=flag(Stock.slot(i,2))
 end
 local existing=2^(6+(count-1)*3)-1
 if t.day>1 then existing-=14 end
 local function mask(n:any,allowed:number):number
  assert(type(n)=="number" and n%1==0 and bit32.band(n,allowed)==n,"salvage mask")
  return n
 end
 local taken=mask(raw.taken,existing)
 local opened=mask(raw.opened,crates)
 assert(bit32.band(taken,crates,bit32.bnot(opened))==0,"closed crate")
 local sealed=mask(raw.locks,locks)
 assert(bit32.band(sealed,48)==48,"lower lockers")
 -- Validate old masks at their original width. New districts start with
 -- untouched caches, using the same seed as the rest of this day.
 for i=count+1,#t.claimed do
  if not t.claimed[i] then sealed=bit32.bor(sealed,flag(Stock.slot(i,1))) end
 end
 return {day=t.day,seed=raw.seed,taken=taken,opened=opened,locks=sealed,
  raided=mask(if raw.raided==nil then 0 else raw.raided,511)}
end
function Stock.raided(stock:any,id:number):boolean return bit32.btest(stock.raided or 0,flag(id-1)) end
function Stock.raid(stock:any,id:number):boolean
 assert(id>=2 and id<=10 and id%1==0)
 if Stock.raided(stock,id) then return false end
 stock.raided=bit32.bor(stock.raided or 0,flag(id-1))
 return true
end
function Stock.taken(stock:any,slot:number):boolean return bit32.btest(stock.taken,flag(slot)) end
function Stock.sealed(stock:any,slot:number):boolean return bit32.btest(stock.locks,flag(slot)) end
function Stock.crate(stock:any,slot:number):boolean
 return slot>=8 and (slot-8)%3==0 and not bit32.btest(stock.opened,flag(slot))
end
function Stock.open(stock:any,slot:number):boolean
 if not Stock.crate(stock,slot) or Stock.taken(stock,slot) then return false end
 stock.opened=bit32.bor(stock.opened,flag(slot))
 return true
end
-- Draw independently per site. A save/reload or a change in collection order
-- cannot reroll the cache. Apply the collector's own perks at pickup.
function Stock.collect(stock:any,slot:number,p:any,remaining:number):any
 if remaining<1 or Stock.taken(stock,slot) or Stock.crate(stock,slot) then return nil end
 local state=1+(stock.seed+slot*362437+stock.day*104729)%2147483646
 local function roll(n:number):number
  state=state*48271%2147483647
  return 1+state%n
 end
 local sealed=Stock.sealed(stock,slot)
 local scrap=math.min(math.floor(remaining),7+roll(8)+(if sealed then 11 else 0)+(if p.perks[3] then 6 else 0))
 local rounds=7+roll(13)
 local chance=(if p.class==7 then 18 else 0)+(p.stats[7]*2+(if sealed then 30 else 4))*(if p.perks[9] then 2 else 1)
 local rare=roll(100)<=chance
 local caps=2+roll(8)
 stock.taken=bit32.bor(stock.taken,flag(slot))
 return {scrap=scrap,rounds=rounds,rare=rare,caps=caps}
end
return table.freeze(Stock)
