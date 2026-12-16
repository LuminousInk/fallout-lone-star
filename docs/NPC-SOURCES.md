# Premade NPC source library

Two workers have a Studio-only trial using [sampled motion](../scripts/bake-workers.py). The rest are offline import candidates. All 17 GLBs loaded in Blender 5.3. The movement figures in [the manifest](npc-sources.json) are maximum vertex displacement in source units between the first frame and roughly 35% through each listed clip. This checks motion only. Check hands, feet, textures, scale, animation ownership and playback in isolated Studio before replacing a live actor.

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
3. Run Blender as above with `scripts/bake-workshop.py`, then `python scripts/pack-workshop.py` with Pillow and zstandard. The workshop uses Andre's 6,722 triangles with ten interpolated idle poses and 29 samples of the original 2.8-second wave. Its packed data stays in ServerStorage outside Studio.
4. Run Blender as above with `scripts/check-workshop-rig.py` to check skin weights, hand direction, scale and normals. Run `python scripts/preview-workshop.py` with NumPy and Pillow for an offline preview from the binary and texture atlas. The preview uses its own lighting and smooth normals.
5. In isolated Studio, approach within 90 studs, approach on foot within 14 studs, check the turning greeting, face and wrists, use the workshop prompts, then back away beyond 120 studs. Verify foot contact and restoration of the original model. [Offline rendered pose](progress/20261216-0151-andre-offline.png).
