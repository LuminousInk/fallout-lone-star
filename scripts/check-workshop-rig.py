"""Read-only Blender audit of the imported workshop GLB.

Run with blender -b --factory-startup --disable-autoexec --python-exit-code 1
--python scripts/check-workshop-rig.py [-- optional/path.glb].
Tests body-space measurements, not Roblox runtime retargeting.
"""
from collections import Counter
from math import degrees, floor, isfinite
from pathlib import Path
import sys

import bpy
from mathutils import Vector

default = Path(__file__).resolve().parents[1] / "build/rocketbox1216/Studio/andre_casual.glb"
path = Path(sys.argv[sys.argv.index("--") + 1]) if "--" in sys.argv else default
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(path.resolve()))
scene = bpy.context.scene
objects = [o for o in scene.objects if o.type == "MESH" and o.find_armature()]
rigs = {o.find_armature() for o in objects}
assert len(rigs) == 1, "Expected one skinned skeleton"
rig = rigs.pop()
sides = ("Left", "Right")
prefix = "mixamorig:"


def report(*items):
    print("CHECK", *items, flush=True)


def bounds(values):
    return f"{min(values):.5g}..{max(values):.5g}"


def check_weights(obj):
    errors = Counter()
    totals = []
    influence = []
    for vertex in obj.data.vertices:
        groups = [g for g in vertex.groups if g.weight > 0]
        total = sum(g.weight for g in groups)
        totals.append(total)
        influence.append(len(groups))
        if not groups:
            errors["empty"] += 1
        if not isfinite(total) or abs(total - 1) > 1e-4:
            errors["not_unit"] += 1
        if len(groups) > 4:
            errors["over_four"] += 1
        for g in groups:
            if obj.vertex_groups[g.group].name not in rig.data.bones:
                errors["missing_bone"] += 1
    report(obj.name, len(totals), "weights", bounds(totals), "influences", bounds(influence),
           "issues", dict(errors), "determinant", round(obj.matrix_world.determinant(), 5))


def check_normals(mesh, suspect):
    # Imported per-corner normals can differ from the geometric face normal.
    # Count reversed averaged normals separately from isolated sharp corners.
    normals = [n.vector.copy() for n in mesh.corner_normals]
    bad = sum(not isfinite(n.length) or abs(n.length - 1) > .001 for n in normals)
    zero = reverse = corners = 0
    for face in mesh.polygons:
        if face.area < 1e-12:
            zero += 1
            continue
        n = face.normal
        dots = [n.dot(normals[i]) for i in face.loop_indices]
        if sum(dots) < 0:
            reverse += 1
            suspect.add(face.index)
        corners += sum(d < 0 for d in dots)
    return bad, zero, reverse, corners


def hand(side, joint):
    # Basis defined by actual knuckles rather than imported bone roll.
    wrist = joint(side + "Hand")
    forearm = wrist - joint(side + "ForeArm")
    index, middle, pinky, thumb, tip = [
        joint(side + "Hand" + digit) - wrist
        for digit in ("Index1", "Middle1", "Pinky1", "Thumb1", "Thumb3")
    ]
    radial = (index - pinky).normalized()
    normal = middle.cross(radial).normalized()
    return {
        "palm": middle.length,
        "width": (index - pinky).length,
        "thumb": (tip - thumb).length,
        "radial": tip.normalized().dot(radial),
        "side": thumb.normalized().dot(normal),
        "bend": degrees(forearm.angle(middle)),
        "wrist_z": wrist.z,
    }


def regions(obj, suspect):
    # Tag disagreements by strongest skin influence. These are candidates
    # for visual inspection, not proof of reversed triangle winding.
    totals = Counter()
    for index in suspect:
        weights = Counter()
        for vertex in obj.data.polygons[index].vertices:
            for group in obj.data.vertices[vertex].groups:
                key = obj.vertex_groups[group.group].name.removeprefix(prefix)
                weights[key] += group.weight
        totals[weights.most_common(1)[0][0]] += 1
    return totals


def edge_conflicts(mesh):
    # Collapse coincident seam positions for a winding check only.
    edges = Counter()
    points = [tuple(round(x, 6) for x in v.co) for v in mesh.vertices]
    for face in mesh.polygons:
        ring = [points[i] for i in face.vertices]
        for a,b in zip(ring, ring[1:] + ring[:1]):
            edges[a,b] += 1
    return sum(n == 2 and edges[b,a] == 0 for (a,b), n in edges.items())


suspect = {obj.name: set() for obj in objects}
report("rig", rig.name, len(rig.data.bones), "bones", len(objects), "skinned meshes")
for obj in objects:
    check_weights(obj)
    report("bind normals", obj.name, check_normals(obj.data, suspect[obj.name]), "winding conflicts", edge_conflicts(obj.data))
rest = {side: hand(side, lambda k: rig.matrix_world @ rig.data.bones[prefix + k].head_local) for side in sides}
for side, pose in rest.items():
    report("rest", side, {k: round(v, 5) for k, v in pose.items()})
for clip in ("Idle", "Wave"):
    action = bpy.data.actions[clip]
    rig.animation_data.action = action
    rig.animation_data.action_slot = action.slots[0]
    start, end = action.frame_range
    heights, scales = [], []
    issues = {obj.name: [] for obj in objects}
    samples = {side: [] for side in sides}
    for idx in range(11):
        frame = start + (end - start) * idx / 10
        scene.frame_set(floor(frame), subframe=frame % 1)
        graph = bpy.context.evaluated_depsgraph_get()
        skeleton = rig.evaluated_get(graph)
        z = []
        for obj in objects:
            body = obj.evaluated_get(graph)
            z.extend((body.matrix_world @ v.co).z for v in body.data.vertices)
            issues[obj.name].append(check_normals(body.data, suspect[obj.name]))
        heights.append(max(z) - min(z))
        for side in sides:
            samples[side].append(hand(side, lambda k: skeleton.matrix_world @ skeleton.pose.bones[prefix + k].head))
            for bone in skeleton.pose.bones:
                if bone.name.startswith(prefix + side + "Hand"):
                    scales.extend(bone.matrix.to_scale())
    report(clip, "frames", start, end, "height", bounds(heights), "hand scales", bounds(scales))
    for name, numbers in issues.items():
        report(clip, name, "max bad,zero,reverse,corners", [max(col) for col in zip(*numbers)])
    for side in sides:
        series = samples[side]
        report(clip, side, {k: bounds([pose[k] for pose in series]) for k in series[0]})

for obj in objects:
    totals = regions(obj, suspect[obj.name])
    report(obj.name, "unique suspect faces", len(suspect[obj.name]), "of", len(obj.data.polygons),
           "hand", sum(n for k,n in totals.items() if "Hand" in k), "top bones", totals.most_common(5))
