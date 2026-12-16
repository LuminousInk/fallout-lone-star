"""Blender 5.3 background audit of a Rocketbox profession GLB in its rest pose.

blender -b --factory-startup --disable-autoexec --python-exit-code 1 -P scripts/check-rocketbox-body.py
Append -- Model_Name for another profession. Uses Blender world metres, +X left, -Y forward.
"""
import hashlib
import json
from pathlib import Path
import sys

import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

repo = Path(__file__).resolve().parents[1]
name = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "Medical_Male_02"
path = repo / "build/rocketbox-professions/Studio" / (name + ".glb")
output = repo / "docs/rocketbox-body.json" if name == "Medical_Male_02" else path.with_suffix(".body.json")
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(path), disable_bone_shape=True)
objects = bpy.context.scene.objects
rig, = [o for o in objects if o.type == "ARMATURE"]
meshes = [o for o in objects if o.type == "MESH"]
assert meshes and all(o.find_armature() == rig for o in meshes)


def joint(key):
    return rig.matrix_world @ rig.data.bones["Bip01 " + key].head_local


def mm(point):
    return [round(x * 1000, 2) for x in point]


vertices, faces, surfaces = [], [], []
weights, normals = {}, {}
bad_weights = 0
for obj in meshes:
    mesh = obj.data
    offset = len(vertices)
    assert obj.matrix_world.to_3x3().determinant() > 0, "mirrored mesh transform"
    for v in mesh.vertices:
        world = obj.matrix_world @ v.co
        vertices.append(world)
        total = 0
        for g in v.groups:
            key = obj.vertex_groups[g.group].name
            if key in rig.data.bones:
                total += g.weight
                if g.weight > 0.3:
                    weights.setdefault(key, []).append(world)
        bad_weights += abs(total - 1) > 0.001
    for poly in mesh.polygons:
        faces.append([i + offset for i in poly.vertices])
        material = mesh.materials[poly.material_index].name
        surfaces.append(material)
        record = normals.setdefault(material, dict(faces=0, partial_opposition=0, all_opposed_mm=[]))
        record["faces"] += 1
        opposed = sum(poly.normal.dot(mesh.corner_normals[i].vector) < 0 for i in poly.loop_indices)
        if opposed == len(poly.vertices):
            record["all_opposed_mm"].append(mm(obj.matrix_world @ poly.center))
        elif opposed:
            record["partial_opposition"] += 1

# Sample the first visible geometry from directly in front, including any overlapping clothing.
bvh = BVHTree.FromPolygons(vertices, faces)
samples = {}
for key in ("LEye", "REye", "MUpperLip", "MBottomLip"):
    pin = joint(key)
    point, normal, idx, _ = bvh.ray_cast((pin.x, -1, pin.z), (0, 1, 0))
    assert point is not None, key + " has no front surface"
    samples[key] = dict(material=surfaces[idx], front_dot=round(-normal.y, 3),
                        position_mm=mm(point), strong_vertices=len(weights.get("Bip01 " + key, [])))

hands = {}
for side, sign in (("L", 1), ("R", -1)):
    prefix = side + " "
    wrist = joint(prefix + "Hand")
    arm = wrist - joint(prefix + "Forearm")
    hand = joint(prefix + "Finger2") - wrist

    def center(key):
        points = weights["Bip01 " + prefix + key]
        return sum(points, Vector()) / len(points)

    thumb, index, little = map(center, ("Finger02", "Finger12", "Finger42"))
    # Project onto the pinky-to-index direction instead of assuming world-space thumb angles.
    toward_index = (thumb - (index + little) / 2).dot((index - little).normalized())
    hands[side] = dict(wrist_mm=mm(wrist), thumb_mm=mm(thumb),
                       strong_vertices=len(weights["Bip01 " + prefix + "Hand"]),
                       forearm_alignment=round(arm.normalized().dot(hand.normalized()), 3),
                       thumb_toward_index_mm=round(toward_index * 1000, 2),
                       same_side=all(sign * p.x > 0 for p in (thumb, index, little, wrist)))

bottom, top = min(v.z for v in vertices), max(v.z for v in vertices)
report = dict(model=name, sha256=hashlib.sha256(path.read_bytes()).hexdigest(),
              height_m=round(top - bottom, 5), floor_mm=round(bottom * 1000, 2),
              vertices=len(vertices), invalid_weight_sums=bad_weights,
              strong_weight_threshold=0.3, front_surface=samples, hands=hands,
              corner_normals_vs_face=normals,
              scope="Rest pose only. Opposed shading normals flag inspection points, not proven inverted faces.")
output.write_bytes((json.dumps(report, indent=2) + "\n").encode())
print("Body audit", name, output)
assert 1.4 < top - bottom < 2.3 and abs(bottom) < 0.05 and not bad_weights
assert all(s["front_dot"] > 0 and "head" in s["material"].lower() for s in samples.values())
assert all(h["same_side"] and h["forearm_alignment"] > 0.8 and h["thumb_toward_index_mm"] > 0
           for h in hands.values())
