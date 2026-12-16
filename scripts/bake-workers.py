"""Run with Blender --background --factory-startup --disable-autoexec --python scripts/bake-workers.py.
Append -- --drone for the Wattz factory drone, or -- --rat for the Quaternius cache rat instead of the two workers. All source GLBs stay unchanged.
"""
import base64
import math
import sys
from pathlib import Path
import struct

import bmesh
import bpy
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / 'build/npc-scout-1216'
CLIPS = ('Idle', 'Walk', 'PickUp', 'Walk_Carry')
COUNT = 10


def color(channel):
    srgb = 12.92 * channel if channel <= .0031308 else 1.055 * channel ** (1 / 2.4) - .055
    return max(0, min(255, round(srgb * 255)))


def simplify(body, target):
    # Source duplicates vertices for flat normals. Weld them before reducing the
    # bind pose, keeping a single skinned topology for every animation sample.
    mesh = bmesh.new()
    mesh.from_mesh(body.data)
    bmesh.ops.remove_doubles(mesh, verts=list(mesh.verts), dist=0.0001)
    mesh.to_mesh(body.data)
    mesh.free()
    bpy.context.view_layer.objects.active = body
    reduce = body.modifiers.new('Worker LOD', 'DECIMATE')
    reduce.ratio = target / len(body.data.polygons)
    reduce.use_collapse_triangulate = True
    bpy.ops.object.modifier_move_to_index(modifier=reduce.name, index=0)
    bpy.ops.object.modifier_apply(modifier=reduce.name)


def stabilize(poses, faces, indices):
    # Resolve local shoulder folds from LOD collapse. Project the vertices of
    # faces that reverse normals between samples toward a positive normal dot
    # product, distributing the smallest linear correction over each triangle.
    # Work on welded indices so coincident material seams stay coincident.
    remap = np.array([v for v, _ in indices])
    _, unique, inverse = np.unique(remap, return_index=True, return_inverse=True)
    tri = inverse[np.array(faces)]
    anim = np.array(poses, dtype=float)[:, unique, :]
    previous = [i-1 if i % COUNT else i+COUNT-1 for i in range(len(poses))]
    for iteration in range(60):
        quant = np.rint(anim).astype(np.int64)
        abc = quant[:,tri,:]
        normals = np.cross(abc[:,:,1]-abc[:,:,0], abc[:,:,2]-abc[:,:,0])
        dot = (normals * normals[previous]).sum(axis=-1)
        bad = np.argwhere(dot <= 0)
        if not len(bad):
            break
        for i, face in bad:
            j = previous[i]
            for now, other in ((i,j),(j,i)):
                a,b,c = abc[now,face]
                direction = normals[other,face]
                db = np.cross(c-a, direction)
                dc = np.cross(direction, b-a)
                gradient = np.array([-db-dc, db, dc],dtype=float)
                target = 0.2*np.linalg.norm(normals[now,face])*np.linalg.norm(direction)
                correction = (target - dot[i,face]) / max(1.,(gradient**2).sum())
                anim[now,tri[face]] += gradient*correction*.55
    print('WORKER normal check', iteration, len(bad), 'max adjustment', np.abs(quant-np.array(poses)[:,unique,:]).max())
    assert not len(bad)
    return quant[:,inverse,:]


