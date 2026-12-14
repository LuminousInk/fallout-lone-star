-- Disposable two/four-client test. Start from one clean export. The
-- owner's missing profile simulates an import while registering a new
-- character. A second fixture supplies the pact but no purchased units.
local shared=game:GetService("ReplicatedStorage").Shared
local C=require(shared.Catalog)
local Trip={log={}}
local exports=0
function Trip.save() exports+=1 end
function Trip.defer(s)
 return s.leader and (s.town.day==4 or s.town.day==5)
end
function Trip.stage(record,options)
 local t=record.town
 record.stock=nil record.preparation=nil
 if options.mode=="payroll" then
  t.day=4
  for i=1,8 do t.crew[i]={kind="Mercenary",name="Contract guard",paid=true} end
  record.people[tostring(game.Players.LocalPlayer.UserId)]=nil
  for _,p in record.people do p.caps=0 end
 elseif options.mode=="pact" then
  t.day=7 t.awake=true
  t.market=true t.claimed[3]=true
  t.shed=true t.shelterDay=1 t.generator=true t.powerDay=3 t.reactorTier=2 t.claimed[5]=true
  t.allies=8 t.faction=4 t.pactDays[4]=3 t.pledgeDay=3 t.sponsored=8
  t.core=1800 t.maxCore=1800
 elseif options.mode=="challenge" then
  assert(t.relief and record.raid,"Paid raid required")
  record.raid.live={{kind="Brute",x=11,z=48,hp=135,call=0,wait=1}}
  record.raid.wait=8
 end
end
local last,ledger
function Trip.read(s)
 local t=s.town
 local key=table.concat({t.day,t.phase,tostring(s.payer),s.p.caps,#t.crew},",")
 if last~=key then
  local panel=Instance.new("Frame")
  local ui=require(game.Players.LocalPlayer.PlayerScripts.Game.Exchange)
  ui.draw(panel,s,{},true,function() end)
  ledger={pay=tonumber(panel.PayLedger.Net.Text),charge=panel.PayLedger.Wages.Text}
  panel:Destroy()
  last=key
 end
 local a={pay=ledger.pay,charge=ledger.charge,payer=s.payer,roster=#t.crew,active=t.relief,
  exports=exports,attempt=t.attempt,number=0,acted=0,guards=0}
 local bank=workspace:FindFirstChild("Crew")
 if bank then
  for _,m in bank:GetChildren() do
   local side=m:GetAttribute("Emergency")
   if side then
    a.number+=1
    if m:GetAttribute("AttackAt") then a.acted+=1 end
    if m.PrimaryPart and (m.PrimaryPart.Position*Vector3.new(1,0,1)-Vector3.new(10*side,0,14)).Magnitude<1 then a.guards+=1 end
   end
  end
 end
 return a
end
function Trip.exercise(signal,reports,leader,await,all)
 local guest,n=nil,0
 for pl in reports do
  n+=1
  if pl~=leader and (not guest or pl.UserId<guest.UserId) then guest=pl end
 end
 local function stage(mode)
  task.wait(.5)
  signal:FireClient(leader,"Stage",{mode=mode})
 end
 local function log(label,pl)
  local row=table.clone(reports[pl or leader].opening)
  row.event=label row.day=reports[pl or leader].day row.cash=reports[pl or leader].caps
  table.insert(Trip.log,row)
 end
 local function export(i)
  task.wait(.48)
  signal:FireClient(leader,"Export",{})
  await("Export "..i,6,function() return reports[leader].opening.exports==i end)
 end
 local function waiting(label,day,phase)
  all(label,8,function(s,pl)
   if pl==leader then return true end
   local a=s.opening
   if not a or s.day~=day or s.phase~=phase or s.players~=n-1 or a.payer~=(pl==guest) then return false end
   if day==4 then
    return a.roster==8 and s.caps==0 and a.pay==(if pl==guest then 11 else 35)
     and a.charge==(if pl==guest then "-24" else C.copy.GuardOther)
   end
   return s.caps==(if pl==guest then 11 else 35) and a.roster==2
  end)
 end
 export(1)
 stage("payroll")
 waiting("Waiting owner and correct payer for eight guards",4,1)
 log("Substitute payer",guest)
 for _,phase in {2,3,1} do
  workspace:SetAttribute("AdvancePhase",true)
  waiting("Substitute forecast and actual dawn "..phase,if phase==1 then 5 else 4,phase)
 end
 log("Two guards retained",guest)
 signal:FireClient(leader,"Deploy",{id=3})
 all("Owner deploys and takes payroll back",8,function(s)
  return s.day==5 and s.players==n and s.opening and s.opening.payer==s.leader and s.opening.pay==(if s.leader then 11 else 35)
 end)
 log("Owner pays")
 stage("pact")
 local function check(label,phase,active,fn)
  all(label,9,function(s,pl)
   local a=s.opening
   local count=if active then 2 else 0
   return s.phase==phase and s.primary==4 and s.pacts==8 and a and a.active==active and a.number==count
    and a.roster==0 and a.guards==count and fn(s,a,pl)
  end)
 end
 local function fresh(s) return s.day==7 and s.caps==95 end
 check("Pact available",1,false,fresh)
 local data={day=7,attempt=1,cost=0}
 signal:FireAllClients("Relief",data)
 task.wait(.71)
 check("Daylight calls cannot charge anybody",1,false,fresh)
 for _,phase in {2,3} do
  workspace:SetAttribute("AdvancePhase",true)
  check("New phase "..phase,phase,false,fresh)
 end
 signal:FireAllClients("Relief",{day=7,attempt=2})
 task.wait(.65)
 check("Reject stale attempt",3,false,fresh)
 signal:FireAllClients("Relief",data)
 local function valid(s) return s.day==7 and (s.caps==5 or s.caps==95) end
 check("Shared purchase and two units",3,true,valid)
 local charged
 for pl,s in reports do
  if s.caps==5 then assert(not charged,"Second debit") charged=pl end
 end
 assert(charged,"Missing debit")
 local function paid(s,_,pl) return s.day==7 and s.caps==(if pl==charged then 5 else 95) end
 log("One charge",charged)
 export(2)
 task.wait(.52)
 signal:FireClient(leader,"RejoinRaid",{})
 task.wait(.7)
 check("Restore the pair with original balances",3,true,paid)
 signal:FireAllClients("Relief",data)
 task.wait(.64)
 check("Reject a second hire after loading",3,true,paid)
 stage("challenge")
 check("Both restored guards take part",3,true,function(s,a,pl)
  return paid(s,a,pl) and a.acted==2
 end)
 log("Both on duty",charged)
 workspace:SetAttribute("AdvancePhase",true)
 check("Release with no payroll or permanent hires",1,false,function(s,_,pl)
  return s.day==8 and s.caps==(if pl==charged then 120 else 210)
 end)
 log("Contract closed",charged)
end
return Trip
