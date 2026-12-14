--!strict
-- One source of truth for client-visible names and server-side economy.
local C = {}
C.phases={"Morning","Daylight","Sunset","Siege"}
C.seconds={60,420,60,180}
C.clocks={7.4,8.5,17.4,19.7,30.9}
C.locations={
 {name="Roundhouse",x=0,z=0,detail="Wake Ticket • rebuild the shed"},
 {name="Cotton Gin",x=-190,z=-100,detail="Get the wounded out of the gin",ally="Medic",reward="Field healing",person="Mara Quintero"},
 {name="Hotel Settles",x=155,z=-180,detail="Open the market on the ground floor",reward="+35 caps per dawn"},
 {name="Webb Field",x=-300,z=120,detail="Find Sol among the stripped aircraft",ally="Scout",reward="+20 scrap per dawn",person="Sol Reyes"},
 {name="Poseidon Oil",x=220,z=110,detail="Search the dead lease for a governor",ally="Engineer",reward="Locomotive governor",person="June Bell"},
 {name="Signal Hill",x=-95,z=-300,detail="Break the blockade around the mast",ally="Officer",reward="Veteran support",person="Hollis West"},
 {name="The Sink",x=40,z=310,detail="Clear the site • follow the ramp down to Atlas",reward="Exoskeleton frame"},
}
C.classes={
 {name="The Wrecker",trait="Strength +3  /  Carry 30 extra scrap",line="You see junk. I see most of a roof."},
 {name="The Ranger",trait="Perception +3  /  +10% critical chance",line="Three sets of prints. Only two coming back."},
 {name="The Old Timer",trait="Endurance +3  /  Ghoul • 45 extra health",line="I was here when that clock still kept time."},
 {name="The Smooth Talker",trait="Charisma +3  /  12% off trade and hires",line="Double my pay and I'll waive my fee."},
 {name="The Egghead",trait="Intelligence +3  /  Build for 15% less",line="You threw away the expensive half."},
 {name="The Caballero",trait="Agility +3  /  Ember deals 40% more",line="I ride alone. Unless somebody's walking."},
 {name="The Gambler",trait="Luck +3  /  +18% rare loot chance",line="I'll take whatever's behind the dent."},
 {name="The Shelter Dweller",trait="Seven free points  /  Double field kit healing",line="Nobody said the sky went all the way around."},
 {name="The Rust Bucket",trait="Assault robot  /  Resist 18% of damage",line="Warranty void. Judgment restored."},
}
C.difficulties={
 {name="Drifter",detail="Smaller raids • more starting scrap"},
 {name="Dust Bowl",detail="Standard raids • lean supplies"},
 {name="Dead Sun",detail="Larger raids • tougher Ironhides"},
}
C.colors={"184636","E8DDB1","8D382A","D29F45","32465D","191F1A","8FABA1","834B62"}
C.emblems={"★","◆","☀","▲","✚","●","⚡","▼"}
C.weapons={
 {name="Ember",clip=10,interval=.25,power=32,cost=0,style="Precision sidearm"},
 {name="Rattler",clip=24,interval=.11,power=20,cost=130,style="Full auto"},
 {name="Sundog",clip=6,interval=.68,power=92,cost=200,style="Close scatter"},
 {name="Arcwell",clip=16,interval=.2,power=44,cost=320,style="Intellect pulse"},
 {name="Zenith",clip=5,interval=.82,power=178,cost=480,style="Heavy lance"},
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
C.factions={
 {name="Basin Volunteers",bonus="Fortifications +50% health and two sentries",target=6},
 {name="The Night Shift",bonus="Extra power and doubled factory output",target=5},
 {name="Hundred Wells",bonus="Trade revenue doubled and extra settlers",target=3},
}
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
}
C.enemies={
 -- max hp, speed, hit, scale, bounty
 ["Scrapper"]={72,9,10,1,7},Runner={46,16,7,1,6},Brute={180,6.5,17,2,13},
 Wrecker={155,7,25,2,16},Howler={105,8,12,2,18},Spitter={90,8,9,2,11},
 ["Scrap Hauler"]={265,13,21,3,32},Patchwork={585,6,27,4,68},Warboss={1300,7,32,5,300},
 ["Iron Chief"]={480,7,23,3,58},Colossus={1100,5,34,5,125},
}
C.orders={"Follow","Hold","Defend","Salvage"}
C.jobs={"Balanced","Industry","Commerce","Defense"}
C.recipes={"Supplies","Equipment","Armor"}
return C

