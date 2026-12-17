# Weather and character intake

Run `lune run scripts/sky-rigs` with the numbered Roblox files in .private/fallout16 before the normal candidate build. Generated binaries stay local.

| Store ID | Disposition |
|---|---|
| 101208630296397 | Adapted CMETANKAILOVEMM2's clock, lighting curves, rain and weather. The server starts at 16.4 hours, advances a day every 16 minutes and rolls weather every two minutes. Removed the public time setter. Dust and radiation retain control over visibility. |
| 15045423948 | R15 player body. Replaces account avatar appearance. |
| 77481310 and 1872850558 | Twelve unique outfit entries assigned by user ID. No R6 body swaps or giver scripts. |
| 18508088702 | R15 zombie walk blended into moving Scrappers. |
| 3631707712 | Pistol and rifle hold and recoil. Two reload clips stored for future magazine mechanics. |
| 13651935545 | Reduced R15 idle to approximately 15 samples per second. |
| 134326820545987 | Server-controlled crouch with walk and idle clips. Left Ctrl, right stick or touch. |
| 602854670 and 609768681 | Reference rigs only. The existing worker and siege drivers already use R15 joints. |
| 2917979976 | External animation references. Embedded walk sequence preferred. |
| 13787327954 | Weapon spawner held out. Contains 447 scripts. Existing server combat handles firing and ammo. |
| 8832081208 | Left upper leg named LefUppertLeg. Standard named body selected instead. |
| 397190216 | Archived R6 giver, not installed. |

The guide proxies use R15. Their displayed Tripo geometry still uses procedural poses. Vehicles, nonhuman creatures and machinery retain their existing motion. Check clothing asset availability, gun grips, rain indoors, touch HUD clearance and a second player's crouch in Play mode before release.
