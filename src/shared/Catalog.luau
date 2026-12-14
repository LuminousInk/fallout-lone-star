--!strict
-- One source of truth for client-visible names and server-side economy.
local C = {}
local W=if script then require(script.Parent.DisplayText) else require("./DisplayText")
C.copy=W
C.phases={"Daylight","Dusk","Night"}
C.seconds={420,90,180}
C.clocks={7.4,17.4,19.7,31.4}
-- FLS2 slots are append-only. Keys identify landmarks independently of display copy.
-- The mobile collections patrol is neither a district nor part of the siege.
C.patrolZone=-1
C.locations={
 {key="roundhouse",name="Roundhouse",x=0,z=0,detail=W.MapHome},
 {key="mission",name="Mission San Saba",x=-190,z=-100,detail=W.MapGin,ally="Medic",reward="Field healing",person="Mara Quintero"},
 {key="wattz",name="Wattz Distribution",x=155,z=-180,detail=W.MapHotel,reward="+35 caps per dawn"},
 {key="webb",name="Webb Airfield",x=-300,z=120,detail=W.MapWebb,ally="Scout",reward="+20 scrap per dawn",person="Sol Reyes"},
 {key="perdido",name="Perdido Refinery",x=220,z=110,detail=W.MapOil,ally="Engineer",reward="Locomotive governor",person="June Bell"},
 {key="phantom",name="Fort Phantom",x=-95,z=-300,detail=W.MapSignal,ally="Officer",reward="Veteran support",person="Hollis West"},
 {key="sinkhole",name="Devil's Sinkhole",x=40,z=310,detail=W.MapSink,reward="Atlas frame"},
 {key="loop",name="I-20 Loop",x=90,z=80,detail=W.MapLoop,reward=W.LoopReward},
 {key="rustmaw",name="Rust-Maw",x=-280,z=-260,detail=W.MapMaw,reward=W.MawReward},
}
C.countyHalf=8192
C.countyScale=20
for _,site in C.locations do
 site.x*=C.countyScale
 site.z*=C.countyScale
end
C.classes={
 {name="The Wrecker",trait="Strength +3  /  Carry 30 extra scrap",line=W.WreckerIntro},
 {name="The Ranger",trait="Perception +3  /  +10% critical chance",line=W.RangerIntro},
 {name="The Old Timer",trait="Endurance +3  /  Ghoul • 45 extra health",line=W.OldTimerIntro},
 {name="The Smooth Talker",trait="Charisma +3  /  12% off trade and hires",line=W.SmoothTalkerIntro},
 {name="The Egghead",trait="Intelligence +3  /  Build for 15% less",line=W.EggheadIntro},
 {name="The Caballero",trait="Agility +3  /  Ember deals 40% more",line=W.CaballeroIntro},
 {name="The Gambler",trait="Luck +3  /  +18% rare loot chance",line=W.GamblerIntro},
 {name="The Shelter Dweller",trait="Seven free points  /  Double field kit healing",line=W.ShelterDwellerIntro},
 {name="The Rust Bucket",trait="Assault robot  /  Resist 18% of damage",line=W.RustBucketIntro},
}
C.difficulties={
 {name="Drifter",scrap=38,detail="Smaller raids • more starting scrap"},
 {name="Dust Bowl",scrap=22,detail="Standard raids • lean supplies"},
 {name="Dead Sun",scrap=10,detail="Larger raids • tougher Ironhides"},
}
C.colors={"184636","E8DDB1","8D382A","D29F45","32465D","191F1A","8FABA1","834B62"}
C.emblems={"★","◆","☀","▲","✚","●","⚡","▼"}
C.weapons={
 {name="Ember",clip=10,refill=1.16,interval=.25,power=32,cost=0,style="Precision sidearm"},
 {name="Rattler",clip=24,refill=1.48,interval=.11,power=20,cost=130,style="Full auto"},
 {name="Sundog",clip=6,refill=1.72,interval=.68,power=92,cost=200,style="Close scatter"},
 {name="Arcwell",clip=16,refill=1.32,interval=.2,power=44,cost=320,style="Intellect pulse"},
 {name="Zenith",clip=5,refill=1.94,interval=.82,power=178,cost=480,style="Heavy lance"},
}
C.stats={"Strength","Perception","Endurance","Charisma","Intelligence","Agility","Luck"}
C.bonuses={"Carry & damage","Range & critical hits","Health & resilience","Trade & hiring","Power, tech & pulse","Speed & stamina","Rare finds & criticals"}
C.perks={
 {"Hauler","Carry 40 more salvage"},
 {"Hot hand","Deal 18% more damage"},
 {"Surveyor","Extra supplies in every cache"},
 {"Second wind","Gain 35 maximum health"},
 {"Silver tongue","Further 15% shop discount"},
 {"Reclaimer","Build for 20% less"},
 {"Technician","More industrial output"},
 {"Roadrunner","Move 15% faster"},
 {"Fortune","Double rare find chance"},
 {"Field medic","Double healing items"},
 {"Warden","Allies hit 25% harder"},
 {"Deadeye","Raise critical chance 10%"},
}
C.factions={}
-- Stations face the center of the pit. Reserve the heavy rail pair in
-- the middle and the access route to the western maintenance barn.
local piers={-30,30,-70,50,10,70,-50}
-- The contact and the district flag have distinct positions. Radio pins lead to the speaker.
for id,row in {{4,-287,95},{6,-68,-272},{2,-168,-70},{3,165,-170},{5,175,106},{8,87,94},{7,63.5,388}} do
 local site=C.locations[row[1]]
 local theta=math.rad(piers[id])
 C.factions[id]={pier=piers[id],station=W["Station"..id],sx=55.72*math.sin(theta),sz=-44-55.72*math.cos(theta),
  name=W["FName"..id],leader=W["FLeader"..id],bonus=W["FBonus"..id],pitch=W["FPitch"..id],
  stat=id,target=row[1],x=site.x*(1-1/C.countyScale)+row[2],z=site.z*(1-1/C.countyScale)+row[3]}
