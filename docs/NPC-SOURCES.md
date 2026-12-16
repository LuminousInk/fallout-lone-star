# Premade NPC source library

Two workshop roles use [sampled motion](../scripts/bake-workers.py) on clients with editable mesh support. Their original rigs remain visible when loading fails. All 17 GLBs loaded in Blender 5.3. The movement figures in [the manifest](npc-sources.json) are maximum vertex displacement in source units between the first frame and roughly 35% through each listed clip. This checks motion only. Check hands, feet, textures, scale, animation ownership and playback in isolated Studio before replacing a live actor.

* [14 civilians](https://github.com/Yametech12/ghostname-3d-assets/tree/3ba341c4346e7833da316f4f8b127d349ca89041) by Quaternius, Ultimate Animated Character Pack, CC0 1.0. GLB conversions from the Ghostname Work Dashboard. Trial Worker_Female and Worker_Male first for workshop duty. All 14 have moving Idle, Walk, PickUp and Walk_Carry clips.
* [Service robot](https://github.com/mrdoob/three.js/tree/dev/examples/models/gltf/RobotExpressive) by Tomás Laulhé, converted and modified by Don McCurdy, CC0 1.0.
* [Fox](https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/Fox) by PixelMannen, CC0. Rigging and animation by tomkranis, conversion by @AsoboStudio and @scurest, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Original GLB unchanged.
* [Godot TPS demo robot](https://github.com/godotengine/tps-demo/tree/master/player) © 2018 Juan Linietsky and Fernando Miguel Calabró, [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/). Original player.glb renamed Salvager.glb. The four separate texture maps require material assignment.

Preserve attribution with any shipped assets. Local source folder is `build/npc-scout-1216`. No generation or retargeting was used. Source URLs and SHA-256 checksums are recorded for recovery.

## Additional motion candidates

[Quaternius Universal Animation Library](https://quaternius.itch.io/universal-animation-library), CC0 1.0, [29-clip subset and credits](https://github.com/TM-fez/postapoc3-play/blob/b89321edcb220a6ed570e015ce092b661ed8eb18/LICENSES.txt). The local file `build/npc-scout-1216/ual/anims.glb` contains animation data. Trial Fixing_Kneeling for repairs, Driving_Loop in the cab, PickUp_Table for packaging and Idle_Talking_Loop for merchants. Clip names checked only. Skeleton mapping and playback remain open.

## Rocketbox civilians

Seven original casual outfits from [Avatar Studio](https://github.com/memoriesrohit/avatar-studio/tree/2fd9ec82fbe1613d40ae38aadcca3f410725f740/models), based on [Microsoft Rocketbox](https://github.com/microsoft/Microsoft-Rocketbox). Retain both MIT notices with the files. Source GLBs stay local. The compressed Studio sample includes both MIT notices. Use the Studio subfolder to avoid simultaneous outfit layers.

To reproduce, download the seven filenames in [the Blender report](civilians.json) from the pinned models directory into `build/rocketbox1216`. Verify each source SHA-256 against the report. Copy the repository LICENSE and THIRD_PARTY_NOTICES.md and the [Microsoft license](https://github.com/microsoft/Microsoft-Rocketbox/blob/master/LICENSE.md) into the output directory alongside the GLBs.

1. Run `python scripts/pack-civilians.py` with Pillow. This keeps the source animation tracks and facial shapes, strips alternative clothes and converts WebP to PNG up to 1024 px.
2. Run `blender -b --factory-startup --disable-autoexec --python-exit-code 1 --python scripts/check-civilians.py`. This checks the converted GLBs in `build/rocketbox1216/Studio` for rig binding, readable textures, 13 clips and nonzero movement of both hand bones in Idle, Walk and Talk. Travel is measured in rig space from the first frame to the furthest of three samples.
3. Run Blender as above with `scripts/bake-workshop.py`, then `python scripts/pack-workshop.py` with Pillow and zstandard. The workshop uses Andre's 6,722 triangles with ten interpolated idle poses and 29 samples of the original 2.8-second wave. The server moves the packed data into ReplicatedStorage when it creates the workshop. The original character keeps the interaction prompts and stays visible if the animated model cannot load.
4. Run Blender as above with `scripts/check-workshop-rig.py` to check skin weights, hand direction, scale and normals. Run `python scripts/preview-workshop.py` with NumPy and Pillow for an offline preview from the binary and texture atlas. The preview uses its own lighting and smooth normals.
5. In isolated Studio, approach within 90 studs, approach on foot within 14 studs, check the turning greeting, face and wrists, use the workshop prompts, then back away beyond 120 studs. Verify foot contact and restoration of the original model. [Offline rendered pose](progress/20261216-0151-andre-offline.png).

## Additional premade cast

Run `python scripts/fetch-npcs.py` to restore the following local sources from GitHub. It checks SHA-256 and leaves existing files intact. No runtime download is required.

* [13 more Rocketbox civilians](civilians-extra.json) from the same Avatar Studio revision above. Seven smart outfits and six formal outfits give merchants and faction contacts a different silhouette from the workshop crew. Run both civilian commands above with `--extra` appended to the Python command and `-- --extra` appended to the Blender command. The converted files and MIT notices are in `build/rocketbox-extra/Studio`. Each has 80 bones and 13 clips. Blender detected movement of both hands in Idle, Walk and Talk. This does not establish wrist orientation.
* [13 Quaternius animals and creatures](creature-sources.json) in `build/creature-scout`. Blender detected deformation in 113 clips. Trial the rat around salvage and the wolf along rural routes. Check style against the human cast before committing to placement.
* [Four stylized characters](settler-sources.json) in `build/settler-scout`. Blender imported the hazmat, enemy and soldier rigs with 17 actions each. Keep the cowboy with seven actions on hold pending confirmation of the original pack.

Four Rocketbox merchants and the rat are wired into this branch. The remaining models are offline candidates.

## Cache wildlife

The [Quaternius rat](creature-sources.json) uses its original idle, walk and run motion sampled in Blender. Run the source fetch above and then Blender with `-b --factory-startup --disable-autoexec --python-exit-code 1 --python scripts/bake-workers.py -- --rat`. The client loads one 960-triangle animal near a stocked wilderness crate when a clear terrain path exists. Each player sees local movement. Loot and the shared 90-second cooldown stay on the server.

In Studio, approach Caliche Wrecker Yard with the wilderness map open. Check facing and ground contact. Have a second player collect the scrap while the first stands back. Check the retreat, both map labels, and the reset. Leave the area and return to test a fresh approach. Without editable mesh access, verify that the crate still works.

## Freight merchants

The freight hub order is Luca (Last Exit), Mia (Wattz), Marcus (Sinkhole) and Olivia (Dead Letter). Each counter remains usable without an actor when space, ground support or editable mesh allocation fails. Nearby actors turn toward customers and play 2.4 seconds of the source Talk motion on changes in stock. No audio is included.

After the extra civilian conversion, run the workshop bake, pack and preview scripts for each of `luca_smart`, `mia_smart`, `marcus_formal` and `olivia_smart`. Append `-- --vendor NAME` to the Blender command and `--vendor NAME` to the Python commands. Python requires NumPy, Pillow and zstandard. The packed modules retain both MIT notices. Their combined compressed payload is about 4.2 MB before Base64. Check the client download cost in Studio. Only one merchant is decoded into a mesh at a time.

[Offline cast preview](progress/20261216-0220-freight-merchants.png)

## Field cast

Run `py scripts/fetch-npcs.py` to restore the 18 original GLBs into `build/field-cast`. [Pinned sources and checksums](field-cast.json) and [offline preview](progress/20261216-0234-field-cast.jpg). Quaternius, [CC0 source register](https://github.com/trebeljahr/quaternius-showcase/blob/e47a86cdc6a7c57ea8c8e515602953da2e24c50e/LICENSES.md).

- [Modular men](https://quaternius.com/packs/ultimatemodularcharacters.html) and [women](https://quaternius.com/packs/ultimatemodularwomen.html) include ten rigged bodies. Try Farmer for the grower and Punk for Comanche mechanics after retargeting. No embedded actions.
- [Cyberpunk](https://quaternius.com/packs/cyberpunkgamekit.html) includes a character and three drones. [Mechs](https://quaternius.com/packs/animatedmech.html) includes four industrial walkers. George guards the No. 6 fuel reserve at Perdido. The flying drone works at Strawn after the Wattz pact.

For George, use the pinned source and hash in [field-cast.json](field-cast.json). Put the GLB in `build/field-cast`, run Blender in background mode with `--factory-startup --disable-autoexec -P scripts/bake-reserve.py`, then run the same script with Python and the workshop packaging dependencies. The 9-stud guard uses the original texture, Idle and Hello. Approaching the front within 12 studs triggers one greeting. Leave the 19-stud radius to reset it. The original sentry remains available during loading or on devices without enough mesh memory.
- Blender 5.3 imported all 18. Idle travel measures maximum vertex displacement in source units between frames 1 and 12. Only idle was sampled. Check clearance, hand orientation, feet and materials before Studio use.

### Field cast motion

Use Blender 5.3 in background mode with factory settings and auto-execution disabled. Run `scripts/retarget-farmer.py` with the original Worker_Male donor in `build/npc-scout-1216` and the modular farmer in `build/field-cast`. The script exports and reimports `build/farmer-motion/Farmer.glb` for offline checks.

Then run `scripts/bake-farmer.py` through Blender to regenerate DriverFarmer for the first caravan post. The bake checks both boots for alternating lift and ground contact, and measures stride against the distance used by WorkerDisplay. Keep the donor and generated GLB outside the Rojo tree.

Run `scripts/bake-workers.py -- --drone` through Blender to regenerate FactoryDroneData from Enemy_Flying. The client plays Idle when the line stops, Walk during sorting and processing, and Run while packing. Only synthetic workforce posts are eligible. The old sentry remains if the device cannot build the mesh.

### Workshop loads

The three supporting workshop hands use Rocketbox Construction_Female_01, Wood_Male_01 and Security_Female_01. The latter uses the uniform and cap only. The three meshes total 5,529 triangles after reducing the rest meshes in Blender. To rebuild them without changing the separate district actors, add `--crew` immediately before `--vendor` in both commands below and substitute the corresponding model name. Measured strides are stored in WorkerDisplay.

 The lead uses Rocketbox Construction_Male_07 with the luca_smart skeleton. The profession bake verifies the extra neutral bone has zero positive weights, maps 80 bind positions and uses [two-arm reach](../scripts/porter_pose.py) to fit the existing crate. The 8,058-triangle mesh includes 10 poses each for idle, walk, sorting and carry. The grip center is stored in WorkerDisplay, relative to the boot pivot.

Rebuild the [profession](#profession-rigs) and extra civilian inputs first. Run Blender with `-b --factory-startup --disable-autoexec --python-exit-code 1 --python scripts/bake-workshop.py -- --vendor Construction_Male_07`, then `py scripts/pack-workshop.py --vendor Construction_Male_07`. The packed module includes the MIT notices. Use [packing QA](../scripts/packing-qa.luau) in a disposable local Studio place to check both clients.

## Profession rigs

[Microsoft Rocketbox professions](https://github.com/microsoft/Microsoft-Rocketbox/tree/0943055db6ec570bcef9f2c8b41c9e5467c808f9/Assets/Avatars/Professions) supply eighteen premade NPC candidates. Keep the [MIT notice](https://github.com/microsoft/Microsoft-Rocketbox/blob/0943055db6ec570bcef9f2c8b41c9e5467c808f9/LICENSE.md) with exports.

Run `py scripts/fetch-npcs.py --professions` for the [pinned originals](profession-sources.json). Run `blender -b --factory-startup --disable-autoexec --python-exit-code 1 -P scripts/pack-professions.py` with Blender 5.3. The result in `build/rocketbox-professions/Studio` contains textured GLBs, the license and rig checks. Construction_Male_07 has 81 bones. The other 17 have 80. Check the extra joint before transferring animations. Color maps are embedded at up to 1024 pixels. Normal and specular maps, facial variants and motion clips are excluded.

Trial the medic at recovery, the two construction workers and woodworker on repairs, the courier at dispatch, and the cook and gardener at camp. Reserve the pilot for Webb, the firefighter for Perdido and the two soldiers and guard for patrols. Inspect face shading, hair transparency, palms and foot contact during animation before promotion. The two original soldiers exceed 10,000 triangles each and may need mesh splitting on import.

### Visiting medic

Run the profession conversion above and prepare the extra civilian set with `scripts/pack-civilians.py --extra`. Blender runs `scripts/bake-workshop.py -- --vendor Medical_Female_02`. Then run `scripts/pack-workshop.py` and `scripts/preview-workshop.py` under Python, both with `--vendor Medical_Female_02`. Keep the two notices included in MedicStock. The bake matches all 80 bind positions against mia_smart before using its Idle and Talk actions. The original medical mesh keeps its own weights and four material regions. No facial animation is included.

### Visiting buyer

Use the visiting medic build steps with `--vendor Delivery_Male_01`. The Luca smart outfit rig supplies Idle and Talk. The delivery character retains its original face and weights with a weathered shirt and trousers. The bake checks all 80 bind positions. Ship both notices in CourierStock. The seven sponsor names and colors come from the camp roster.

### Maintenance garage

Follow the medic pipeline with `--vendor Construction_Male_04`. The mechanic keeps the original helmet and tools on separate regions of the atlas. The body uses a weathered finish. The Luca smart outfit rig supplies the two motion clips. Keep both notices in MechanicStock. Blender and Python share the donor and material layout in `scripts/workshop_atlas.py`.

### District staff

Follow the visiting medic steps with `--vendor Pilot_Female_01` and `--vendor Construction_Female_01`. Both use the Mia motion donor. Retain the license notices in PilotStock and OperatorStock. The client also reuses the medic, mechanic and courier. The original models carry the interaction prompts. Up close, a greeting pose and turn replace the original limb animation. These are shared two-clip performances. Detailed tool handling remains on the fallback rigs.

Use the same steps for `Military_Female_01` (SignalStock, Mia), `Fire_Male_02` (FireStock, Luca) and `Wood_Male_01` (SorterStock, Luca). These three matched all 80 bind joints. The firefighter bake excludes only the transparent shield material because it hid the face in the opaque renderer. Keep both license notices in each stock module. [Offline fittings](progress/README.md#december-16-2026---322-am-pacific---shift-crews).

Sinkhole’s attendant uses Chef_Female_01 with the Mia idle and talk clips. Follow the visiting medic steps with Chef_Female_01 and keep both notices in ChefStock. The existing interaction prompt stays on the original actor.

For the Last Exit dispatcher and Sinkhole shipping clerk, follow the visiting buyer steps with Pilot_Male_01 and Gardener_Male_01 respectively. Keep both notices in DispatcherStock and ClerkStock. Both share Luca motion and matched 80 joints.

[Blender rest-pose checks](../scripts/check-rocketbox-body.py) cover the [dispatcher](dispatcher-body.json), [clerk](clerk-body.json) and [medical candidate](rocketbox-body.json). Both hands on all three rigs pass the thumb and forearm checks. Inspect a shading discrepancy on one clerk body triangle around hip height and three medical head triangles near the ears under side lighting. These measurements alone cannot establish visible defects during motion.

### Highway caravan

The pickup and its seated crew reuse the [pickup](https://create.roblox.com/store/asset/6418225759) and [Scrapper](https://create.roblox.com/store/asset/3924229481) in `kit/Salvage.rbxm`. The server supplies one copy of the existing character. Each nearby client poses it at the pickup's original seat coordinates, then scales the group to the truck. The same character wears four coat colors. The lead farmer's separate walking mesh stays at camp. The front passenger can turn toward an escort. No extra character downloads or new geometry are required.

## Creature candidates

[Ultimate Monsters](https://quaternius.com/packs/ultimatemonsters.html) by Quaternius, [CC0](https://creativecommons.org/publicdomain/zero/1.0/). Download Orc.gltf, Orc_Skull.gltf and Yeti.gltf from [Big / glTF](https://drive.google.com/drive/folders/1sOXLt5U3ofaujPlQRL11s4ub2UsqN8V8) to `build/monster-cast`. Textures are embedded. Run Blender 5.3 with `-b --factory-startup --disable-autoexec --python-exit-code 1 -P scripts/pack-monsters.py`. It repacks the files as GLBs in Studio/ without changing the rig or clips. [Checksums and motion checks](monster-rigs.json) record the largest skinned vertex displacement from frame one at quarter intervals, in source units. These are offline candidates only. Review silhouettes and proportions alongside Ironhide before casting.
