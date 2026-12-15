"""Write portable glTF copies of the five game meshes without touching the Tripo originals."""
import base64
import json
from pathlib import Path
import struct
import zipfile
import numpy as np

names = ["Archivist Vale", "Rook", "Warden Sable", "Kit", "Penny"]
out = Path("../Lone-Star-Guides-07")
out.mkdir(exist_ok=True)
for i, name in enumerate(names):
    source = Path(f"cab/TripoData{i}.luau").read_text(encoding="utf8")
    buf = base64.b64decode(source.split('"')[1],validate=True)
    nv,nf = struct.unpack_from("<HH",buf)
    assert len(buf)==4+9*nv+6*nf and nf<15000
    data = np.frombuffer(buf,offset=4,count=nv,dtype=[("pos","<i2",3),("rgb","u1",3)])
    pts = data["pos"] * np.array([-1.,1.,-1.])/32000
    rgb = (data["rgb"].astype(float)/255)**2.2
    tri = np.frombuffer(buf,offset=4+nv*9,dtype="<u2").reshape(-1,3).astype(int)
    assert tri.max()<nv
    a,b,c = pts[tri].transpose(1,0,2)
    normal = np.cross(b-a,c-a)
    assert (np.linalg.norm(normal,axis=1)>1e-12).all()
    smooth = np.zeros_like(pts)
    for j in range(3):
        np.add.at(smooth,tri[:,j],normal)
    lengths=np.linalg.norm(smooth,axis=1)
    smooth[lengths<1e-12]=[0,0,1]
    smooth /= np.linalg.norm(smooth,axis=1,keepdims=True)
    binary=bytearray()
    views=[]
    accessors=[]
    def add(arr,scalar=False,position=False):
        binary.extend(bytes(-len(binary)%4))
        raw=arr.astype("<u2" if scalar else "<f4").tobytes()
        views.append(dict(buffer=0,byteOffset=len(binary),byteLength=len(raw)))
        binary.extend(raw)
        acc=dict(bufferView=len(views)-1,componentType=5123 if scalar else 5126,
                 count=len(arr),type="SCALAR" if scalar else "VEC3")
        if position:
            acc.update(min=arr.min(0).tolist(),max=arr.max(0).tolist())
        accessors.append(acc)
        return len(views)-1
    attr=dict(POSITION=add(pts,position=True),NORMAL=add(smooth),COLOR_0=add(rgb))
    primitive=dict(attributes=attr,indices=add(tri.flatten(),True),material=0)
    binary.extend(bytes(-len(binary)%4))
    gltf=dict(asset=dict(version="2.0"),scene=0,scenes=[dict(nodes=[0])],
              nodes=[dict(name=name,mesh=0)],meshes=[dict(name=name,primitives=[primitive])],
              materials=[dict(pbrMetallicRoughness=dict(metallicFactor=0,roughnessFactor=.78))],
              buffers=[dict(byteLength=len(binary))],bufferViews=views,accessors=accessors)
    meta=json.dumps(gltf,separators=(",",":")).encode()
    meta+=b' '*(-len(meta)%4)
    with (out/(name+".glb")).open("xb") as f:
        f.write(struct.pack("<4sIII4s",b"glTF",2,28+len(meta)+len(binary),len(meta),b"JSON"))
        f.write(meta+struct.pack("<I4s",len(binary),b"BIN\0")+binary)
    print(name,nf)
with zipfile.ZipFile(out.with_suffix(".zip"),"x",compression=zipfile.ZIP_DEFLATED) as z:
    for name in names:
        z.write(out/(name+".glb"),name+".glb")
    z.write("../Kit-Rig-04.glb","Rigged/Kit.glb")
    z.write("../Kit-Rig-04-compact.glb","Rigged/Kit-compact.glb")
    z.write("../Kit-Greeting-04.mp4","Rigged/Greeting.mp4")