end
C.buildings={
-- name, width, depth, scrap, max hp, description, required electricity
 {"Scrap barricade",10,2,6,170,"Cheap cover against raiders",0},
 {"Reinforced wall",10,2,14,480,"Heavy defensive section",0},
 {"Gate",12,3,16,350,"Defended passage • allied fire",0},
 {"Watchtower",9,9,28,300,"Long range guard position",0},
 {"Arc turret",5,5,32,210,"Automatic arc defense",2},
 {"Homestead",12,10,22,260,"Shelter for three settlers",0},
 {"Apartments",14,12,40,330,"Six beds • higher rent",1},
 {"Well",6,6,14,180,"Supplies four water",0},
 {"Purifier",9,7,27,240,"Eight water • surplus exports",2},
 {"Generator",7,5,24,230,"Six grid power",0},
 {"Solar array",9,7,17,150,"Five power in daylight",0},
 {"Battery bank",6,5,18,180,"Four stored power at night",0},
 {"Greenhouse",12,10,22,200,"Feed six townspeople",1},
 {"Trading post",12,9,32,280,"Caravan income • daily",1},
 {"Clinic",12,9,26,240,"Medical supplies each dawn",2},
 {"Ammo works",10,10,30,250,"Produces reserve ammo",2},
 {"Equipment forge",12,10,40,300,"Forge equipment and armor",3},
 {"Motor pool",16,13,36,330,"Repairs and refuels vehicles",2},
 {W.RelayTitle,2,2,5,100,W.RelayInfo,0},
 {W.CargoName,14,6,0,345,W.CargoInfo,0},
}
C.enemies={
 -- max hp, speed, hit, scale, bounty
 ["Scrapper"]={72,9,10,1,7},Runner={46,16,7,1,6},Brute={180,6.5,17,2,13},
 Wrecker={155,7,25,2,16},Howler={105,8,12,2,18},Spitter={90,8,9,2,11},
 ["Scrap Hauler"]={265,13,21,3,32},Patchwork={585,6,27,4,68},Warboss={1600,7,36,5,300},
 ["Iron Chief"]={480,7,23,3,58},Colossus={1100,5,34,5,125},Collector={98,10,11,1,14},
}
C.orders={"Follow","Hold","Defend","Salvage"}
C.jobs={"Balanced","Industry","Commerce","Defense"}
C.recipes={"Supplies","Equipment","Armor"}
return C

