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
medic = vendor == "Medical_Female_02"
donors = {"Medical_Female_02": "mia_smart", "Delivery_Male_01": "luca_smart"}
if vendor in donors:
    source = stock.parents[1] / "rocketbox-professions/Studio" / (vendor + ".glb")
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(source), disable_bone_shape=True)
scene = bpy.context.scene
rig, = [o for o in scene.objects if o.type == "ARMATURE"]
meshes = [o for o in scene.objects if o.type == "MESH"]
if vendor in donors:
    # Same bind positions, different local axes. Keep the profession mesh and
    # its weights, but let the donor armature evaluate its own rotations.
    original = rig
    donor = stock.parent / "Studio" / (donors[vendor] + ".glb")
    bpy.ops.import_scene.gltf(filepath=str(donor), disable_bone_shape=True)
    rig, = [o for o in scene.objects if o.type == "ARMATURE" and o != original]
    joints = {b.name: rig.matrix_world @ b.head_local for b in rig.data.bones}
    names = {}
    for bone in original.data.bones:
        pos = original.matrix_world @ bone.head_local
        distance, name = min(((pos - head).length, k) for k, head in joints.items())
        assert distance < .0001 and name not in names.values(), bone.name
        names[bone.name] = name
    assert len(names) == len(joints) == 80
    for obj in meshes:
        for group in obj.vertex_groups:
            group.name = names[group.name]
        modifier, = [m for m in obj.modifiers if m.type == 'ARMATURE']
        modifier.object = rig
    print("Matched 80 joints for", vendor)
rig.animation_data.use_nla = False
indices, faces = {}, []
split = any(m.name.endswith('_opacity') for m in bpy.data.materials)
for i, obj in enumerate(meshes):
    mesh = obj.data
    for tri in mesh.loop_triangles:
        name = mesh.materials[tri.material_index].name
        kind = name.split('_')[-1]
        assert kind in ('head', 'body', 'opacity', 'stetoskop')
        hair = kind == 'opacity'
        width = 256 if medic or split and kind != 'body' else 512
        face = []
        for loop in tri.loops:
            u, v = mesh.uv_layers.active.data[loop].uv
            # One half of a 512 atlas per material, inset by half a texel.
            u = (min(1,max(0,u))*(width-1)+.5+256*(hair or kind == 'stetoskop'))/512
            v = (min(1,max(0,1-v))*255+.5+256*(kind in ("body", "stetoskop")))/512
            key = (i, mesh.loops[loop].vertex_index, round(65535*u), round(65535*v))
            face.append(indices.setdefault(key, len(indices)))
        assert len(set(face)) == 3
        faces.append(face)
def sample(clip, steps, loop):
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
        graph = bpy.context.evaluated_depsgraph_get()
        objects = [o.evaluated_get(graph) for o in meshes]
        pts = np.array([objects[i].matrix_world @ objects[i].data.vertices[j].co for i,j,_,_ in indices])
        frames.append(pts[:,[0,2,1]] * [1,1,-1])
    frames = np.array(frames)
    # Anchor each clip on its first stance, preserving authored weight shifts.
    feet = frames[0,frames[0,:,1] < frames[0,:,1].min()+.04]
    center = (feet.min(0)+feet.max(0))/2
    frames -= center
    frames[:,:,1] -= frames[:,:,1].min(axis=1,keepdims=True)
    print(clip, "samples",len(frames),"ms",period,"feet spread",np.round(np.ptp(feet,axis=0),3))
    return frames, period


idle, ms = sample("Idle", 10, True)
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
