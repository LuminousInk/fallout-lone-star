# Fallout Lone Star · World and campaign book

**Private design reference · Roundhouse · Full spoilers**

This file contains all 237 authored cues in the current campaign, including mutually exclusive scenes, radio calls, field papers, objectives and ending variations. Dialogue is reproduced verbatim. The labels identify the speaker or trigger. Values in tables describe the current prototype. Future work is marked separately.

[World](#world) · [Districts](#districts) · [Ticket](#ticket) · [Origins](#origins) · [Companions](#companions) · [Factions](#factions) · [Ironhides](#ironhides) · [Orders and Inez](#orders-and-inez) · [Endings](#endings) · [Mechanics](#mechanics) · [Wrist records](#wrist-records) · [Scope](#scope)

## World

Two hundred years after the war, a little brass conductor is still keeping a shift at an abandoned Big Spring engine shed. The local oil business is a scatter of horseheads, snapped latticework and useless steel. Someone has painted a new sign over the doors. You decide what it says.

The visual progression is the promise. You should remember which hole let the rain in, which car the first band moved into, and which light came on when Six woke up. No train takes a victory lap. Every trip outside the yard should make the place look a little more like home on your return.

**Opening**  ·  `OpeningTop`

Big Spring, two centuries on.

**Opening**  ·  `OpeningBottom`

Six sits on her rails. We build around her.

The crew chooses a settlement name, a flag design and a shared difficulty. The map uses the Big Spring setting and a compressed game layout. North is negative Z. The roundhouse is at (0, 0) and the turntable is at (0, 12). The locomotive stays in the roundhouse.

[Map in Roblox Studio](https://github.com/LuminousInk/fallout-lone-star/blob/roundhouse/Concepts/Roundhouse/map2.png) · [Yard](https://github.com/LuminousInk/fallout-lone-star/blob/roundhouse/Concepts/Roundhouse/yard5.png) · [Cast gallery](https://github.com/LuminousInk/fallout-lone-star/blob/roundhouse/Concepts/Roundhouse/Cast.md)

## Districts

| District | X | Z | Resident | Site reward |
| --- | --- | --- | --- | --- |
| Roundhouse | 0 | 0 | Ticket | Settlement |
| Cotton Gin | -190 | -100 | Mara Quintero | Field healing |
| Hotel Settles | 155 | -180 | — | +35 caps per dawn |
| Webb Field | -300 | 120 | Sol Reyes | +20 scrap per dawn |
| Poseidon Oil | 220 | 110 | June Bell | Locomotive governor |
| Signal Hill | -95 | -300 | Hollis West | Veteran support |
| The Sink | 40 | 310 | — | Exoskeleton frame |

The six discoveries are independent of the main story. The first player to recover one unlocks its page for everyone. The server keeps unread documents private.

### Roundhouse

**Map**  ·  `MapHome`

Wake Ticket. Patch the roundhouse roof.


### Cotton Gin

**Map**  ·  `MapGin`

Reach the wounded at the Cotton Gin.

**Object**  ·  `GinObject`

Wage Envelope, Cotton Gin

**Recovered text**  ·  `GinPage`

Delia, eleven days at the stand, $214.50. Take out $9 for the broken belt, which was not her fault, Mr. Pruitt, you watched it snap. Please pay what's left. Her mother's rent is due the first.


### Hotel Settles

**Map**  ·  `MapHotel`

Set up stalls in the Hotel Settles lobby.

**Object**  ·  `HotelObject`

Room Receipt, Hotel Settles

**Recovered text**  ·  `HotelPage`

Room 214, two nights, one roll-away cot for the boy. Breakfast comped because the sale ran late. Paid in full by M. Alvarado, Sweetwater. Please tell the desk the boy has lost three keys already.


### Webb Field

**Map**  ·  `MapWebb`

Find Sol in the gutted hangars.

**Object**  ·  `WebbObject`

Flight Instructor's Notes

**Recovered text**  ·  `WebbPage`

Student flew the pattern twice and landed long both times. Wind southwest, gusting past forty. Told him in Texas the wind owes nobody a straight line. Same time Thursday. Bring a thermos, the tower heater quit.


### Poseidon Oil

**Map**  ·  `MapOil`

Look for a governor in the dead oil lease.

**Object**  ·  `OilObject`

Pumper's Route Sheet

**Recovered text**  ·  `OilPage`

Leases 14 through 22. Checked tanks, greased the horseheads, found a rattler in the pump shed at 19 again. Truck's brake pedal is soft. Told Gil twice. Home for supper if the road's dry.


### Signal Hill

**Map**  ·  `MapSignal`

Break the roadblock around the radio mast.

**Object**  ·  `SignalObject`

Radio Operator's Log

**Recovered text**  ·  `SignalPage`

0200 quiet. 0340 a trucker asked for the nearest diner, sent him to Colorado City. 0415 a woman wanted to reach her sister in Abilene. I patched them through. They talked until sunup. Coffee's gone.


### The Sink

**Map**  ·  `MapSink`

Clear the entrance. Follow the ramp down to Atlas.

**Object**  ·  `SinkObject`

Shift Note, Pump Gallery

**Recovered text**  ·  `SinkPage`

Pump 3 still thumps on startup. The valve crew says it's fine. Left my thermos on the third step, whoever finds it can have the tea. Someone keeps drawing a mustache on the safety poster. Funny. Stop it.


## Ticket

Wake the brass conductor beside the turntable. Each player can claim one background response. The help response starts with the current objective. Tracking the part marks Poseidon Oil.

**Ticket**  ·  `TicketWake`

Mind the step. Nobody has boarded my platform in two hundred years, and I kept your seats anyway. Is this your stop, or are you only passing through?

**Player**  ·  `TicketHelp`

I could use a hand getting started.

**Ticket**  ·  `TicketAdvice`

Cases along the south fence hold scrap. Twelve fixes the roof, fourteen digs a well. Dry bunks and water bring people.

**Player**  ·  `TicketBack`

Back

**Player**  ·  `TicketGo`

I'll head out.

**Player**  ·  `TicketEngineAsk`

Could that locomotive ever run again?

**Ticket**  ·  `TicketEngine`

Six stays on her rails, now and always. Her reactor still has a pulse, though. It lacks a governor, and the only one I know of is somewhere in the Poseidon Oil yard. Ask June Bell.

**Player**  ·  `TicketTrack`

Put it on my map.

**Player**  ·  `TicketSeeYou`

Thanks, Ticket. I'll find June.

**Player**  ·  `TicketNext`

What's the next stop, Ticket?

**Player**  ·  `TicketLeave`

See you on the platform.


### Shelter and reactor

**Yard**  ·  `SealFirst`

Fix the roundhouse roof first.

**Yard**  ·  `ShedPatched`

Roof patched. Three bunks ready. A well costs 14 scrap.

**Yard**  ·  `PartMissing`

No governor yet. Search the old lease at Poseidon Oil.

**Yard**  ·  `PowerOn`

No. 6 hums. Every bulb in the yard catches at once.

**Yard**  ·  `NewsFirstBand`

The first band takes the boxcars. Market's open.


## Origins


### 1 · The Wrecker

Strength +3  /  Carry 30 extra scrap
**One-time benefit from Ticket** · 12 communal scrap

**Manifest**  ·  `WreckerIntro`

Give me a crowbar and one afternoon and I'll give you a roof.

**The Wrecker**  ·  `WreckerOffer`

That rusted gantry is worth pulling down. Say the word, Ticket.

**Ticket**  ·  `WreckerReply`

Pull it. The gantry belonged to the company and the company has no objection. Twelve scrap from the shed account. Mind the falling end.


### 2 · The Ranger

Perception +3  /  +10% critical chance
**One-time benefit from Ticket** · Track the Cotton Gin

**Manifest**  ·  `RangerIntro`

Tracks go in heavy and come out light. Somebody lost a load here.

**The Ranger**  ·  `RangerOffer`

Two trails run out of here. Which one do the people use, Ticket?

**Ticket**  ·  `RangerReply`

The nearer one. It ends at the Cotton Gin, where a medic still keeps a ward. I've marked it on your map. Bring clean cloth if you can find any.


### 3 · The Old Timer

Endurance +3  /  Ghoul • 45 extra health
**One-time benefit from Ticket** · 2 field kits

**Manifest**  ·  `OldTimerIntro`

I stood on this platform before the bombs. They never did fix that clock.

**The Old Timer**  ·  `OldTimerOffer`

Ticket. I rode your line the year before the bombs. Any kits left?

**Ticket**  ·  `OldTimerReply`

I remember you on the early train, always the last one aboard. Two field kits are in the lost luggage rack. They have waited long enough.


### 4 · The Smooth Talker

Charisma +3  /  12% off trade and hires
**One-time benefit from Ticket** · 40 caps

**Manifest**  ·  `SmoothTalkerIntro`

Friendly face, fair price, and I never say the first number.

**The Smooth Talker**  ·  `SmoothTalkerOffer`

Evening, Ticket. Lovely brass. Does the line still honor discounts?

**Ticket**  ·  `SmoothTalkerReply`

Forty caps in the unclaimed fares box. Nobody ever came back for them. Charm ought to pay something.


### 5 · The Egghead

Intelligence +3  /  Build for 15% less
**One-time benefit from Ticket** · Track Poseidon Oil

**Manifest**  ·  `EggheadIntro`

Every machine carries a serial plate. I intend to read this one's.

**The Egghead**  ·  `EggheadOffer`

Your ledger must list No. 6's parts. Who made the governor?

**Ticket**  ·  `EggheadReply`

Poseidon Oil, southeast of the yard. I've marked it. The invoice was never paid, so ask for the manager and mention it.


### 6 · The Caballero

Agility +3  /  Ember deals 40% more
**One-time benefit from Ticket** · 45 reserve

**Manifest**  ·  `CaballeroIntro`

One horse, one gun, one good hat. Add a roof and I'll stay for supper.

**The Caballero**  ·  `CaballeroOffer`

Six rounds and a long road, Conductor. I would hate to run dry.

**Ticket**  ·  `CaballeroReply`

Forty-five rounds in the guard's locker, never fired. Take them, friend. Aim at something that deserves them.


### 7 · The Gambler

Luck +3  /  +18% rare loot chance
**One-time benefit from Ticket** · 15 to 65 caps

**Manifest**  ·  `GamblerIntro`

I'd bet my last cap there's a stash behind that dent.

**The Gambler**  ·  `GamblerOffer`

Flip a coin for whatever's in the till, Ticket. I'll call it.

**Ticket**  ·  `GamblerReply`

Call it. The till pays somewhere between fifteen and sixty-five caps, and the coin picks the number.


### 8 · The Shelter Dweller

Seven free points  /  Double field kit healing
**One-time benefit from Ticket** · 3 field kits

**Manifest**  ·  `ShelterDwellerIntro`

Eleven years under a ceiling I could count. This one has no edges.

**The Shelter Dweller**  ·  `ShelterDwellerOffer`

Excuse me, is there a first aid cabinet? We kept ours by the door.

**Ticket**  ·  `ShelterDwellerReply`

Under the ticket counter. Red lid, three kits, never opened. Please close it behind you. A door left open invites a draft.


### 9 · The Rust Bucket

Assault robot  /  Resist 18% of damage
**One-time benefit from Ticket** · 1 plate, up to 3

**Manifest**  ·  `RustBucketIntro`

Chassis online. Courtesy subroutine cracked. Ask me anything twice.

**The Rust Bucket**  ·  `RustBucketOffer`

Self-diagnostic shows a plating deficit. Requesting spare stock.

**Ticket**  ·  `RustBucketReply`

Authorized. One plate from the surplus bin, bay two. The last owner stopped needing it two centuries ago.


## Companions

After securing a district, recruit its specialist through the crew menu at home. The town also has traders, residents and contract guards. Inez appears through the late story branch. Each specialist below has an account of Bullhorn.

**Player**  ·  `Recruit`

Come to the yard. We'll find you a bunk.

**District**  ·  `ClearFirst`

Clear this district first, then come back.


### Mara Quintero · Medic

**Mara Quintero**  ·  `MaraRumor`

Last week an Ironhide limped in with glass in his back. Bullhorn had rolled his truck over just to watch it bounce. The man begged me to hurry so he could get back in line for another.

After the roof is fixed and the Cotton Gin is secure, the leader can choose the ward for a field kit per player at dawn, give the workers two bunks, or postpone the decision.

**Player**  ·  `MaraAsk`

What do you need, Mara?

**Mara**  ·  `MaraOffer`

I've got two spare beds and no room for them in the back. Put them in your shed and I'll run a ward there. Or the cotton girls get them. They sleep in shifts out there, a whole crew on one mattress.

**Leader**  ·  `MaraWard`

Set up the ward in our shed.

**Leader**  ·  `MaraBeds`

Give the beds to the cotton girls.

**Leader**  ·  `MaraLater`

Let me think it over.

**Consequence**  ·  `WardBuilt`

Mara's ward is open. Everyone draws a field kit at dawn.

**Consequence**  ·  `BedsBuilt`

The cotton girls take the beds. Two more bunks fill up.


### Sol Reyes · Scout

**Sol Reyes**  ·  `SolRumor`

From the tower I watched the three crews race the Webb runway. Winner gave the orders for a month. One night Bullhorn drove it backwards, straight through all three, and parked on the finish line. Nobody raced again.


### June Bell · Engineer

**June Bell**  ·  `JuneRumor`

Blue horn calls the Tank Rats, red the Stampede, white the Dog Boys. Pulled off rig air lines, so each one carries for miles. Wire all three to one man and the county answers him. I'd have done it cleaner.


### Hollis West · Officer

**Hollis West**  ·  `HollisRumor`

It came over the open channel at 0300 and I logged it. Sixteen miles of one man laughing with an engine screaming under him. Then a crash. Then more laughing. I doubled the watch on the mast and haven't slept right since.


## Factions

On day 3 or later, a deployed player with the matching attribute at 10 can sponsor an alliance by talking to the leader in a claimed district. Any crew member can track a leader using Radio. A strict majority of deployed players seals a pact. While the ballot remains open, players can change their votes. If every deployed player votes and no choice has a majority, the largest count wins. A tied host choice wins, otherwise the lower numbered channel wins. After signing, the server clears the ballot and retains other eligible sponsorships. First signature sets the primary ally. Four signatures are possible. Independence remains an option.

| Attribute | Faction and leader | Place | Benefit | Locks out |
|---|---|---|---|---|
| Strength | Webb Field Rescue Corps · Sergeant Lupe Haskell | Webb Field | 40% stronger roundhouse, fire support | Settles Mutual Holdings |
| Perception | Texas Republic · Colonel Amos Treadwell | Signal Hill | Two sentries, 50% stronger fortifications | Spur Line Riders |
| Endurance | Our Lady of the Gin · Mother Consolata Vega | Cotton Gin | Healing aura, extra field kit at dawn | Keepers of Poseidon Oil |
| Charisma | Settles Mutual Holdings · Branch Agent Wendell-7 | Hotel Settles | Trade converts hostile patrols to guards, 45 caps per dawn | Webb Field Rescue Corps |
| Intelligence | Keepers of Poseidon Oil · Keeper Odessa Lamb | Poseidon Oil | Five power and double output after generator restoration | Our Lady of the Gin |
| Agility | Spur Line Riders · Cutter Rawls | Roundhouse outskirts | Halved travel cooldown and fuel use | Texas Republic |
| Luck | Hundred Wells · Dowser Winona Pruitt | The Sink | Double trade revenue, two arrivals per dawn after the first band if supported | Settles Mutual Holdings unless already signed, then Webb Field |

The asymmetric water pact keeps one named rival per signature. If the corporate trade contract comes first the prospectors accept it. The prospective lockout is recomputed before every ballot. The decisions view records the date, ally and foreclosed option. All four consequences can appear in the epilogue. The old single-choice codes map to the new factions by benefit.

### Webb Field Rescue Corps

**Strength 10** · Webb Field · Speaker at X -287, Z 95

**Channel**  ·  `FName1`

Webb Field Rescue Corps

**Contact**  ·  `FLeader1`

Sergeant Lupe Haskell

**Radio**  ·  `FPitch1`

Armored rescuers who pull people out first, then clear a path with flame carts. They mend walls and never leave one half done.

**Pact effect**  ·  `FBonus1`

+40% base fortitude via repairs, flame support

**Sergeant Lupe Haskell**  ·  `FGreeting1`

Hold still, I'm counting your pulse. Good, you have one. I'm Sergeant Haskell of Webb Field, and I pull people out of whatever fell on them. I want a pact with your town. Now who's still under that shed?

**Sponsor**  ·  `FReply1`

I can shoulder a fallen beam. Where do I start?

**Sergeant Lupe Haskell after signing**  ·  `FAllied1`

My cinder carts sit on your north wall. Six Ironhides came out of the east fire on my crew's backs and they're in our own field tent now, so nobody finishes them while I'm standing here.


### Texas Republic

**Perception 10** · Signal Hill · Speaker at X -68, Z -272

**Channel**  ·  `FName2`

Texas Republic

**Contact**  ·  `FLeader2`

Colonel Amos Treadwell

**Radio**  ·  `FPitch2`

Signal Hill's officers answer for forty counties and can reach three. Sign with them and your walls get sentries and an official seal.

**Pact effect**  ·  `FBonus2`

+50% fortification health, two sentries

**Colonel Amos Treadwell**  ·  `FGreeting2`

I am Colonel Treadwell of the Texas Republic, and Big Spring has always been inside it. I'd like your signature on an alliance so I can finally report that I found you. The capital last wrote eighty years ago.

**Sponsor**  ·  `FReply2`

I see farther than your maps do. Point me at a gap.

**Colonel Amos Treadwell after signing**  ·  `FAllied2`

I've filed Big Spring as a county seat. The borders come off an old map and part of the county is now a lake. Your two sentries are on my rolls. Send me their full names.


### Our Lady of the Gin

**Endurance 10** · Cotton Gin · Speaker at X -168, Z -70

**Channel**  ·  `FName3`

Our Lady of the Gin

**Contact**  ·  `FLeader3`

Mother Consolata Vega

**Radio**  ·  `FPitch3`

Sisters who held a gin house through two centuries of sieges. Wounds close near them and a field kit waits at your door each dawn.

**Pact effect**  ·  `FBonus3`

Restorative aura, +1 field kit per dawn

**Mother Consolata Vega**  ·  `FGreeting3`

Peace be with you. I am Mother Consolata. I counted your wall twice from the road and the north corner leaks. My sisters have held a gin house through more sieges than I can name. Come to vespers and we will hold your town.

**Sponsor**  ·  `FReply3`

I can stand a whole night's watch. Put me on your wall.

**Mother Consolata Vega after signing**  ·  `FAllied3`

I buried eleven sisters at the north corner and read each the office with a sling on my shoulder. Curfew is the dusk bell. After it, anyone outside gets a lamp before a question.


### Settles Mutual Holdings

**Charisma 10** · Hotel Settles · Speaker at X 165, Z -170

**Channel**  ·  `FName4`

Settles Mutual Holdings

**Contact**  ·  `FLeader4`

Branch Agent Wendell-7

**Radio**  ·  `FPitch4`

Hotel robots chasing profit for dead shareholders and building more of themselves. They pay 45 caps a dawn and call off the collectors.

**Pact effect**  ·  `FBonus4`

+45 caps per dawn, collections patrols turn allied

**Branch Agent Wendell-7**  ·  `FGreeting4`

Good evening. I am Wendell-7 of Settles Mutual. Your town is two centuries behind on rent and I would sooner partner than repossess. Forgive my hands, they build when I am pleased. I count six idle workbenches behind you.

**Sponsor**  ·  `FReply4`

Let's strike a trade deal. Pull your patrols, I'll pay on time.

**Branch Agent Wendell-7 after signing**  ·  `FAllied4`

My patrols guard your gate and invoice the raiders they stop. May I buy your scrap pile? I have measured it twice. It comes to eleven robots, and I have pictured every one.


### Keepers of Poseidon Oil

**Intelligence 10** · Poseidon Oil · Speaker at X 175, Z 106

**Channel**  ·  `FName5`

Keepers of Poseidon Oil

**Contact**  ·  `FLeader5`

Keeper Odessa Lamb

**Radio**  ·  `FPitch5`

A red-veiled keeper and her flock oil and sing over every machine they find, and the machines hum on. Bring power and factories double.

**Pact effect**  ·  `FBonus5`

+5 power, 2x factory output once locomotive is online

**Keeper Odessa Lamb**  ·  `FGreeting5`

I am Odessa Lamb, Keeper of Poseidon Oil. The lens lets the machines see I mean them well, and the spokes carry my hands where I cannot reach. I want your power house in my vigil. The humming stops if I skip a word.

**Sponsor**  ·  `FReply5`

I can read your dials. Show me which ones you pray to.

**Keeper Odessa Lamb after signing**  ·  `FAllied5`

Each dawn I say my mother's card over your valves. It says turn the red wheel until it sighs. I never learned what the sigh is for. The town sleeps well when it comes.


### Spur Line Riders

**Agility 10** · Roundhouse · Speaker at X 88, Z 78

**Channel**  ·  `FName6`

Spur Line Riders

**Contact**  ·  `FLeader6`

Cutter Rawls

**Radio**  ·  `FPitch6`

Mounted couriers who reach any camp by nightfall. Fast travel cooldown is halved and vehicles run twice as far on the same fuel.

**Pact effect**  ·  `FBonus6`

Fast travel cooldown halved, vehicle fuel lasts 2x

**Cutter Rawls**  ·  `FGreeting6`

I'm Cutter Rawls. Hello, goodbye, are you in? I carry a pouch for the next town and I don't stop for anyone, so decide while my horse is still drinking.

**Sponsor**  ·  `FReply6`

Give me a pouch and a ten minute head start.

**Cutter Rawls after signing**  ·  `FAllied6`

Your trucks go twice as far now. I won't let a mechanic idle an engine, and I've told every rider the same. Letters I'll carry anywhere. Waiting around for the answer I won't.


### Hundred Wells

**Luck 10** · The Sink · Speaker at X 58, Z 289

**Channel**  ·  `FName7`

Hundred Wells

**Contact**  ·  `FLeader7`

Dowser Winona Pruitt

**Radio**  ·  `FPitch7`

They call it Hundred Wells and count ninety-one. The rest are a bet nobody collected. Trade pays double and your town grows faster.

**Pact effect**  ·  `FBonus7`

Double trade income, faster settlement growth

**Dowser Winona Pruitt**  ·  `FGreeting7`

Pull up a chair, I'm Winona and we're one short at the table. I'm dealing you in for a pact between our towns. You ante a well, I ante a well, and the rods call the winner. They were wrong once.

**Sponsor**  ·  `FReply7`

I've never lost a coin toss. Flip for the pact.

**Dowser Winona Pruitt after signing**  ·  `FAllied7`

We lost nine dowsers to the new shaft before the tenth hit water. Your share of the well is in my ledger, with the funeral bill beside it.


## Ironhides

Bullhorn is the biggest green mutant anybody in the basin has seen. His crown is a broken cooling fan. His three shoulder horns each used to summon a different gang. Drivers argue about how he won them. The giveaway is that he can call all three and nobody dares stay home.

| Day | Beat |
|---|---|
| 1–2 | An open radio, a scout and the first hauler. A wall changes the conversation. |
| 6–15 | Crews compete for the spoils. The first jury-rigged walkers enter the rotation. |
| 30–49 | The bets turn sour. The boss gives the drivers one last chance. |
| 50 | Bullhorn comes in person. Separate health thresholds call Tank Rats, Stampede and Dog Boys. If he survives, the day cannot advance. |
| 51–59 | Only a surviving crew can search his pack. Three copies of the same order expose the sealed FEV tanker and the succession fraud. Inez can join at a water cost or leave her truck behind. With the pack unread, nobody knows. |
| 60 | Three would-be bosses arrive to claim one crown. On victory the crew can revisit their path and read an ending shaped by the people they chose. |

### Day 1

**Ironhide scout**  ·  `Scout1`

Boss, there's smoke at the old railyard.

**Bullhorn**  ·  `Boss1`

Smoke means a door. Go knock it down.


### Day 2 · Barricade, wall or gate present

**Ironhide scout**  ·  `Wall1`

They put up a wall, boss.

**Bullhorn**  ·  `Wall2`

How high?

**Ironhide scout**  ·  `Wall3`

Taller than the plow truck.

**Bullhorn**  ·  `Wall4`

A wall? They built me something to break! Bring every truck!


### Day 2 · No wall

**Ironhide scout**  ·  `NoWall1`

No wall yet, boss. Just fence wire.

**Bullhorn**  ·  `NoWall2`

Guards?

**Ironhide scout**  ·  `NoWall3`

A kid on a roof with a pipe.

**Bullhorn**  ·  `NoWall4`

A kid and a pipe? I'll take the roof off first. Fire up the engine.


### Day 6

**Bullhorn**  ·  `Boss6`

First crew through the gate keeps the yard! Last one through eats my exhaust!


### Day 15

**Tank Rat**  ·  `TankRat15`

Boss, the walker fell over again. Left leg's a lamppost, right one's a crane arm.

**Bullhorn**  ·  `Boss15`

Stand it up and send it back in! I want to hear it hit something!


### Day 30

**Bullhorn**  ·  `Boss30`

Thirty days and that gate still stands. Somebody promised me a week. I remember who.


### Day 49

**Bullhorn**  ·  `Boss49`

Every crew had its turn. That's the end of turns. Tomorrow I come myself.


### Day 50

**Bullhorn**  ·  `Boss50`

Hold that flag higher, boy. The whole county should see who I'm about to flatten.

**Arrival**  ·  `BossArrives50`

WHO BUILT THIS PLACE? STEP UP. I WANT TO SHAKE YOUR HAND BEFORE I BREAK IT.

**Bullhorn**  ·  `CallTankRats`

TANK RATS! BRING THE IRON! SOMEBODY IS STILL BREATHING IN HERE!

**Bullhorn**  ·  `CallStampede`

STAMPEDE! RED HORN! RUN THEM DOWN OR I RUN YOU DOWN!

**Bullhorn**  ·  `CallDogBoys`

DOG BOYS! WHITE HORN! I'M JUST GETTING WARM, GET OVER HERE!

**Tank Rats**  ·  `RatsOnDeath`

He's finished! Grab the horns off him before the others see!


## Orders and Inez

The pack becomes searchable after a successful day 50 defense and remains available until victory. Searching it unlocks the information for the party. Without the search, Inez never appears. The leader can take her crew in at a continuing cost of two water, turn them away for 120 scrap, or leave the decision open.

**Yard**  ·  `NewsPack`

Bullhorn is down. His pack waits at the gold marker.

**Bullhorn’s orders**  ·  `Orders`

TANK CAR 17, WEST SIDE OF THE YARD. FEV IN IT, THE STUFF THAT MADE ME AND ALL YOU. DRAG THE WHOLE TANK TO MY CHAIR AND YOU GET FIRST CRACK AT MY CROWN. Three copies in one heavy hand. Each ends DON'T TELL THE OTHER TWO.

**Player**  ·  `OrdersTake`

Keep the orders.

**Inez**  ·  `InezOffer`

Nine of us drove for the Ironhides until the last horn went quiet. We know every road, well and culvert the crews will use. Take us in. We'll scout for you if you can spare two water.

**Leader**  ·  `InezYes`

Park in the yard. We'll find the water.

**Leader**  ·  `InezNo`

Go east on foot. The truck stays.

**Leader**  ·  `InezLater`

Give me a minute.

**Consequence**  ·  `KeepInez`

Inez and her drivers stay. They draw two water.

**Consequence**  ·  `SendInez`

Inez and her drivers leave. Their truck stays, worth 120 scrap.


### Day 60 · Succession

**Dog Boys**  ·  `Dogs60`

Open up. I'm the Ironhides' new boss.

**Tank Rats**  ·  `Rats60`

Bullhorn told me himself. The crown is mine, and so is that gate.

**Stampede**  ·  `Stampede60`

Move, both of you. He picked me, and I'm first through the gate.


## Endings

A surviving settlement receives one outcome from the first group. The primary pact comes next, followed by other allies in channel order, or the independence outcome if there are no allies. Mara’s choice takes priority over the reactor outcome. Ticket closes the ending if awakened.

### The crew and the pack

**Outcome**  ·  `EndInezIn`

Inez drew her nine drivers into a motor pool schedule and the yard started eating on time. By spring she knew which wells ran clean and which only looked it.

**Outcome**  ·  `EndInezOut`

Inez went east on foot with her nine drivers. Her truck sat in the yard until June, when somebody figured out the starter. It still smells like her cigarettes.

**Outcome**  ·  `EndInezUndecided`

Inez waited at the flag three nights and got no answer. On the fourth morning her drivers were gone. Somebody swore they heard engines headed east.

**Outcome**  ·  `EndUnread`

Bullhorn's pack hung on a nail in the roundhouse for years, buckled shut. Kids dared each other to touch the strap. Grown men bet on what was inside.


### Allegiances

**Independent**  ·  `EndIndependent`

No banner flies over the yard but the one you painted. Delegations come every spring with offers. They leave with a drink of water and the same answer.

**Webb Field Rescue Corps**  ·  `FEnding1`

Webb Field's cinder carts guard the wall and its armor stands in the doorways. Its medics run a field tent for whoever the fire spat out, raider or not.

**Texas Republic**  ·  `FEnding2`

The Republic's flag flies over Big Spring and two sentries hold the wall in ancient uniforms. Treadwell mails reports to a capital that never answers.

**Our Lady of the Gin**  ·  `FEnding3`

Our Lady of the Gin holds the north wall and rings the dusk bell. Children in Big Spring learn to bar a door and bandage a leg before they learn to read.

**Settles Mutual Holdings**  ·  `FEnding4`

Settles Mutual opened a branch on the square and builds a robot every few days from scrap nobody remembers selling. Statements still reach the dead.

**Keepers of Poseidon Oil**  ·  `FEnding5`

Keeper Odessa walks the workshops each dawn with the old words and the machines keep running. Nobody asks what the words mean, least of all her.

**Spur Line Riders**  ·  `FEnding6`

The Spur Line riders pass through every morning, dust trailing, and never wait for the answer. Letters reach towns that haven't replied in a century.

**Hundred Wells**  ·  `FEnding7`

Hundred Wells carts water and cash into Big Spring every week. Market stalls multiply faster than anyone planned, and half of them changed hands on a coin.


### The yard

**Outcome**  ·  `EndWard`

Mara trained the night watch to set bones and sew skin. Her door sign reads KNOCK FIRST, BLEED SECOND. The ward runs from a shed corner and never closes.

**Outcome**  ·  `EndBeds`

The cotton girls painted their names over the bunks. By midsummer they ran the boardinghouse. By fall they were hiring.

**Outcome**  ·  `EndPower`

The first night the yard lights stayed on, somebody strung bulbs along the turntable rail. People who had never seen the whole yard walked it end to end and back.

**Outcome**  ·  `EndTicket`

Ticket keeps a spike of punched tickets on the counter, one for each new arrival. The spike is full. Somebody ordered a second one from the hardware cart.


## Mechanics

- A party of one to four chooses individual backgrounds. The host sets a common difficulty, a settlement name, two colors and an emblem. Players can disagree over an alliance and the host breaks ties.
- The workday has a one-minute morning, seven minutes of daylight and one minute of sunset. The crew can vote to advance any preparation phase. A three-minute siege clock is an estimate. The last attackers still have to fall. A breach restarts the day with fewer communal supplies and emergency reserves.
- Learn the yard by waking Ticket, then scavenge for the roof and a manual well. The first band brings three settlers where there are enough bunks, food and water. Collect deliveries automatically on returning home. Selling salvage is optional. Payouts come from bounties, districts, dawn bonuses, rent, trade, water exports and special dialogue.
- Staff six residential and service building types, two kinds of factory and a motor pool. Build, rotate, repair, upgrade, switch off or remove player structures. Demolition is currently limited to built structures and breakable containers. The surrounding city is authored scenery.
- Search the dead Poseidon Oil lease for the governor, fit it to the stationary No. 6, then grow the grid with generators, solar and storage. Guard the shed and keep services within capacity. Specialist staffing priorities favor industry, commerce or defense.
- Fight for regional control, claim salvage and build a crew. Squad orders cover follow, hold, defend and salvage. Individual allies can heal, scout, repair or lead. The buggy and truck start broken. The truck carries scrap. Keep a staffed motor pool for servicing them.
- Five fictional first-person equipment choices share the upgrade economy. A difficult underground route unlocks the Atlas frame. A staffed forge upgrades it. Seven attributes and twelve perks improve hauling, durability, trade, fabrication, scavenging, movement and combat. Every background has a different Ticket exchange and benefit.
- Difficulty changes the number and toughness of attackers, incoming damage and starting scrap. Drifter starts with 38, Dust Bowl 22 and Dead Sun 10. The first roof and well cost 26 before background discounts. A late-game win requires clearing day 60. The log records the crew’s route and missed choices. Enter opens a conditional epilogue.

### Difficulty

| Difficulty | Starting scrap | Wave size multiplier | Description |
| --- | --- | --- | --- |
| Drifter | 38 | 0.72 | Smaller raids • more starting scrap |
| Dust Bowl | 22 | 1 | Standard raids • lean supplies |
| Dead Sun | 10 | 1.23 | Larger raids • tougher Ironhides |

### Progression

Every attribute starts at 3. The first seven origins commit three of seven points to their specialty. The two generalists keep all seven. Each attribute caps at 10. Players start with 95 caps, 2 kits and 80 reserve. Level cost is 80 plus 40 times current level. Each level grants an attribute point. Even levels grant a perk point.

| Attribute | Effect |
| --- | --- |
| Strength | Carry & damage |
| Perception | Range & critical hits |
| Endurance | Health & resilience |
| Charisma | Trade & hiring |
| Intelligence | Power, tech & pulse |
| Agility | Speed & stamina |
| Luck | Rare finds & criticals |

| Perk | Effect |
| --- | --- |
| Hauler | Carry 40 more salvage |
| Hot hand | Deal 18% more damage |
| Surveyor | Extra supplies in every cache |
| Second wind | Gain 35 maximum health |
| Silver tongue | Further 15% shop discount |
| Reclaimer | Build for 20% less |
| Technician | More industrial output |
| Roadrunner | Move 15% faster |
| Fortune | Double rare find chance |
| Field medic | Double healing items |
| Warden | Allies hit 25% harder |
| Deadeye | Raise critical chance 10% |

### Settlement

The roof adds three beds and three food. Sustainable population is the lowest of food, water and beds, capped at 30. A shortage costs one resident at dawn. Up to three arrive in the first band. Later growth is one per dawn or two with Hundred Wells. Inez consumes two water. The first settlers open trade.

No. 6 provides the first eight grid units. Generators add six each, solar adds five outside sieges and batteries add four during sieges. Intelligence and the Keepers can raise output. Watchtowers and the last five service buildings each need a resident. Tiers increase output. Staff priorities are Balanced, Industry, Commerce, Defense.

| Construction | Footprint | Scrap | Base HP | Power draw | Function |
| --- | --- | --- | --- | --- | --- |
| Scrap barricade | 10 × 2 | 6 | 170 | 0 | Cheap cover against raiders |
| Reinforced wall | 10 × 2 | 14 | 480 | 0 | Heavy defensive section |
| Gate | 12 × 3 | 16 | 350 | 0 | Defended passage • allied fire |
| Watchtower | 9 × 9 | 28 | 300 | 0 | Long range guard position |
| Arc turret | 5 × 5 | 32 | 210 | 2 | Automatic arc defense |
| Homestead | 12 × 10 | 22 | 260 | 0 | Shelter for three settlers |
| Apartments | 14 × 12 | 40 | 330 | 1 | Six beds • higher rent |
| Well | 6 × 6 | 14 | 180 | 0 | Supplies four water |
| Purifier | 9 × 7 | 27 | 240 | 2 | Eight water • surplus exports |
| Generator | 7 × 5 | 24 | 230 | 0 | Six grid power |
| Solar array | 9 × 7 | 17 | 150 | 0 | Five power in daylight |
| Battery bank | 6 × 5 | 18 | 180 | 0 | Four stored power at night |
| Greenhouse | 12 × 10 | 22 | 200 | 1 | Feed six townspeople |
| Trading post | 12 × 9 | 32 | 280 | 1 | Caravan income • daily |
| Clinic | 12 × 9 | 26 | 240 | 2 | Medical supplies each dawn |
| Ammo works | 10 × 10 | 30 | 250 | 2 | Produces reserve ammo |
| Equipment forge | 12 × 10 | 40 | 300 | 3 | Forge equipment and armor |
| Motor pool | 16 × 13 | 36 | 330 | 2 | Repairs and refuels vehicles |

### Placement and repairs

A crew can place up to 90 structures within a 74-stud radius. Placement checks keep the turntable, shed, tracks, vehicles, players and occupied footprints clear. Rotate in quarter turns. Upgrading costs the base scrap price times the current tier, up to tier 3. Repair costs one scrap per 28 missing health, rounded up. Only the leader can remove a structure for half the base price, rounded down.

### Income and production

- Dawn grants 85 XP, full health and 35 caps per player plus settlement income. With trading open, occupied beds pay 4 caps each. Each operating trading post pays 24, Hotel Settles pays 35 and surplus water pays 2 per unit. Commerce multiplies trade by 1.5. Hundred Wells doubles trade. Settles Mutual adds 45.
- Residents recover up to 10 scrap daily. Webb Field adds 20. A crew assigned to salvage adds 5 per member. Selling 10 scrap earns 15 caps plus Charisma.
- The ammo works produces 30 reserve per active tier before multipliers. Forge recipes cover supplies, equipment and armor. Industry gives 1.5× output. Securing Poseidon Oil adds 30%. Intelligence, Technician and the Keepers can increase production further.
- The Atlas frame requires recovery at The Sink and a powered, staffed forge. Upgrade costs are 30, 50 and 70 scrap. The frame adds 70 carry capacity.

### Scavenging and rewards

A cache yields 8 to 15 scrap within carry limits, with 11 extra in a locker and 6 for Surveyor. Base capacity is 38 plus six times Strength. A find also pays 15 XP and 3 to 10 caps. Each district pays everyone 90 XP and 65 caps. A signed pact pays everyone 90 XP and 40 caps. A rescue pays the helper 30 XP and 12 caps.

### Crew, supplies and travel

Fast travel requires a claimed destination, a player on foot and a preparation phase. The default cooldown is 15 seconds. The roster admits eight hires. Named recruits cost 40 caps. Contract guards cost 70 and take 12 caps from the leader at dawn or leave. Orders are Follow, Hold, Defend, Salvage. A buggy and cargo truck use fuel. An active motor pool restores fuel and condition. Riders halve fuel use and fast travel cooldown.

| Purchase | Base caps |
| --- | --- |
| 45 reserve | 22 |
| Field kit | 18 |
| 18 scrap | 35 |
| Armor plate | 105 |

Charisma reduces shop prices by 3% per point. Smooth Talker adds a 12% discount and Silver tongue adds 15%. Egghead and Reclaimer multiply build cost by 0.85 and 0.8 respectively.

### First-person equipment

| Item | Style | Capacity | Base game power | Caps |
| --- | --- | --- | --- | --- |
| Ember | Precision sidearm | 10 | 32 | 0 |
| Rattler | Full auto | 24 | 20 | 130 |
| Sundog | Close scatter | 6 | 92 | 200 |
| Arcwell | Intellect pulse | 16 | 44 | 320 |
| Zenith | Heavy lance | 5 | 178 | 480 |

### Sieges

Wave size grows with day, party size and building count. The base list caps at 79 before special additions. The first hauler arrives on day 2. Regular haulers enter from day 6, walkers from day 15 and a Colossus every fifth day. Bullhorn must fall on day 50. Day 60 adds another walker. Downed players have a 15-second rescue window. A revive restores 60% of health. A timeout returns the player to the yard with 60% of carried scrap. A breach resets the core to 720, keeps 70% of communal scrap with a minimum of 35 and restarts the same day.

| Enemy | Base HP | Speed | Base game damage | Bounty |
| --- | --- | --- | --- | --- |
| Brute | 180 | 6.5 | 17 | 13 |
| Collector | 98 | 10 | 11 | 14 |
| Colossus | 1100 | 5 | 34 | 125 |
| Howler | 105 | 8 | 12 | 18 |
| Iron Chief | 480 | 7 | 23 | 58 |
| Patchwork | 585 | 6 | 27 | 68 |
| Runner | 46 | 16 | 7 | 6 |
| Scrap Hauler | 265 | 13 | 21 | 32 |
| Scrapper | 72 | 9 | 10 | 7 |
| Spitter | 90 | 8 | 9 | 11 |
| Warboss | 1300 | 7 | 32 | 300 |
| Wrecker | 155 | 7 | 25 | 16 |

### Controls and saves

WASD moves, Shift sprints, C crouches, E interacts and H uses a field kit. Click to fire, right click to aim, R to reload, 1–5 to equip and F to exit a vehicle. In survey mode WASD pans, Q and E turn, scroll zooms, R rotates the plan and X cancels. V opens the pack. A unanimous ready vote by deployed players skips a preparation phase.

Tab opens the wrist device. M shows the map, T the yard, B construction, J the crew, P the seven radio channels, N recovered documents and K character progression. G votes to advance during preparation. L opens the guide and Studio save controls. Q backs out.

**Saving** — In Studio, export a code from Guide and keep it before stopping play. Restore from that same panel after signing on. Roundhouse codes begin with FLS2. The alpha uses a separate format. Published sessions have a separate datastore which has not yet been tested against a live Roblox backend.

## Wrist records


### Objective conditions

**Heading**  ·  `TitleTicket`

THE BRASS CONDUCTOR

**Objective**  ·  `GoalTicket`

Hold E beside the turntable to wake Ticket.

**Heading**  ·  `TitleRoof`

KEEP THE RAIN OUT

**Objective**  ·  `GoalRoof`

Search the cases behind you. A roof costs 12 scrap.

**Materials available**  ·  `GoalReadyRoof`

Cross the turntable. Patch the shed for 12 scrap.

**Heading**  ·  `TitleWater`

NO WATER HERE

**Objective**  ·  `GoalWater`

Search cases south of here. A well costs 14 scrap.

**Materials available**  ·  `GoalReadyWater`

Build a well on open ground to draw a settler band.

**Heading**  ·  `TitlePart`

THE GOVERNOR

**Objective**  ·  `GoalPart`

Clear Poseidon Oil, southeast. Find the governor.

**Heading**  ·  `TitleEngine`

LIGHT THE YARD

**Objective**  ·  `GoalEngine`

Bring the governor to the middle bay locomotive.

**Heading**  ·  `TitleBand`

A BAND ARRIVES

**Objective**  ·  `GoalBand`

Have water, beds and food ready by dawn.

**Heading**  ·  `TitleMara`

MARA'S TWO BEDS

**Objective**  ·  `GoalMara`

Speak with Mara at the Cotton Gin about her beds.

**Heading**  ·  `TitlePact`

CHOOSE AN ALLY

**Objective**  ·  `GoalPact`

Reach stat 10, meet an emissary, vote from day 3.

**Heading**  ·  `TitleHold`

HOLD THE YARD

**Objective**  ·  `GoalHold`

Prepare for dusk. Hold the yard through day 60.

**Heading**  ·  `TitleDefense`

DEFEND THE SHED

**Objective**  ·  `GoalDefense`

Defend the shed until the last Ironhide drops.

**Heading**  ·  `TitlePack`

WHAT HE CARRIED

**Objective**  ·  `GoalPack`

Search Bullhorn's pack under the gold marker.

**Heading**  ·  `TitleInez`

INEZ AT THE FLAG

**Objective**  ·  `GoalInez`

Only the leader can hear Inez out at the flag.

**Heading**  ·  `TitleWin`

DAY SIXTY

**Objective**  ·  `GoalWin`

held. Enter for the ending.


### Decision history

**Record**  ·  `LogSpoke`

Told Ticket who I was

**Record**  ·  `LogSilent`

Kept my past to myself

**Record**  ·  `LogRoof`

The shed roof

**Record**  ·  `RoofYes`

Roof patched

**Record**  ·  `RoofNo`

Rain gets in

**Record**  ·  `LogBand`

First settlers

**Record**  ·  `BandYes`

Bunks filled

**Record**  ·  `BandNo`

Nobody came

**Record**  ·  `LogSix`

Locomotive No. 6

**Record**  ·  `SixYes`

Lit the yard

**Record**  ·  `SixNo`

Stayed dark

**Record**  ·  `LogMara`

Cotton Gin beds

**Record**  ·  `LogWard`

Ran a ward

**Record**  ·  `LogBeds`

Housed the girls

**Record**  ·  `LogNeither`

Never answered

**Record**  ·  `LogPact`

Our allies

**Record**  ·  `LogAlone`

Stood alone

**Record**  ·  `LogPack`

Bullhorn's pack

**Record**  ·  `LogRead`

Read what he left

**Record**  ·  `LogUnread`

Pack never opened

**Record**  ·  `LogInez`

Inez's drivers

**Record**  ·  `LogWelcome`

Gave them water

**Record**  ·  `LogRefuse`

Turned them away

**Record**  ·  `LogPending`

Inez waited


### Broadcasts and archive labels

**Broadcast**  ·  `NewsDaylight`

Daylight. Clear districts and gather supplies.

**Broadcast**  ·  `NewsSunset`

Sunset. Fall back to the roundhouse.

**Broadcast**  ·  `NewsSiege`

Ironhides at the wall. Defend the roundhouse.

**Broadcast**  ·  `NewsDefeat`

Roundhouse breached. Restarting the day with emergency reserves.

**Broadcast**  ·  `NewsVictory`

stood through sixty days.

**Folio**  ·  `ArchiveTitle`

PAPERS FOUND

**Folio**  ·  `ReadPaper`

Read this paper

**Folio**  ·  `Filed`

File it away

**Folio**  ·  `UnknownPaper`

Still out there

**Folio**  ·  `ArchiveBack`

Back to decisions


## Scope

The current story uses text, radio captions and short interactions. Deeper faction quests, additional encounter chains, final character art and comprehensive destruction of city scenery remain unfinished. The recap displays recorded decisions and unused paths. It does not simulate every possible alternate timeline. Cloud persistence still requires testing in a live place.

Source files include writing/Script.txt, writing/Factions.txt, writing/cues.json, docs/ROUNDHOUSE.md, src/shared/Catalog.luau and the campaign and story modules. This reference includes all authored script lines. Dynamic counters, status messages assembled by code and generic button labels are outside the script count.
