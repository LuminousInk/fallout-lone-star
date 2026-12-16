# Premade NPC source library

Two workers have a Studio-only trial using [sampled motion](../scripts/bake-workers.py). The rest are offline import candidates. All 17 GLBs loaded in Blender 5.3. The movement figures in [the manifest](npc-sources.json) are maximum vertex displacement in source units between the first frame and roughly 35% through each listed clip. This checks motion only. Check hands, feet, textures, scale, animation ownership and playback in isolated Studio before replacing a live actor.

* [14 civilians](https://github.com/Yametech12/ghostname-3d-assets/tree/3ba341c4346e7833da316f4f8b127d349ca89041) by Quaternius, Ultimate Animated Character Pack, CC0 1.0. GLB conversions from the Ghostname Work Dashboard. Trial Worker_Female and Worker_Male first for workshop duty. All 14 have moving Idle, Walk, PickUp and Walk_Carry clips.
* [Service robot](https://github.com/mrdoob/three.js/tree/dev/examples/models/gltf/RobotExpressive) by Tomás Laulhé, converted and modified by Don McCurdy, CC0 1.0.
* [Fox](https://github.com/KhronosGroup/glTF-Sample-Assets/tree/main/Models/Fox) by PixelMannen, CC0. Rigging and animation by tomkranis, conversion by @AsoboStudio and @scurest, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Original GLB unchanged.
* [Godot TPS demo robot](https://github.com/godotengine/tps-demo/tree/master/player) © 2018 Juan Linietsky and Fernando Miguel Calabró, [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/). Original player.glb renamed Salvager.glb. The four separate texture maps require material assignment.

Preserve attribution with any shipped assets. Local source folder is `build/npc-scout-1216`. No generation or retargeting was used. Source URLs and SHA-256 checksums are recorded for recovery.

## Additional motion candidates

[Quaternius Universal Animation Library](https://quaternius.itch.io/universal-animation-library), CC0 1.0, [29-clip subset and credits](https://github.com/TM-fez/postapoc3-play/blob/b89321edcb220a6ed570e015ce092b661ed8eb18/LICENSES.txt). The local file `build/npc-scout-1216/ual/anims.glb` contains animation data. Trial Fixing_Kneeling for repairs, Driving_Loop in the cab, PickUp_Table for packaging and Idle_Talking_Loop for merchants. Clip names checked only. Skeleton mapping and playback remain open.
