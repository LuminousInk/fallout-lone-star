"""Sample the licensed Andre rig in Blender, preserving seams and original UVs."""
from pathlib import Path
import math
import sys
import struct
import bpy
import numpy as np

stock = Path(__file__).resolve().parents[1] / "build/rocketbox1216"
vendor = sys.argv[-1] if '--vendor' in sys.argv else None
source = stock / 'Studio/andre_casual.glb'
if vendor:
    source = stock.parent / 'rocketbox-extra/Studio' / (vendor+'.glb')
    stock = stock.parent / 'rocketbox-extra' / vendor
    stock.mkdir(exist_ok=True)
sys.path.insert(0, str(Path(__file__).resolve().parent))
from workshop_atlas import PROFESSIONS, CREW, layout
crew = "--crew" in sys.argv
if crew:
    assert vendor in CREW
    stock = stock.with_name(CREW[vendor])
    stock.mkdir(exist_ok=True)

if vendor in PROFESSIONS:
    source = stock.parents[1] / "rocketbox-professions/Studio" / (vendor + ".glb")
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(source), disable_bone_shape=True)
scene = bpy.context.scene
rig, = [o for o in scene.objects if o.type == "ARMATURE"]
meshes = [o for o in scene.objects if o.type == "MESH"]
if vendor in PROFESSIONS:
    # Same bind positions, different local axes. Keep the profession mesh and
    # its weights, but let the donor armature evaluate its own rotations.
    original = rig
    donor = stock.parent / "Studio" / (PROFESSIONS[vendor][0] + ".glb")
    bpy.ops.import_scene.gltf(filepath=str(donor), disable_bone_shape=True)
    rig, = [o for o in scene.objects if o.type == "ARMATURE" and o != original]
    joints = {b.name: rig.matrix_world @ b.head_local for b in rig.data.bones}
    names = {}
    for bone in original.data.bones:
        if bone.name == "neutral_bone":
            assert not any(obj.vertex_groups[g.group].name == bone.name and g.weight > 0
                           for obj in meshes for v in obj.data.vertices for g in v.groups)
            continue
        pos = original.matrix_world @ bone.head_local
        distance, name = min(((pos - head).length, k) for k, head in joints.items())
        assert distance < .0001 and name not in names.values(), bone.name
        names[bone.name] = name
    assert len(names) == len(joints) == 80
    for obj in meshes:
        for group in obj.vertex_groups:
            group.name = names.get(group.name, group.name)
        modifier, = [m for m in obj.modifiers if m.type == 'ARMATURE']
        modifier.object = rig
    print("Matched 80 joints for", vendor)
if crew:
    # Reduce the rest mesh before sampling, keeping a common topology and
    # joint weights through every clip. Reserve more detail for the face.
    total = sum(len(o.data.loop_triangles) for o in meshes)
    for obj in meshes:
        bpy.context.view_layer.objects.active = obj
        region = obj.vertex_groups.new(name="Clothing")
        for v in obj.data.vertices:
            z = (obj.matrix_world @ v.co).z
            region.add([v.index], .15 if z > 1.46 else 1.0, 'REPLACE')
        reduce = obj.modifiers.new(name="Workshop budget", type="DECIMATE")
        reduce.ratio = min(1, 1900 / total)
        reduce.vertex_group = region.name
        reduce.vertex_group_factor = .8
        reduce.use_collapse_triangulate = True
        bpy.ops.object.modifier_move_to_index(modifier=reduce.name, index=0)
        bpy.ops.object.modifier_apply(modifier=reduce.name)
        obj.data.calc_loop_triangles()
