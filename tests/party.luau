--!nonstrict
local Party=require("../src/server/Party")
local a,b,c={UserId=5},{UserId=1},{UserId=6}
local rt={[a]={deployed=true,ready=true},[b]={},[c]={deployed=true}}
assert(Party.count(rt)==2 and Party.elect(rt,b)==b and Party.elect(rt,nil)==a)
assert(Party.elect(rt,c)==c and Party.countdown(rt,nil,10)==nil)
rt[c].down=1
assert(not Party.countdown(rt,nil,10))
rt[c]=nil
local deadline=Party.countdown(rt,nil,10)
assert(deadline==11 and Party.countdown(rt,deadline,10.5)==11)
rt[b].deployed=true
assert(Party.countdown(rt,deadline,10.5)==nil)
assert(Party.elect(rt,a)==a and Party.elect(rt,nil)==b)
rt[a].car="wagon" rt[a].reloading=24 rt[a].sprint=true rt[b].down=48 rt[b].dialog={}
local session={runtime=rt,votes={[a]=1}}
session.exitCar=function(pl,car) assert(pl==a and car=="wagon") rt[pl].car=nil end
session.revive=function(pl,cost) assert(pl==b and cost==false) rt[pl].down=nil end
Party.complete(session)
assert(not next(session.votes) and not rt[b].down and not rt[b].dialog and not rt[a].car and not rt[a].reloading and not rt[a].sprint and not rt[a].ready)
rt[b].deployed=false rt[a]=nil
assert(Party.elect(rt,a)==b and Party.count(rt)==0 and not Party.countdown(rt,11,13))
assert(Party.elect({},a)==nil)
print("PASS party membership, ready countdown, handoff and victory")