def bake(sex, target):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    rat = sex == 'Rat'
    source = ROOT / 'build/creature-scout/Rat.glb' if rat else SOURCE / f'Worker_{sex}.glb'
    drone = sex == 'Drone'
    if drone:
        source = ROOT / 'build/field-cast/cyberpunk_pack-Enemy_Flying.glb'
    bpy.ops.import_scene.gltf(filepath=str(source), disable_bone_shape=rat or drone)
    scene = bpy.context.scene
    if drone:
        meshes = [o for o in scene.objects if o.type == 'MESH']
        assert len(meshes) == 2 and meshes[0].find_armature() == meshes[1].find_armature()
        bpy.ops.object.select_all(action='DESELECT')
        for obj in meshes:
            obj.select_set(True)
        body = bpy.context.view_layer.objects.active = meshes[0]
        bpy.ops.object.join()
    else:
        body = bpy.data.objects['Rat' if rat else 'Body']
    rig = body.find_armature()
    assert rig and body.matrix_world.determinant() > 0
    simplify(body, target)
    if drone:
        bpy.ops.object.material_slot_remove_unused()
        print('Drone materials', [m.name for m in body.data.materials])
        assert 'Material' in [m.name for m in body.data.materials], 'lost red eye'
    palette = [bytes(color(v) for v in mat.diffuse_color[:3]) for mat in body.data.materials]
    indices, faces = {}, []
    for triangle in body.data.polygons:
        assert len(triangle.vertices) == 3
        # Split only albedo seams. The axis rotation below has determinant +1.
        faces.append(tuple(indices.setdefault((v, triangle.material_index), len(indices))
                           for v in triangle.vertices))
    colors = b''.join(palette[m] for _, m in indices)
    assert set(m for _, m in indices) == set(range(len(palette)))
    data = bytearray(struct.pack('<HH', len(indices), len(faces)))
    for face in faces:
        data.extend(struct.pack('<3H', *face))
    data.extend(colors)
    fps = scene.render.fps / scene.render.fps_base
    poses, periods = [], []
    height = None
    if rat or drone:
        rig.animation_data.use_nla = False
    clips = ['RatArmature|Rat_'+c for c in ('Idle','Walk','Run')] if rat else CLIPS
    if drone:
        clips = ['CharacterArmature|' + c for c in ('Idle', 'Walk', 'Run')]
    for clip in clips:
        action = bpy.data.actions[clip]
        rig.animation_data.action = action
        rig.animation_data.action_slot = action.slots[0]
        start, end = action.frame_range
        period = round((end - start) * 1000 / (fps * COUNT))
        periods.append(period)
        roots = []
        for sample in range(COUNT):
            frame = start + (end - start) * sample / COUNT
            scene.frame_set(math.floor(frame), subframe=frame % 1)
            graph = bpy.context.evaluated_depsgraph_get()
            obj = body.evaluated_get(graph)
            skeleton = rig.evaluated_get(graph)
            root = skeleton.matrix_world @ skeleton.pose.bones[0].head
            roots.append(root)
            points = [obj.matrix_world @ obj.data.vertices[v].co for v, _ in indices]
            floor = min(p.z for p in points)
            if height is None:
                height = max(p.z for p in points) - floor
            scale = 10000 / height
            coords = [(round((p.x - root.x) * scale), round((p.z - floor) * scale),
                       round((root.y - p.y) * scale)) for p in points]
            if drone and sample == 0:
                eye = skeleton.matrix_world @ skeleton.pose.bones['Eye'].head
                assert eye.y < root.y
            if rat and sample == 0:
                head, tail = [skeleton.matrix_world @ skeleton.pose.bones[b].head for b in ('Head', 'Tail1')]
                assert head.y < tail.y
                print('RAT', clip, len(indices), len(faces), height, np.min(coords,axis=0),np.max(coords,axis=0))
            if clip == 'Idle' and sample == 0:
                face_depth = [v[2] for v, (_, m) in zip(coords, indices)
                              if body.data.materials[m].name == 'Face']
                assert sum(face_depth) / len(face_depth) > 800
                print('WORKER', sex, len(indices), len(faces), list(map(bytes.hex, palette)),
                      'face depth', round(sum(face_depth) / len(face_depth)))
            poses.append(coords)
        print('WORKER', clip, period, 'root drift', round((roots[-1]-roots[0]).length, 4))
    frames = stabilize(poses, faces, indices)
    feet = frames[0] if rat or drone else frames[0,frames[0,:,1] < 300]
    center = (feet.min(axis=0) + feet.max(axis=0)) // 2
    center[1] = 0
    frames -= center
    if 'Walk_Carry' in clips:
        carry = frames[-COUNT:] * (5.5 / 10000)
        hands = []
        for side in ('L', 'R'):
            hand = body.vertex_groups['Fist.' + side].index
            mask = [any(g.group == hand and g.weight > .5 for g in body.data.vertices[v].groups)
                    for v, _ in indices]
            pts = carry[:, mask, :]
            centerline = (pts.min(axis=1) + pts.max(axis=1)) / 2
            assert np.ptp(centerline[:, 1]) > .3 and centerline[:, 2].min() > 1.3
            hands.append(centerline)
        assert np.all(hands[0][:, 0] - hands[1][:, 0] > 1)
        midpoint = (hands[0] + hands[1]) * .5
        print('HANDS', sex, 'stud offsets at height 5.5', midpoint.round(3).tolist())
    assert np.all(frames[:,:,1].min(axis=1)==0) and np.abs(frames).max()<32768
    for i, period in enumerate(periods):
        data.extend(struct.pack('<H', period))
        data.extend(frames[i*COUNT:(i+1)*COUNT].astype('<i2').tobytes())
    return data


if __name__ == '__main__':
    if '--drone' in sys.argv:
        blob = bake('Drone', 1200)
        print('Drone bytes', len(blob))
        assert len(blob) < 190000
        (ROOT / 'cab/FactoryDroneData.luau').write_bytes(
            b'-- Quaternius CC0 Cyberpunk Game Kit. scripts/bake-workers.py -- --drone\nreturn "' +
            base64.b64encode(blob) + b'"\n')
    elif '--rat' in sys.argv:
        blob = bake('Rat', 960)
        assert len(blob) < 150000
        (ROOT / 'cab/CacheRatData.luau').write_bytes(
            b'-- Quaternius CC0, Easy Enemies. Bake with scripts/bake-workers.py -- --rat\nreturn "' +
            base64.b64encode(blob) + b'"\n')
    else:
        for model, target in [('Male', 1470), ('Female', 1370)]:
            blob = bake(model, target)
            print('WORKER', model, 'raw', len(blob))
            assert len(blob) < 240000
            path = ROOT / 'cab' / f'Worker{model}.luau'
            path.write_bytes(b'-- Quaternius worker. See scripts/bake-workers.py\nreturn "' +
                             base64.b64encode(blob) + b'"\n')
