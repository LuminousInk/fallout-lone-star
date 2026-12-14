--!nonstrict
-- Story facts and revealed text live only on the server. A reply index is
-- scoped to one conversation next to its speaker. Party decisions commit once.
local SS=game:GetService("ReplicatedStorage").Shared
local C,R=require(SS.Catalog),require(SS.Rules)
local Studio=game:GetService("RunService"):IsStudio()
local Yard=require(script.Parent.Yard)
local Units=require(script.Parent.Units)
local OriginRig=require(script.Parent.OriginRig)
local V=Vector3.new
local Story={}
local witnesses={
 [2]="Saw a mutant come in with a steering wheel around his neck. Said he won second place in a fight with Bullhorn. I asked how many entered. He said, ‘Just me.’",
 [4]="Three crews used to race at Webb. Winner gave the orders for a month. Bullhorn walked onto the runway, picked up the finish line and started running. Nobody caught him.",
 [5]="Those horns on his shoulder? Blue one called the Tank Rats. Red called the Stampede. White called the Dog Boys. Now one big ugly bastard can call the whole county.",
 [6]="I heard him laugh for sixteen miles on an open channel. Thought he had somebody cornered. Turned out he was upside down in a truck, rolling down the hill.",
}
local answers={
 "Drop that beam a foot. I can carry it.   [+12 scrap]",
 "Two tracks lead out. Mark the nearer one.   [Find the gin]",
 "I remember you, Ticket. You used to stamp my lunch pass.   [+2 kits]",
 "I’ve got a receipt for a refund. You owe me two centuries’ interest.   [+40 caps]",
 "You logged the part number. Show me the last order.   [Find Poseidon Oil]",
 "A horse would have more sense. I’ll take the long way.   [+45 reserve]",
 "Heads, I keep the change. Tails, you don’t have pockets.   [+15–65 caps]",
 "We drilled for this every Tuesday downstairs. Check the red box.   [+3 kits]",
 "Requesting a transfer of surplus chassis stock.   [+1 plating]",
}
local reactions={
 "You and I have different definitions of ‘portable.’",
 "That’s where the doctor went. Tell her the little one made it.",
 "I remember. You’d give the other half to the dog.",
 "I regret to report the balance of the company is now yours.",
 "I ordered two. We’re still within their delivery window.",
 "A horse did have more sense. It left.",
 "Heads. I checked both sides.",
 "And here I thought Tuesday was for dancing.",
 "Permission granted. Don’t tell the vending machines.",
}
local function identity(s,pl,d)
 if pl~=s.leader then return false end
 local t,q=s.t,s.runtime[pl]
 if q.naming or type(d.name)~="string" or #d.name>96 then return false end
 local name=d.name:match("^%s*(.-)%s*$")
 if #name<1 or #name>24 or name:find("[^%w %-'%.]") or not name:find("%w") then
  s.notice(pl,"Use 1–24 letters, digits, spaces, periods, hyphens or apostrophes.") return false
 end
 if not s.int(d.flagBase,1,#C.colors) or not s.int(d.flagInk,1,#C.colors) or d.flagBase==d.flagInk
  or not s.int(d.flagMark,1,#C.emblems) then return false end
 if not Studio and name~=t.name then
  q.naming=true
  local ok,filtered=pcall(function()
   local text=game:GetService("TextService"):FilterStringAsync(name,pl.UserId)
   return text:GetNonChatStringForBroadcastAsync()
  end)
  q.naming=false
  if not ok or not filtered or filtered=="" or filtered:find("#") then s.notice(pl,"Cannot approve this name. Try another or retry later.") return false end
  name=filtered
 end
 if s.t~=t or pl~=s.leader or s.runtime[pl]~=q then return false end
 t.name=name t.flagBase=d.flagBase t.flagInk=d.flagInk t.flagMark=d.flagMark
 s.updateYard()
 return true
end
function Story.install(s)
 s.identity=identity
 function s.outfit(pl)
  if pl.Character and s.people[pl] then OriginRig.apply(pl.Character,s.people[pl].class) end
 end
 function s.deploy(pl,d)
  local p,q,t=s.people[pl],s.runtime[pl],s.t
  if q.deployed or q.naming then return false end
  if p.class==0 and not s.int(d.id,1,#C.classes) then return false end
  if t.name=="" then
   if pl~=s.leader then s.notice(pl,"Waiting for the crew leader to name the settlement.") return false end
   if not s.int(d.difficulty,1,3) or not identity(s,pl,d) then return false end
   t.difficulty=d.difficulty
   t.scrap=({38,22,10})[d.difficulty]
  end
  if p.class==0 then R.origin(p,d.id) end
  q.deployed=true q.hp=R.health(p) q.grace=os.clock()+4
  s.outfit(pl) s.regrid()
  return true
 end
 function s.objective()
  local t=s.t
  if t.won then return {title="SIXTY DAWNS",detail=t.name.." held. See the record of your choices."} end
  if t.phase==4 then return {title=if t.day==50 then "BULLHORN" else "HOLD THE ROUNDHOUSE",detail="Protect the shed until the last Ironhide falls."} end
  if t.day>50 and not t.orders then return {title="PERSONAL EFFECTS",detail="Search the pack under the gold marker."} end
  if t.orders and t.refuge==0 then return {title="A PLACE TO STAY",detail="The leader can hear Inez out beside the flag."} end
  if not t.awake then return {title="TWO CENTURIES LATE",detail="Wake Ticket by the turntable. Hold E."} end
  if not t.shed then return {title="A ROOF FIRST",detail=if t.scrap<12 then "Search cases behind you. The roof needs 12 scrap." else "Cross the turntable. Patch the shed for 12 scrap."} end
  if s.grid.water==0 then return {title="BONE DRY",detail=if t.scrap<14 then "Scavenge cases south of the yard. A well costs 14 scrap." else "Build a well on open ground to draw a settler band."} end
  if not t.claimed[5] then return {title="NO. 6",detail="Secure Poseidon Oil in the southeast. Recover the governor."} end
  if not t.generator then return {title="FIRST LIGHT",detail="Take the governor to the locomotive in the middle bay."} end
  if t.pop==0 then return {title="ROOM AND BOARD",detail="Keep water, beds and food available through dawn."} end
  if t.compact==0 then return {title="THE BACK ROOM",detail="Talk to Mara at the Cotton Gin about the spare beds."} end
  if t.faction==0 then return {title="ONE SIGNATURE",detail="Secure an ally’s district and vote on a pact from day 3."} end
  return {title="STAND TOGETHER",detail="Prepare for dusk. Hold the yard through day 60."}
 end
 -- The ending can refer to a secret only if somebody actually found it.
 function s.ending()
  local t=s.t
  if not t.won then return nil end
  local lines={}
  if t.refuge==1 then
   table.insert(lines,"Nine trucks came back at dawn. The watch raised the alarm. Inez leaned out of the first cab and hollered, “Which one of you ordered nine tons of ice?”")
  elseif t.refuge==2 then
   table.insert(lines,"A hundred and twenty scrap bought the yard a quiet night. Three weeks later, a new toll went up on the east road. Inez takes exact change.")
  elseif t.orders then
   table.insert(lines,"The Tank Rats sent a boy to claim the crown. He found three men wearing it. He quit on the spot and went looking for work.")
  else
   table.insert(lines,"Nobody went through Bullhorn’s pack. Years later, folks still bet on what he came for. The smart money says he just liked the noise.")
  end
  local pacts={
   "The Basin Volunteers posted the names of everybody who stood watch. By winter, Hollis had to put up a second wall just for names.",
   "The Night Shift made the county’s first new washing machine. It walked clear across a kitchen and through a screen door. The waiting list is six months long.",
   "Hundred Wells put out a tin cup for strangers. Somebody stole it. Next morning, there were four cups on the nail.",
  }
  table.insert(lines,pacts[t.faction] or "Three delegations came to put their seal on the place. They left with a handbill each, advertising the next election.")
  if t.compact==1 then
   table.insert(lines,"Mara’s first patient after the siege was a boy with a pea up his nose. She shut the door and laughed until she cried.")
  elseif t.compact==2 then
   table.insert(lines,"The girls from the gin painted their names above the bunks. In a month they owned the building. In two, they raised the rent.")
  elseif t.generator then
   table.insert(lines,"The first night nobody needed a floodlight, somebody found an old projector. Half the county came to watch the last eleven minutes of a western.")
  end
  if t.awake then table.insert(lines,"On the first morning nobody had to leave, Ticket finally took down the timetable.") end
  return lines
 end
 function s.decisions(pl)
  local t,p=s.t,s.people[pl]
  local out={}
  local function branch(day,title,choices,index)
   table.insert(out,{day=day,title=title,options=choices,choice=index})
  end
  if p.class>0 then branch(1,C.classes[p.class].name,{"Trusted Ticket","Kept my distance"},if p.spoken then 1 else 2) end
  branch(t.shelterDay,"The roundhouse",{"Sealed the roof","Left the rafters bare"},if t.shed then 1 else 2)
  branch(t.firstBand,"First band",{"Put down roots","Empty bunks"},if t.firstBand>0 then 1 else 2)
  branch(t.powerDay,"No. 6",{"Powered the yard","Left it cold"},if t.generator then 1 else 2)
  branch(t.compactDay,"Mara’s spare beds",{"Infirmary","Boarding house","No deal"},if t.compact==0 then 3 else t.compact)
  branch(t.pledgeDay,"Who stood with us",{C.factions[1].name,C.factions[2].name,C.factions[3].name,"Independent"},if t.faction==0 then 4 else t.faction)
  if t.day>50 then
   branch(t.readDay,"Bullhorn’s orders",{"Read the orders","Left it closed"},if t.orders then 1 else 2)
   if t.orders then branch(t.refugeDay,"Inez and her drivers",{"Shared our water","Sent them on","No answer"},if t.refuge==0 then 3 else t.refuge) end
  end
  if t.won then
   table.sort(out,function(a,b)
    if a.day==b.day then return a.title<b.title end
    return (if a.day==0 then 61 else a.day)<(if b.day==0 then 61 else b.day)
   end)
  end
  return out
 end
 local function talk(pl,anchor,who,body,options)
  local q=s.runtime[pl]
  local rows={}
  q.serial=(q.serial or 0)+1
  q.dialog={at=anchor.Position,options=options,untilTime=os.clock()+110,serial=q.serial}
  for _,option in options do table.insert(rows,option[1]) end
  s.emit(pl,"Dialogue",{speaker=who,text=body,options=rows,serial=q.serial})
 end
 function s.reply(pl,d)
  local q=s.runtime[pl]
  local dialog=q.dialog
  if not dialog or dialog.serial~=d.serial then return end
  q.dialog=nil
  if not s.int(d.id,1,#dialog.options) or os.clock()>dialog.untilTime or not s.root(pl) or (s.root(pl).Position-dialog.at).Magnitude>18 then return end
  local cb=dialog.options[d.id][2]
  if cb then cb() end
 end
 local bot=Units.create("Conductor",V(-6.4,0,29))
 bot:PivotTo(CFrame.lookAt(V(-6.4,0,29),V(0,0,36)))
 bot.Name="Ticket" bot.Parent=s.drops
 local function ticket(pl)
  local p,t=s.people[pl],s.t
  local a=bot.PrimaryPart
  local options={}
  if not p.spoken then
   table.insert(options,{"["..C.classes[p.class].name.."] "..answers[p.class],function()
    if p.spoken then return end
    p.spoken=true
    if p.class==1 then t.scrap+=12
    elseif p.class==2 then s.emit(pl,"Track",2)
    elseif p.class==3 then p.meds+=2
    elseif p.class==4 then p.caps+=40
    elseif p.class==5 then s.emit(pl,"Track",5)
    elseif p.class==6 then p.reserve+=45
    elseif p.class==7 then p.caps+=math.random(15,65)
    elseif p.class==8 then p.meds+=3
    else p.plates=math.min(3,p.plates+1) end
    talk(pl,a,"Ticket",reactions[p.class],{{"What do we do now?",function() ticket(pl) end},{"Goodbye."}})
   end})
  end
  table.insert(options,{"Where do we start?",function()
   local obj=s.objective()
   talk(pl,a,"Ticket",obj.detail.."  Search the cases along the south fence. I can get you three dry bunks under that roof. A working well will bring people in the morning.",{{"Back",function() ticket(pl) end},{"I’ll take a look."}})
  end})
  table.insert(options,{"Will that engine run?",function()
   talk(pl,a,"Ticket","Six hasn’t moved in two hundred years. Keep it that way. Her reactor could light this town if you find the missing governor. June Bell knows the yard at Poseidon Oil.",{{"Mark it on my map.",function() s.emit(pl,"Track",5) end},{"I’ll be back."}})
  end})
  talk(pl,a,"Ticket  /  Conductor","Company blanket. Company’s gone. Keep it.\n\nYou’re the first passengers I’ve had in two hundred years. Is this your stop?",options)
 end
 local wake=s.prompt(bot.PrimaryPart,"Ticket","Reactivate conductor",.45,function(pl)
  if not s.t.awake then s.t.awake=true s.updateYard() end
  ticket(pl)
 end,11)
 function s.talkLocal(pl,i,m)
  local l,t=C.locations[i],s.t
  local opts={{if t.claimed[i] then "Meet us at the yard.  [Recruit from Crew]" else "We’ll come back when the district is clear."}}
  if i==2 and t.compact==0 and pl==s.leader and t.claimed[i] and t.shed and not t.won then
   table.insert(opts,{"What do you need from us?",function()
    local function sign(index)
     return function()
      if t.compact~=0 or pl~=s.leader or t.won then return end
      t.compact=index t.compactDay=t.day s.regrid()
      s.notice(nil,if index==1 then "Mara opens a ward. Each player gets a field kit at dawn." else "Two more bunks at the yard. Mara keeps making house calls.")
     end
    end
    talk(pl,m.PrimaryPart,l.person,"I’ve got two beds in the back. Put them in your shed and I’ll run a little ward. Or let the girls who pick cotton have them. They sleep in shifts.",{{"Open a ward.  [+1 kit per dawn]",sign(1)},{"Give the girls the beds.  [+2 bunks]",sign(2)},{"I need time."}})
   end})
  end
  talk(pl,m.PrimaryPart,l.person,witnesses[i],opts)
 end
 local engine=s.tower["No. 6"].Governor
 local works=s.prompt(engine,"Locomotive No. 6","Inspect reactor",.55,function(pl)
  local t=s.t
  if t.generator or t.won then return end
  if not t.shed then return s.notice(pl,"Seal the roundhouse roof first.") end
  if not t.claimed[5] then s.emit(pl,"Track",5) return s.notice(pl,"The governor is missing. Search Poseidon Oil.") end
  t.generator=true t.powerDay=t.day s.updateYard() s.regrid()
  s.notice(nil,"Six is humming. The lights come on for the first time in two centuries.")
 end,10)
 function s.patch(pl)
  local t=s.t
  if t.shed or t.won or not s.spend(pl,12) then return end
  t.shed=true t.shelterDay=t.day t.maxCore=1800 t.core=1800
  s.updateYard() s.regrid() s.notice(nil,"Shed sealed • three bunks ready. A well costs 14 scrap.")
 end
 local post=Instance.new("Part") post.Name="Repair desk" post.Anchored=true post.Size=V(3.6,3,2)
 post.CFrame=CFrame.new(5.7,1.5,-7) post.Material=Enum.Material.WoodPlanks post.Color=Color3.fromRGB(102,72,44) post.Parent=s.tower
 local desk=s.prompt(post,"Roundhouse","Patch roof • 12 scrap",.5,function(pl)
  if not s.t.shed then s.patch(pl) else s.manage(pl,"Repair",{}) end
 end,10)
 local satchel,inez
 local function showOrders(pl,anchor)
  local t=s.t
  if t.day<=50 or t.won then return end
  if not t.orders then t.orders=true t.readDay=t.day s.updateYard() end
  talk(pl,anchor,"BULLHORN    /    ORDERS TO THE CREW BOSSES","TANK CAR 17. WEST SIDE. FEV. THAT’S THE STUFF MADE US BIG. I WANT THE WHOLE DAMN TANK.\n\nBRING IT TO ME AND YOU GET THE FIRST CRACK AT MY CROWN.\n\nThree copies. On each, in the same heavy hand — DON’T TELL THE OTHER TWO.",{{"Pocket the orders."}})
 end
 -- Open-mic exchanges play over movement. Their timing belongs to this siege.
 local serial=0
 function s.raidRadio()
  serial+=1
  local key,t=serial,s.t
  local function line(delay,speaker,words)
   task.delay(delay,function()
    if key==serial and s.t==t and t.phase==4 then s.all("Bullhorn",{speaker=speaker,text=words}) end
   end)
  end
  if t.day==1 then
   line(0,"IRONHIDE SCOUT","Boss, there’s people out there.")
   line(4,"BULLHORN","Well, go knock.")
  elseif t.day==2 then
   local wall=false
   for _,b in s.b do if b.id<=3 then wall=true end end
   line(0,"IRONHIDE SCOUT",if wall then "Boss, they put the wall back up." else "Boss, the little ones are still here.")
   line(3,"BULLHORN",if wall then "Same place?" else "They got a gate yet?")
   line(5,"IRONHIDE SCOUT",if wall then "Twice as thick." else "No, boss.")
   line(8,"BULLHORN",if wall then "You hear that, boys? They’re buildin’ it special for us." else "Well, where am I supposed to park?")
  elseif t.day==6 then
   line(0,"BULLHORN","First truck through gets the whole place! Second truck through gets the first truck!")
  elseif t.day==15 then
   line(0,"TANK RAT","Boss, the walker’s got two left feet.")
   line(4,"BULLHORN","Good. Go round again.")
  elseif t.day==30 then
   line(0,"BULLHORN","Half of you said you could take that yard in a week. Other half owes me money.")
  elseif t.day==49 then
   line(0,"BULLHORN","Everybody’s had a turn. Get out of my truck.")
  elseif t.day==50 then
   line(0,"BULLHORN","You with the flag. Hold it higher. I want the boys in the back to see who got me out of my chair.")
  elseif t.day==60 then
   line(0,"DOG BOYS","Open up! New boss of the Ironhides!")
   line(4,"TANK RATS","Like hell you are.")
   line(7,"STAMPEDE","First one through decides it.")
  end
 end
 function s.updateYard()
  local t=s.t
  Yard.update(s.tower,t,C)
  s.tower:SetAttribute("MaxHealth",t.maxCore) s.tower:SetAttribute("Health",t.core)
  bot:SetAttribute("Awake",t.awake)
  wake.ActionText=if t.awake then "Ask for help" else "Reactivate conductor"
  desk.ActionText=if t.shed then "Repair damage" else "Patch roof • 12 scrap"
  works.Enabled=not t.generator works.ActionText=if t.claimed[5] then "Install governor" else "Inspect reactor"
  if t.day>50 and not satchel then
   satchel=Instance.new("Part") satchel.Name="Bullhorn’s pack" satchel.Anchored=true satchel.Size=V(2.4,1.7,1.25)
   satchel.Material=Enum.Material.Fabric satchel.Color=Color3.fromRGB(135,72,42)
   satchel.CFrame=CFrame.new(t.dropX-128,1.1,t.dropZ-128)*CFrame.Angles(0,.4,0) satchel.Parent=s.drops
   local tag=Instance.new("BillboardGui") tag.Name="Signal" tag.AlwaysOnTop=true tag.Size=UDim2.fromOffset(195,50) tag.StudsOffset=V(0,5,0) tag.Parent=satchel
   local word=Instance.new("TextLabel") word.Size=UDim2.fromScale(1,1) word.Text="BULLHORN’S PACK\n▼" word.TextSize=19 word.Font=Enum.Font.Code word.TextColor3=Color3.fromRGB(255,198,94) word.TextStrokeTransparency=.12 word.BackgroundTransparency=1 word.Parent=tag
   s.prompt(satchel,"Bullhorn","Search warlord’s pack",.55,function(pl) showOrders(pl,satchel) end,14)
  elseif t.day<=50 and satchel then satchel:Destroy() satchel=nil end
  if satchel then satchel.Signal.Enabled=not t.orders end
  if t.orders and t.refuge==0 and not inez then
   inez=Units.create("Scout",V(21,0,25)) inez:PivotTo(CFrame.lookAt(V(21,0,25),V(12,0,34))) inez.Name="Inez" inez.Parent=s.drops
   s.prompt(inez.PrimaryPart,"Inez","Hear her out",.25,function(pl)
    local now=s.t
    local function admit(index)
     return function()
      if not now.orders or now.refuge~=0 or pl~=s.leader or now.won then return end
      now.refuge=index now.refugeDay=now.day s.regrid()
      if index==1 then s.hire("Scout","Inez",false) else now.scrap+=120 end
      s.updateYard()
      s.notice(nil,if index==1 then "Inez stands with you. Her people take two water." else "The drivers go east on foot. Their truck yields 120 scrap.")
     end
    end
    local options={{"Let me think."}}
    if pl==s.leader and not now.won then
     table.insert(options,1,{"I’ll put your names on the door.  [Scout • −2 water]",admit(1)})
     table.insert(options,2,{"Take the east road. Leave the truck.  [+120 scrap]",admit(2)})
    end
    talk(pl,inez.PrimaryPart,"Inez  /  Ironhide driver","Hear those horns? Three new bosses. All three think they won.\n\nI got nine drivers who’d rather drink dirty water here than die finding out which one’s right. We know every road they’ll come down. What do you say?",options)
   end,11)
  end
  if (not t.orders or t.refuge~=0) and inez then inez:Destroy() inez=nil end
  s.refreshMarket()
 end
end
return Story
