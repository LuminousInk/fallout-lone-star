"""Sample the licensed Andre rig in Blender, preserving seams and original UVs."""
from pathlib import Path
import math
import struct
import bpy
import numpy as np

stock = Path(__file__).resolve().parents[1] / "build/rocketbox1216"
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(stock / "Studio/andre_casual.glb"), disable_bone_shape=True)
scene = bpy.context.scene
rig, = [o for o in scene.objects if o.type == "ARMATURE"]
rig.animation_data.use_nla = False
action = bpy.data.actions["Idle"]
rig.animation_data.action = action
start, end = action.frame_range
ms = round((end-start) * 100 / scene.render.fps * scene.render.fps_base)
meshes = [o for o in scene.objects if o.type == "MESH"]
indices, faces = {}, []
for i, obj in enumerate(meshes):
    mesh = obj.data
    for tri in mesh.loop_triangles:
        name = mesh.materials[tri.material_index].name
        assert name in ("m007_head", "m007_body")
        face = []
        for loop in tri.loops:
            u, v = mesh.uv_layers.active.data[loop].uv
            # One half of a 512 atlas per material, inset by half a texel.
            u = (min(1,max(0,u))*511+.5)/512
            v = (min(1,max(0,1-v))*255+.5+256*(name=="m007_body"))/512
            key = (i, mesh.loops[loop].vertex_index, round(65535*u), round(65535*v))
            face.append(indices.setdefault(key, len(indices)))
        assert len(set(face)) == 3
        faces.append(face)
poses = []
for frame in range(10):
    t = start + frame*(end-start)/10
    scene.frame_set(math.floor(t), subframe=t%1)
    graph = bpy.context.evaluated_depsgraph_get()
    objects = [o.evaluated_get(graph) for o in meshes]
    pts = np.array([objects[i].matrix_world @ objects[i].data.vertices[j].co for i,j,_,_ in indices])
    pts = pts[:,[0,2,1]] * [1,1,-1]
    if frame == 0:
        feet = pts[pts[:,1] < pts[:,1].min()+.04]
        center = (feet.min(0)+feet.max(0))/2
        scale = 10000/np.ptp(pts[:,1])
        print("idle", start, end, ms, "hand", rig.pose.bones["mixamorig:LeftHand"].head)
    center[1] = pts[:,1].min()
    poses.append(np.rint((pts-center)*scale))
poses = np.array(poses)
assert np.abs(poses).max() < 32768 and np.ptp(poses, axis=0).max() > 10
print("vertices", len(indices), "triangles", len(faces), "motion", np.ptp(poses,axis=0).max())
with (stock/"andre.bin").open("wb") as f:
    f.write(struct.pack("<HHH", len(indices), len(faces), ms))
    f.write(np.array(faces, dtype="<u2").tobytes())
    f.write(np.array([k[2:] for k in indices], dtype="<u2").tobytes())
    f.write(poses.astype("<i2").tobytes())
