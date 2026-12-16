"""Blender background check of the three CC0 Ultimate Monsters downloads."""
import base64
import hashlib
import json
import struct
from pathlib import Path

import bpy
import numpy as np

root = Path(__file__).resolve().parents[1]
stock = root / "build/monster-cast"
out = stock / "Studio"
out.mkdir(exist_ok=True)


def pack(path):
    # Preserve original rig, texture and clip data without re-export sampling.
    source = path.read_bytes()
    doc = json.loads(source)
    buf, = doc["buffers"]
    prefix, data = buf.pop("uri").split(",", 1)
    assert prefix.startswith("data:") and prefix.endswith(";base64")
    binary = base64.b64decode(data, validate=True)
    assert len(binary) == buf["byteLength"]
    assert all("bufferView" in image for image in doc["images"])
    assert not doc.get("extensionsRequired")
    binary += bytes(-len(binary) % 4)
    header = json.dumps(doc, separators=(",", ":")).encode()
    header += b" " * (-len(header) % 4)
    glb = (struct.pack("<4sIII4s", b"glTF", 2, 28 + len(header) + len(binary),
                       len(header), b"JSON") + header +
           struct.pack("<I4s", len(binary), b"BIN\0") + binary)
    target = out / path.with_suffix(".glb").name
    target.write_bytes(glb)
    return target, hashlib.sha256(source).hexdigest()


def check(target):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(target), disable_bone_shape=True)
    scene = bpy.context.scene
    rig, = [o for o in scene.objects if o.type == "ARMATURE"]
    rig.animation_data.use_nla = False
    meshes = [o for o in scene.objects if o.type == "MESH" and o.find_armature() == rig]
    assert meshes and any(i.packed_file and min(i.size) > 0 for i in bpy.data.images)

    def pose(frame):
        scene.frame_set(int(frame), subframe=frame % 1)
        graph = bpy.context.evaluated_depsgraph_get()
        return np.array([o.matrix_world @ v.co for o in
                         (m.evaluated_get(graph) for m in meshes) for v in o.data.vertices])

    distances = {}
    for clip in bpy.data.actions:
        rig.animation_data.action = clip
        rig.animation_data.action_slot = clip.slots[0]
        a, b = clip.frame_range
        start = pose(a)
        distances[clip.name] = round(float(max(
            np.linalg.norm(pose(a + t * (b-a)) - start, axis=1).max()
            for t in (0.25, 0.5, 0.75))), 5)
    for name in ("Walk", "Run", "Punch", "Death", "HitReact", "Idle"):
        assert distances[name] > 0, (target, name)
    print("CHECK", target.name, len(rig.data.bones), len(distances), min(distances.values()))
    return dict(bones=len(rig.data.bones),
                triangles=sum(len(m.data.loop_triangles) for m in meshes),
                displacement=distances)


report = {}
for stem in ("Orc", "Orc_Skull", "Yeti"):
    model, digest = pack(stock / (stem + ".gltf"))
    report[stem] = dict(source_sha256=digest, **check(model))
(root / "docs/monster-rigs.json").write_bytes((json.dumps(report, indent=2) + "\n").encode())
