"""Blender 5.3 -b --factory-startup --disable-autoexec --python-exit-code 1 -P scripts/bake-farmer.py
Run scripts/retarget-farmer.py first. Original Quaternius materials and motion, CC0.
"""
import base64
import math
from pathlib import Path
from runpy import run_path
import struct

import bpy
import numpy as np

worker = run_path(str(Path(__file__).with_name('bake-workers.py')))
root, count = worker['ROOT'], worker['COUNT']
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(root / 'build/farmer-motion/Farmer.glb'), disable_bone_shape=True)
scene = bpy.context.scene
parts = []
faces, indices, colors = [], {}, []
# Reduce garments separately to retain the hat band, eyes and boots.
targets = {'Body': 660, 'Head': 450, 'Pants': 250, 'Feet': 150}
materials = set()
labels = []
for name, target in targets.items():
    obj = bpy.data.objects['Farmer_' + name]
    parts.append(obj)
    materials.update(m.name for m in obj.data.materials)
    worker['simplify'](obj, target)
    assert obj.matrix_world.determinant() > 0
    for tri in obj.data.polygons:
        assert len(tri.vertices) == 3
        mat = obj.data.materials[tri.material_index]
        face = []
        for v in tri.vertices:
            key = (len(parts)-1, v, mat.name)
            if key not in indices:
                indices[key] = len(indices)
                colors.append(bytes(worker['color'](c) for c in mat.diffuse_color[:3]))
                labels.append(mat.name)
            face.append(indices[key])
        faces.append(face)
assert set(labels) == materials, materials - set(labels)
rig = parts[0].find_armature()
assert all(obj.find_armature() == rig for obj in parts)
rig.animation_data_create().use_nla = False
fps = scene.render.fps / scene.render.fps_base
periods, poses = [], []
for name in ('Idle', 'Walk'):
    action = bpy.data.actions[name]
    rig.animation_data.action = action
    rig.animation_data.action_slot = action.slots[0]
    start, end = action.frame_range
    periods.append(round((end - start)*1000/(fps*count)))
    for i in range(count):
        frame = start + (end - start)*i/count
        scene.frame_set(math.floor(frame), subframe=frame % 1)
        graph = bpy.context.evaluated_depsgraph_get()
        meshes = [o.evaluated_get(graph) for o in parts]
        points = [meshes[k].matrix_world @ meshes[k].data.vertices[v].co for k,v,_ in indices]
        floor = min(p.z for p in points)
        if not poses:
            scale = 10000/(max(p.z for p in points) - floor)
        poses.append([(round(p.x*scale), round((p.z-floor)*scale), round(-p.y*scale)) for p in points])

# Each object has its own vertex indices. Only join color splits within that object.
weld = {}
seams = [(weld.setdefault((k,v),len(weld)),m) for k,v,m in indices]
frames = worker['stabilize'](poses, faces, seams)
feet = frames[0,frames[0,:,1] < 300]
center = (feet.min(axis=0) + feet.max(axis=0)) // 2
center[1] = 0
frames -= center
frames[:,:,1] -= frames[:,:,1].min(axis=1, keepdims=True)
assert np.abs(frames).max() < 32768 and np.all(frames[:,:,1].min(axis=1)==0)
assert frames[:,np.array(labels)=='Eye',2].mean() > 0
assert all(k == 3 for k in np.array(list(indices),dtype=object)[frames[:,:,1].argmin(axis=1),0])
# Measure each planted boot's backward travel in studs. Use only the
# lowest boot at each sample so the airborne return swing is ignored.
walk = frames[count:2*count]
boots = np.array([k == 3 for k, _, _ in indices])
for side in [-1, 1]:
    mask = boots & (frames[0,:,0] * side > 0)
    clearance = walk[:,mask,1].min(axis=1) * .00055
    assert clearance.max() > .25 and np.count_nonzero(clearance < .01) == count // 2
travel = []
for pose, following in zip(walk, np.roll(walk, -1, axis=0)):
    planted = boots & (pose[:,1] < 100)
    travel.append(np.median(pose[planted,2] - following[planted,2]) * 5.5 / 10000)
assert max(abs(step - .365) for step in travel) < .01
print("Boot samples", np.round(travel, 3), "cycle", sum(travel))
data = bytearray(struct.pack('<HH', len(indices), len(faces)))
data.extend(np.asarray(faces,dtype='<u2').tobytes())
data.extend(b''.join(colors))
# Drivers have no loading clip. Fill WorkerMesh's third slot with the idle cycle.
for i in (0,1,0):
    clip = frames[i*count:(i+1)*count]
    travel = np.linalg.norm(clip - clip[0],axis=2).max()
    assert travel > 10
    print('Clip', i, 'frame ms', periods[i], 'motion', round(travel))
    data.extend(struct.pack('<H', periods[i]))
    data.extend(clip.astype('<i2').tobytes())
print('Farmer',len(indices),'vertices',len(faces),'triangles',len(materials),'materials',len(data),'bytes')
assert len(data) < 220000
(root/'cab/DriverFarmer.luau').write_bytes(
    b'-- Quaternius CC0. See scripts/bake-farmer.py\nreturn "' + base64.b64encode(data) + b'"\n')
