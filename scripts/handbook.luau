-- Rebuild the private designer's reference from current manuscript and game data.
local fs=require("@lune/fs")
local luau=require("@lune/luau")
local serde=require("@lune/serde")
local display=luau.load(fs.readFile("src/shared/DisplayText.luau"))()
local C=luau.load(fs.readFile("src/shared/Catalog.luau"),{environment={
 script={Parent={DisplayText=display}},require=function(v) return v end}})()
local cues=serde.decode("json",fs.readFile("writing/cues.json"))
local words,seen,rows={},{},{}
local function emit(v) table.insert(rows,v or "") end
local function section(s) emit() emit("## "..s) emit() end
local function sub(s) emit() emit("### "..s) emit() end
local function line(id,who)
 assert(words[id] and not seen[id],id)
 seen[id]=true
 emit("**"..who.."**  ·  `"..id.."`") emit()
 emit(words[id])
 emit()
end
local function group(ids,who)
 for id in ids:gmatch("%S+") do line(id,who) end
end
local function row(...)
 local cols={...}
 for i,v in cols do cols[i]=tostring(v) end
 emit("| "..table.concat(cols," | ").." |")
end
local function tableHead(...)
 row(...) row(table.unpack(table.create(select("#",...),"---")))
end
local function slice(path,start,stop)
 local t=fs.readFile(path):gsub("\r","")
 local a=assert(t:find(start,1,true))
 local b=assert(t:find(stop,a,true))
 return t:sub(a,b-1):gsub("%s+$","")
end
local count=0
for _,src in {"Script","Factions"} do
 for text in fs.readFile("writing/"..src..".txt"):gmatch("[^\r\n]+") do
  local id,copy=text:match("^(%w+) (.+)$")
  assert(id and cues[id] and not words[id],text)
  words[id]=copy count+=1
 end
end
emit("# Fallout Lone Star · World and campaign book")
emit()
emit("**Private design reference · Roundhouse · Full spoilers**")
emit()
emit("This file contains all "..count.." authored cues in the current campaign, including mutually exclusive scenes, radio calls, field papers, objectives and ending variations. Dialogue is reproduced verbatim. The labels identify the speaker or trigger. Values in tables describe the current prototype. Future work is marked separately.")
emit()
emit("[World](#world) · [Districts](#districts) · [Ticket](#ticket) · [Origins](#origins) · [Companions](#companions) · [Factions](#factions) · [Ironhides](#ironhides) · [Orders and Inez](#orders-and-inez) · [Endings](#endings) · [Mechanics](#mechanics) · [Wrist records](#wrist-records) · [Scope](#scope)")
section("World")
emit(slice("docs/ROUNDHOUSE.md","Two hundred years","### What the player does"))
emit()
group("OpeningTop OpeningBottom","Opening")
emit("The crew chooses a settlement name, a flag design and a shared difficulty. The map uses the Big Spring setting and a compressed game layout. North is negative Z. The roundhouse is at (0, 0) and the turntable is at (0, 12). The locomotive stays in the roundhouse.")
emit()
emit("[Map in Roblox Studio](https://github.com/LuminousInk/fallout-lone-star/blob/roundhouse/Concepts/Roundhouse/map2.png) · [Yard](https://github.com/LuminousInk/fallout-lone-star/blob/roundhouse/Concepts/Roundhouse/yard5.png) · [Cast gallery](https://github.com/LuminousInk/fallout-lone-star/blob/roundhouse/Concepts/Roundhouse/Cast.md)")
section("Districts")
tableHead("District","X","Z","Resident","Site reward")
for _,l in C.locations do row(l.name,l.x,l.z,l.person or (if l.x==0 then "Ticket" else "—"),l.reward or "Settlement") end
emit()
emit("The six discoveries are independent of the main story. The first player to recover one unlocks its page for everyone. The server keeps unread documents private.")
for i,key in {"Home","Gin","Hotel","Webb","Oil","Signal","Sink"} do
 sub(C.locations[i].name)
 line("Map"..key,"Map")
 if i>1 then line(key.."Object","Object") line(key.."Page","Recovered text") end
