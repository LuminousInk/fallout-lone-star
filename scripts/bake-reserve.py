"""Bake the CC0 George reserve guard with Blender, then run again with Python to package."""
from pathlib import Path
import struct
import sys
import hashlib

root = Path(__file__).resolve().parents[1]
folder = root / "build/field-cast"
source = folder / "mech_pack-George.glb"
assert hashlib.sha256(source.read_bytes()).hexdigest() == "5daaf45a3b467dcae1fb0246b1a2edd875189cef5381fff8973028793f1bb69c"
mesh = folder / "reserve.bin"


def bake():
    import bpy
    import numpy as np
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(source), disable_bone_shape=True)
    body = bpy.data.objects["George"]
    rig = body.find_armature()
    rig.animation_data.use_nla = False
    scene = bpy.context.scene
    data = body.data
    indices, faces = {}, []
    data.calc_loop_triangles()
    for tri in data.loop_triangles:
        face = []
        for loop in tri.loops:
            u, v = data.uv_layers.active.data[loop].uv
            key = (data.loops[loop].vertex_index, round(65535*min(1,max(0,u))), round(65535*min(1,max(0,1-v))))
            face.append(indices.setdefault(key, len(indices)))
        faces.append(face)
    print("Reserve topology", len(indices), len(faces))
    frames, timings = [], []
    for name, count in (("Idle", 10), ("Hello", 16)):
        action = bpy.data.actions[name]
        rig.animation_data.action = action
        rig.animation_data.action_slot = action.slots[0]
        start, end = action.frame_range
        steps = count if name == "Idle" else count-1
        timings.append(round((end-start)*1000*scene.render.fps_base/(scene.render.fps*steps)))
        for i in range(count):
            frame = start+(end-start)*i/steps
            scene.frame_set(int(frame), subframe=frame-int(frame))
            obj = body.evaluated_get(bpy.context.evaluated_depsgraph_get())
            xyz = np.array([tuple(obj.matrix_world @ obj.data.vertices[j].co) for j, _, _ in indices])
            frames.append(xyz[:, [0,2,1]] * [1,1,-1])
    poses = np.array(frames)
    poses[:,:,1] -= poses[:,:,1].min(axis=1)[:,None]
    height = poses[0,:,1].max()
    feet = poses[0,poses[0,:,1]<height*.04]
    for axis in (0,2):
        poses[:,:,axis] -= (feet[:,axis].max()+feet[:,axis].min())/2
    poses = np.rint(poses*(10000/height))
    assert np.abs(poses).max()<32768 and min(timings)>0
    print("Reserve periods", timings, "bounds", poses.min(axis=(0,1)), poses.max(axis=(0,1)))
    with mesh.open('wb') as f:
        f.write(struct.pack('<5H',len(indices),len(faces),*timings,16))
        f.write(np.asarray(faces,dtype='<u2').tobytes())
        f.write(np.asarray([(u,v) for _,u,v in indices],dtype='<u2').tobytes())
        f.write(poses.astype('<i2').tobytes())


def pack():
    import base64, io, json
    from PIL import Image
    sys.path.insert(0,str(root / 'build/rocketbox1216/packages'))
    import zstandard
    blob = source.read_bytes()
    n = struct.unpack_from('<I',blob,12)[0]
    doc = json.loads(blob[20:20+n])
    view = doc['bufferViews'][doc['images'][0]['bufferView']]
    start = 28+n+view.get('byteOffset',0)
    color = Image.open(io.BytesIO(blob[start:start+view['byteLength']])).convert('RGBA')
    pixels = color.resize((512,512), Image.Resampling.LANCZOS).tobytes()
    compress = zstandard.ZstdCompressor(level=12).compress
    raw = mesh.read_bytes()+compress(pixels)
    print("Reserve size", len(raw))
    assert len(raw)<=2400000
    payload = compress(raw)
    out = root / "cab/ReserveStock"
    out.mkdir(exist_ok=True)
    parts = []
    for i in range(0,len(payload),135000):
        key = f"Part{len(parts)+1}"
        parts.append(f'require(script:WaitForChild("{key}", 10))')
        (out/(key+".luau")).write_bytes(b'return "'+base64.b64encode(payload[i:i+135000])+b'"\n')
    (out/"init.luau").write_bytes(("-- Quaternius George, CC0. See docs/field-cast.json\nreturn {"+", ".join(parts)+"}\n").encode())
    print("Reserve packed",len(payload),len(parts))


if 'bpy' in sys.modules:
    bake()
else:
    pack()