rig.animation_data.use_nla = False
indices, faces = {}, []
tiles = layout(m.name for obj in meshes for m in obj.data.materials if not m.name.endswith("_pistol"))
for i, obj in enumerate(meshes):
    mesh = obj.data
    for tri in mesh.loop_triangles:
        name = mesh.materials[tri.material_index].name
        kind = name.split('_')[-1]
        # Omit the clear face shield. The game mesh treats its glass as opaque.
        if kind == "pistol" or (vendor == "Fire_Male_02" and kind == "opacity"):
            continue
        x, y, width = tiles[kind]
        face = []
        for loop in tri.loops:
            u, v = mesh.uv_layers.active.data[loop].uv
            # One half of a 512 atlas per material, inset by half a texel.
            u = (min(1,max(0,u))*(width-1)+.5+x)/512
            v = (min(1,max(0,1-v))*255+.5+y)/512
            key = (i, mesh.loops[loop].vertex_index, round(65535*u), round(65535*v))
            face.append(indices.setdefault(key, len(indices)))
        assert len(set(face)) == 3
        faces.append(face)

porter = vendor == "Construction_Male_07" or crew
travel = 1.45449 if crew and PROFESSIONS[vendor][0] == "mia_smart" else 1.213
if porter:
    from porter_pose import pose

def sample(clip, steps, loop, role=None):
    action = bpy.data.actions[clip]
    rig.animation_data.action = action
    rig.animation_data.action_slot = action.slots[0]
    start, end = action.frame_range
    if vendor and clip == "Talk":
        end = min(end, start + 2.4 * scene.render.fps / scene.render.fps_base)
    period = round((end-start)*1000*scene.render.fps_base/(scene.render.fps*steps))
    frames = []
    for frame in range(steps if loop else steps + 1):
        t = start + frame*(end-start)/steps
        scene.frame_set(math.floor(t), subframe=t%1)
        if role:
            pose(rig, role, frame / steps)
        graph = bpy.context.evaluated_depsgraph_get()
        objects = [o.evaluated_get(graph) for o in meshes]
        pts = np.array([objects[i].matrix_world @ objects[i].data.vertices[j].co for i,j,_,_ in indices])
        if porter and clip == "Walk":
            pts[:,1] -= travel * (1 - frame / steps)
        frames.append(pts[:,[0,2,1]] * [1,1,-1])
    frames = np.array(frames)
    # Anchor each clip on its first stance, preserving authored weight shifts.
    feet = frames[0,frames[0,:,1] < frames[0,:,1].min()+.04]
    center = (feet.min(0)+feet.max(0))/2
    if porter:
        center[:] = 0
    frames -= center
    frames[:,:,1] -= frames[:,:,1].min(axis=1,keepdims=True)
    print(clip, "samples",len(frames),"ms",period,"feet spread",np.round(np.ptp(feet,axis=0),3))
    return frames, period


idle, ms = sample("Idle", 10, True)
if porter:
    walk, wave_ms = sample("Walk", 10, True)
    sort, _ = sample("Idle", 10, True, "sort")
    if crew:
        wave = np.concatenate((walk, sort))
        print("stride", travel * 5.5 / np.ptp(idle[0,:,1]))
    else:
        carry, _ = sample("Walk", 10, True, "carry")
        wave = np.concatenate((walk, sort, carry))
    print("crate center", np.round(np.array([0,1.14,.38])*5.5/np.ptp(idle[0,:,1]), 3))
else:
    wave, wave_ms = sample("Talk", 12, False) if vendor else sample("Wave", 28, False)
scale = 10000/np.ptp(idle[0,:,1])
poses = np.rint(np.concatenate((idle,wave))*scale)
assert np.isfinite(poses).all() and np.abs(poses).max() < 32768
assert np.all(poses[:,:,1].min(axis=1)==0)
assert np.ptp(poses[:10],axis=0).max() > 10
assert np.ptp(poses[10:],axis=0).max() > (100 if vendor else 2500), "No greeting motion"
print("vertices",len(indices),"triangles",len(faces),"peak reach",np.argmax(poses[10:,:,1].max(axis=1)))
with (stock/("talk.bin" if vendor else "andre-wave.bin")).open("wb") as f:
    f.write(struct.pack("<5H",len(indices),len(faces),ms,wave_ms,len(wave)))
    f.write(np.array(faces,dtype="<u2").tobytes())
    f.write(np.array([k[2:] for k in indices],dtype="<u2").tobytes())
    f.write(poses.astype("<i2").tobytes())