end
section("Ticket")
emit("Wake the brass conductor beside the turntable. Each player can claim one background response. The help response starts with the current objective. Tracking the part marks Poseidon Oil.")
emit()
line("TicketWake","Ticket")
line("TicketHelp","Player")
line("TicketAdvice","Ticket")
group("TicketBack TicketGo TicketEngineAsk","Player")
line("TicketEngine","Ticket")
group("TicketTrack TicketSeeYou TicketNext TicketLeave","Player")
sub("Shelter and reactor")
group("SealFirst ShedPatched PartMissing PowerOn NewsFirstBand","Yard")
section("Origins")
local bonus={"12 communal scrap","Track the Cotton Gin","2 field kits","40 caps","Track Poseidon Oil","45 reserve","15 to 65 caps","3 field kits","1 plate, up to 3"}
for i,key in {"Wrecker","Ranger","OldTimer","SmoothTalker","Egghead","Caballero","Gambler","ShelterDweller","RustBucket"} do
 local c=C.classes[i]
 sub(i.." · "..c.name)
 emit(c.trait.."  ") emit("**One-time benefit from Ticket** · "..bonus[i]) emit()
 line(key.."Intro","Manifest") line(key.."Offer",c.name) line(key.."Reply","Ticket")
end
section("Companions")
emit("After securing a district, recruit its specialist through the crew menu at home. The town also has traders, residents and contract guards. Inez appears through the late story branch. Each specialist below has an account of Bullhorn.")
emit()
group("Recruit","Player") group("ClearFirst","District")
for i,key in {"Mara","Sol","June","Hollis"} do
 local person=C.locations[({2,4,5,6})[i]]
 sub(person.person.." · "..person.ally)
 line(key.."Rumor",person.person)
 if i==1 then
  emit("After the roof is fixed and the Cotton Gin is secure, the leader can choose the ward for a field kit per player at dawn, give the workers two bunks, or postpone the decision.") emit()
  line("MaraAsk","Player") line("MaraOffer","Mara")
  group("MaraWard MaraBeds MaraLater","Leader") group("WardBuilt BedsBuilt","Consequence")
 end
end
section("Factions")
emit(slice("docs/ROUNDHOUSE.md","On day 3 or later","### Writing and encounter"):gsub("Wendell 7","Wendell-7"))
for i,f in C.factions do
 sub(f.name)
 emit("**"..C.stats[i].." 10** · "..C.locations[f.target].name.." · Speaker at X "..f.x..", Z "..f.z) emit()
 for _,entry in {{"Name","Channel"},{"Leader","Contact"},{"Pitch","Radio"},{"Bonus","Pact effect"},{"Greeting",f.leader},{"Reply","Sponsor"},{"Allied",f.leader.." after signing"}} do line("F"..entry[1]..i,entry[2]) end
end
section("Ironhides")
emit(slice("docs/ROUNDHOUSE.md","Bullhorn is the biggest","Write the boss"))
emit()
emit(slice("docs/ROUNDHOUSE.md","| Day | Beat |","## Waterfall"))
sub("Day 1")
line("Scout1","Ironhide scout") line("Boss1","Bullhorn")
for _,prefix in {"","No"} do
 sub(if prefix=="" then "Day 2 · Barricade, wall or gate present" else "Day 2 · No wall")
 for i=1,4 do line(prefix.."Wall"..i,if i%2==1 then "Ironhide scout" else "Bullhorn") end
end
for _,day in {6,15,30,49,50} do
 sub("Day "..day)
 if day==15 then line("TankRat15","Tank Rat") end
 line("Boss"..day,"Bullhorn")
