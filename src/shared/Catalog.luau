--!strict
-- One source of truth for client-visible names and server-side economy.
local C = {}
C.phases={"Morning","Daylight","Sunset","Siege"}
C.seconds={60,420,60,180}
C.clocks={7.4,8.5,17.4,19.7,30.9}
C.locations={
 {name="Dryline Station",x=0,z=0,detail="Protect the reservoir • deposit supplies"},
 {name="Rustwater",x=-190,z=-100,detail="Find Mara • rescue the town medic",ally="Medic",reward="Field healing",person="Mara Quinn"},
 {name="Sunken Galleria",x=155,z=-180,detail="Restore the merchant route",reward="+35 caps / day"},
 {name="Blackglass Quarry",x=-300,z=120,detail="Meet Sol • secure the mine",ally="Scout",reward="+20 scrap / day",person="Sol Reyes"},
 {name="Copperhead Works",x=220,z=110,detail="Recover the plant blueprints",ally="Engineer",reward="Unlock alloy • production",person="June Bell"},
 {name="Carrion Canyon",x=-95,z=-300,detail="Defeat the Iron Chief • find Hollis",ally="Officer",reward="Veteran support",person="Hollis West"},
 {name="Facility 19",x=40,z=310,detail="Defeat the Colossus • salvage Atlas",reward="Exoskeleton frame"},
}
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
 {name="Frontier Compact",bonus="Fortifications +50% health and two sentries",target=6},
 {name="Meridian Combine",bonus="Extra power and doubled factory output",target=5},
 {name="Freewater Confederacy",bonus="Trade revenue doubled and extra settlers",target=3},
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
 ["Iron Chief"]={480,7,23,3,58},Colossus={1100,5,34,5,125},
}
C.orders={"Follow","Hold","Defend","Salvage"}
C.jobs={"Balanced","Industry","Commerce","Defense"}
C.recipes={"Supplies","Equipment","Armor"}
return C

