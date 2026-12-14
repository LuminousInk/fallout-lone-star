--!nonstrict
local Party=require("../src/server/Party")
for _,duration in {420,90,180} do
 for _,remaining in {0,.5,19,duration} do
  for _,elapsed in {0,.03,30,4000,80000} do
   local paused=42
   local timer=paused+remaining
   local now=paused+elapsed
   assert(Party.remaining(timer,duration,now,paused)==remaining)
   assert(Party.remaining(timer,duration,now,paused,41)==remaining)
   assert(math.abs(Party.remaining(timer+elapsed,duration,now)-remaining)<.0001)
   assert(math.abs(Party.remaining(timer+elapsed,duration,now,nil,now+1)-math.min(remaining,1))<.0001)
  end
 end
 assert(Party.remaining(duration+10,duration,0)==duration)
end
print("PASS frozen registration, pending ready vote, resume and bounded timers")
local a,b,c={UserId=5},{UserId=1},{UserId=6}
local rt={[a]={deployed=true,ready=true},[b]={},[c]={deployed=true}}
assert(Party.count(rt)==2 and Party.elect(rt,b)==b and Party.elect(rt,nil)==a)
assert(Party.payer(rt,b)==a and Party.payer(rt,c)==c and Party.payer(rt,nil)==a)
assert(Party.payer({[b]={deployed=false}},b)==nil and Party.payer({},a)==nil)
assert(Party.payer({[a]={deployed=true}},c)==a)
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
local R=require("../src/shared/Rules")
local campaign={offline={},people={},runtime={},votes={}}
local guest,late,rejoin={UserId=42},{UserId=71},{UserId=42}
Party.profile(campaign,guest,R,10)
local p,q=campaign.people[guest],campaign.runtime[guest]
R.origin(p,3)
p.mags[1]=7 p.bag=35
q.deployed=true q.hp=42 q.ready=true q.reloading=42 q.sprint=true
campaign.votes[guest]=4
Party.depart(campaign,guest)
assert(not next(campaign.runtime) and not next(campaign.people) and not next(campaign.votes))
Party.profile(campaign,late,R,12)
assert(campaign.people[late].class==0 and not campaign.runtime[late].deployed)
Party.profile(campaign,rejoin,R,15)
local r=campaign.runtime[rejoin]
local saved=campaign.people[rejoin]
assert(r.hp==42 and r.deployed and not r.ready and not r.reloading and not r.sprint)
assert(not next(campaign.offline) and saved.bag==35 and saved.mags[1]==7 and saved.class==3)
r.down=30 r.hp=0 saved.reserve=2
for _=1,3 do
 local copy=Party.archive(saved,r)
 assert(copy.bag==21 and copy.reserve==20 and saved.bag==35 and saved.reserve==2)
end
Party.depart(campaign,rejoin)
Party.profile(campaign,guest,R,18)
assert(campaign.runtime[guest].hp==R.health(saved) and campaign.people[guest].bag==21)
Party.depart(campaign,guest)
Party.profile(campaign,rejoin,R,22)
assert(campaign.people[rejoin].bag==21 and not campaign.runtime[rejoin].down)
print("PASS same-account resume, fresh late join and one downed return charge")