end
group("BossArrives50","Arrival") group("CallTankRats CallStampede CallDogBoys","Bullhorn") line("RatsOnDeath","Tank Rats")
section("Orders and Inez")
emit("The pack becomes searchable after a successful day 50 defense and remains available until victory. Searching it unlocks the information for the party. Without the search, Inez never appears. The leader can take her crew in at a continuing cost of two water, turn them away for 120 scrap, or leave the decision open.")
emit()
line("NewsPack","Yard") line("Orders","Bullhorn’s orders") line("OrdersTake","Player")
line("InezOffer","Inez") group("InezYes InezNo InezLater","Leader") group("KeepInez SendInez","Consequence")
sub("Day 60 · Succession")
line("Dogs60","Dog Boys") line("Rats60","Tank Rats") line("Stampede60","Stampede")
section("Endings")
emit("A surviving settlement receives one outcome from the first group. The primary pact comes next, followed by other allies in channel order, or the independence outcome if there are no allies. Mara’s choice takes priority over the reactor outcome. Ticket closes the ending if awakened.")
sub("The crew and the pack")
group("EndInezIn EndInezOut EndInezUndecided EndUnread","Outcome")
sub("Allegiances")
line("EndIndependent","Independent")
for i,f in C.factions do line("FEnding"..i,f.name) end
sub("The yard")
group("EndWard EndBeds EndPower EndTicket","Outcome")
section("Mechanics")
emit(slice("docs/ROUNDHOUSE.md","- A party of one","### Districts and costs"))
sub("Difficulty")
tableHead("Difficulty","Starting scrap","Wave size multiplier","Description")
for i,t in C.difficulties do row(t.name,({38,22,10})[i],({.72,1,1.23})[i],t.detail) end
sub("Progression")
emit("Every attribute starts at 3. The first seven origins commit three of seven points to their specialty. The two generalists keep all seven. Each attribute caps at 10. Players start with 95 caps, 2 kits and 80 reserve. Level cost is 80 plus 40 times current level. Each level grants an attribute point. Even levels grant a perk point.")
emit()
tableHead("Attribute","Effect")
for i,name in C.stats do row(name,C.bonuses[i]) end
emit()
tableHead("Perk","Effect")
for _,perk in C.perks do row(table.unpack(perk)) end
sub("Settlement")
emit("The roof adds three beds and three food. Sustainable population is the lowest of food, water and beds, capped at 30. A shortage costs one resident at dawn. Up to three arrive in the first band. Later growth is one per dawn or two with Hundred Wells. Inez consumes two water. The first settlers open trade.")
emit()
emit("No. 6 provides the first eight grid units. Generators add six each, solar adds five outside sieges and batteries add four during sieges. Intelligence and the Keepers can raise output. Watchtowers and the last five service buildings each need a resident. Tiers increase output. Staff priorities are "..table.concat(C.jobs,", ")..".")
emit()
tableHead("Construction","Footprint","Scrap","Base HP","Power draw","Function")
for _,b in C.buildings do row(b[1],b[2].." × "..b[3],b[4],b[5],b[7],b[6]) end
sub("Placement and repairs")
emit("A crew can place up to 90 structures within a 74-stud radius. Placement checks keep the turntable, shed, tracks, vehicles, players and occupied footprints clear. Rotate in quarter turns. Upgrading costs the base scrap price times the current tier, up to tier 3. Repair costs one scrap per 28 missing health, rounded up. Only the leader can remove a structure for half the base price, rounded down.")
sub("Income and production")
emit([[- Dawn grants 85 XP, full health and 35 caps per player plus settlement income. With trading open, occupied beds pay 4 caps each. Each operating trading post pays 24, Hotel Settles pays 35 and surplus water pays 2 per unit. Commerce multiplies trade by 1.5. Hundred Wells doubles trade. Settles Mutual adds 45.
- Residents recover up to 10 scrap daily. Webb Field adds 20. A crew assigned to salvage adds 5 per member. Selling 10 scrap earns 15 caps plus Charisma.
- The ammo works produces 30 reserve per active tier before multipliers. Forge recipes cover supplies, equipment and armor. Industry gives 1.5× output. Securing Poseidon Oil adds 30%. Intelligence, Technician and the Keepers can increase production further.
- The Atlas frame requires recovery at The Sink and a powered, staffed forge. Upgrade costs are 30, 50 and 70 scrap. The frame adds 70 carry capacity.]])
sub("Scavenging and rewards")
emit("A cache yields 8 to 15 scrap within carry limits, with 11 extra in a locker and 6 for Surveyor. Base capacity is 38 plus six times Strength. A find also pays 15 XP and 3 to 10 caps. Each district pays everyone 90 XP and 65 caps. A signed pact pays everyone 90 XP and 40 caps. A rescue pays the helper 30 XP and 12 caps.")
sub("Crew, supplies and travel")
emit("Fast travel requires a claimed destination, a player on foot and a preparation phase. The default cooldown is 15 seconds. The roster admits eight hires. Named recruits cost 40 caps. Contract guards cost 70 and take 12 caps from the leader at dawn or leave. Orders are "..table.concat(C.orders,", ")..". A buggy and cargo truck use fuel. An active motor pool restores fuel and condition. Riders halve fuel use and fast travel cooldown.")
emit()
tableHead("Purchase","Base caps")
for _,r in {{"45 reserve",22},{"Field kit",18},{"18 scrap",35},{"Armor plate",105}} do row(table.unpack(r)) end
emit()
emit("Charisma reduces shop prices by 3% per point. Smooth Talker adds a 12% discount and Silver tongue adds 15%. Egghead and Reclaimer multiply build cost by 0.85 and 0.8 respectively.")
sub("First-person equipment")
tableHead("Item","Style","Capacity","Base game power","Caps")
for _,w in C.weapons do row(w.name,w.style,w.clip,w.power,w.cost) end
sub("Sieges")
emit("Wave size grows with day, party size and building count. The base list caps at 79 before special additions. The first hauler arrives on day 2. Regular haulers enter from day 6, walkers from day 15 and a Colossus every fifth day. Bullhorn must fall on day 50. Day 60 adds another walker. Downed players have a 15-second rescue window. A revive restores 60% of health. A timeout returns the player to the yard with 60% of carried scrap. A breach resets the core to 720, keeps 70% of communal scrap with a minimum of 35 and restarts the same day.")
emit()
tableHead("Enemy","Base HP","Speed","Base game damage","Bounty")
local names={}
for k in C.enemies do table.insert(names,k) end
table.sort(names)
for _,k in names do local t=C.enemies[k] row(k,t[1],t[2],t[3],t[5]) end
sub("Controls and saves")
emit("WASD moves, Shift sprints, C crouches, E interacts and H uses a field kit. Click to fire, right click to aim, R to reload, 1–5 to equip and F to exit a vehicle. In survey mode WASD pans, Q and E turn, scroll zooms, R rotates the plan and X cancels. V opens the pack. A unanimous ready vote by deployed players skips a preparation phase.") emit()
emit(slice("README.md","Tab opens","## Local build"))
section("Wrist records")
sub("Objective conditions")
for _,id in {"Ticket","Roof","Water","Part","Engine","Band","Mara","Pact","Hold","Defense","Pack","Inez","Win"} do
 line("Title"..id,"Heading") line("Goal"..id,"Objective")
 if id=="Roof" or id=="Water" then line("GoalReady"..id,"Materials available") end
