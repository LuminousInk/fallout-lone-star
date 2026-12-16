"""Blender background import trial. Keep original Rocketbox clothing and motion."""
from pathlib import Path
import hashlib
import json
import bpy

import sys

extra = "--extra" in sys.argv
root = Path(__file__).resolve().parents[1] / "build" / ("rocketbox-extra" if extra else "rocketbox1216")
pattern = "*.glb" if extra else "*_casual.glb"
out = root / "Studio"
out.mkdir(exist_ok=True)
records = []
for path in sorted(root.glob(pattern)):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(out / path.name), disable_bone_shape=True)
    scene = bpy.context.scene
    rig, = [o for o in scene.objects if o.type == "ARMATURE"]
    parts = {"Body", "Hair", "Outfit_original", "Skin_original"}
    for obj in list(scene.objects):
        if obj.type == "MESH" and obj.name not in parts:
            raise ValueError(obj.name)
    meshes = [o for o in scene.objects if o.type == "MESH"]
    assert parts - {"Hair"} <= {o.name for o in meshes}
    assert all(o.find_armature() == rig for o in meshes)
    images = {n.image for o in meshes for m in o.data.materials
              for n in m.node_tree.nodes if n.type == "TEX_IMAGE"}
    assert images and all(i and min(i.size) > 0 for i in images)
    anim = rig.animation_data
    original = anim.action
    clips = {t.name: t.strips[0].action for t in anim.nla_tracks}
    assert len(clips) == 13
    anim.use_nla = False
    travel = {}
    for name in ("Idle", "Walk", "Talk"):
        anim.action = clips[name]
        start, end = anim.action.frame_range
        samples = []
        for fraction in (0, .18, .42, .72):
            scene.frame_set(round(start + (end - start) * fraction))
            samples.append([rig.pose.bones["mixamorig:" + side + "Hand"].matrix.translation.copy()
                            for side in ("Left", "Right")])
        travel[name] = [round(max((p[i]-samples[0][i]).length for p in samples), 5) for i in (0,1)]
        assert min(travel[name]) > 0, (path, name)
    anim.action = original
    anim.use_nla = True
    scene.frame_set(0)
    records.append(dict(file=path.name, sha256=hashlib.sha256(path.read_bytes()).hexdigest(),
                        bones=len(rig.data.bones), images=len(images), handTravel=travel,
                        triangles=sum(len(o.data.loop_triangles) for o in meshes)))
    print("CHECK", records[-1], flush=True)
assert len(records) == (13 if extra else 7)
(out / "checks.json").write_text(json.dumps(records, indent=2))