end
sub("Decision history")
group("LogSpoke LogSilent LogRoof RoofYes RoofNo LogBand BandYes BandNo LogSix SixYes SixNo LogMara LogWard LogBeds LogNeither LogPact LogAlone LogPack LogRead LogUnread LogInez LogWelcome LogRefuse LogPending","Record")
sub("Broadcasts and archive labels")
group("NewsDaylight NewsSunset NewsSiege NewsDefeat NewsVictory","Broadcast")
group("ArchiveTitle ReadPaper Filed UnknownPaper ArchiveBack","Folio")
section("Scope")
emit("The current story uses text, radio captions and short interactions. Deeper faction quests, additional encounter chains, final character art and comprehensive destruction of city scenery remain unfinished. The recap displays recorded decisions and unused paths. It does not simulate every possible alternate timeline. Cloud persistence still requires testing in a live place.")
emit()
emit("Source files include writing/Script.txt, writing/Factions.txt, writing/cues.json, docs/ROUNDHOUSE.md, src/shared/Catalog.luau and the campaign and story modules. This reference includes all authored script lines. Dynamic counters, status messages assembled by code and generic button labels are outside the script count.")
for id in cues do assert(seen[id],"Missing authored cue "..id) end
fs.writeFile("docs/Lone-Star-World-Book.md",table.concat(rows,"\n"):gsub("[ \t]+\n","\n").."\n")
print("World book",count,"unique verified cues")
