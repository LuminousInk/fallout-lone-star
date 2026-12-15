"""Build a separate glTF animation test from Kit's original textured mesh.
Run from rebuild with the same dependencies as tripo-contacts.py.
"""
from pathlib import Path
import runpy, json, struct, math
import numpy as np

load = runpy.run_path("scripts/tripo-contacts.py")["load"]
pos, uv, tris, normals, image = load(next(Path("../Tripo").glob("3-*.glb")), full=True)
from portraits import sculpt
body_count,body_faces=len(pos),len(tris)
pos,tris,col=sculpt(pos.astype(float),tris,np.zeros((body_count,3),dtype=np.uint8),3)
# Compute smooth normals for the new facial contours, keeping atlas seams intact.
face_tris=tris[body_faces:]-body_count
points=pos[body_count:]
abc=points[face_tris]
n=np.cross(abc[:,1]-abc[:,0],abc[:,2]-abc[:,0])
face_normals=np.zeros_like(points)
for j in range(3): np.add.at(face_normals,face_tris[:,j],n)
face_normals/=np.maximum(np.linalg.norm(face_normals,axis=1,keepdims=True),1e-8)
def rotate(v):
    return v[:, [2,1,0]] * [-1,1,1]

pos, normals = rotate(pos), rotate(normals)
x,y,z = pos.T
r = abs(x)
nodes = []
centers = []
def bone(name, parent, loc):
    i=len(nodes)
    centers.append(np.array(loc))
    if parent is not None:
        nodes[parent].setdefault("children",[]).append(i)
    nodes.append(dict(name=name,translation=(centers[i]-(centers[parent] if parent is not None else 0)).tolist()))
    return i

bone("Root",None,(0,0,0))
bone("Pelvis",0,(0,.50,0))
bone("Spine",1,(0,.585,-.006))
bone("Chest",2,(0,.677,-.012))
bone("Neck",3,(0,.788,-.005))
bone("Head",4,(0,.825,.003))
weights=np.zeros((len(pos),18))
def fade(a,b,v):
    t=np.clip((v-a)/(b-a),0,1)
    return t*t*(3-2*t)

# The hat brim, thigh holster and shoulder pads stay attached to their wearer.
arm = fade(.065,.116,r) * fade(.464,.493,y) * (1-fade(.748,.791,y))
arm = np.where(y<.685, (r>np.interp(y,[.46,.505,.56,.64,.685],[.226,.22,.167,.142,.093]))*(y>.45),arm)
arm = np.where((y>.685)&(y<.735)&(r>.113),1,arm)
leg = (1-arm)*(1-fade(.46,.555,y))
body=1-arm-leg
a,b,c,d=fade(.548,.617,y),fade(.62,.701,y),fade(.743,.8,y),fade(.8,.836,y)
weights[:,1:6]=body[:,None]*np.column_stack([1-a,a-b,b-c,c-d,d])
for side,label in [(1,"L"),(-1,"R")]:
    sh=bone("UpperArm."+label,3,(side*.103,.734,-.012))
    el=bone("Forearm."+label,sh,(side*.181,.626,-.006))
    bone("Hand."+label,el,(side*.227,.556,.009))
    hip=bone("Thigh."+label,1,(side*.058,.49,.012))
    knee=bone("Shin."+label,hip,(side*.096,.27,.009))
    bone("Foot."+label,knee,(side*.128,.076,.0))
    mask=(x>=0) if side==1 else (x<0)
    e=1-fade(.598,.657,y)
    w=1-fade(.534,.572,y)
    weights[:,sh:sh+3]=(mask*arm)[:,None]*np.column_stack([1-e,e-w,w])
    k=1-fade(.232,.298,y)
    f=1-fade(.052,.104,y)
    weights[:,hip:hip+3]=(mask*leg)[:,None]*np.column_stack([1-k,k-f,f])
assert np.allclose(weights.sum(1),1) and np.min(weights)>-1e-6
joints=np.argsort(-weights,axis=1)[:,:4]
weights=np.take_along_axis(weights,joints,axis=1)
assert np.allclose(weights.sum(1),1)

blob=bytearray()
views,access=[],[]
def view(data):
    blob.extend(bytes(-len(blob)%4))
    views.append(dict(buffer=0,byteOffset=len(blob),byteLength=len(data)))
    blob.extend(data)
    return len(views)-1

def acc(data,kind,fmt="<f4",extrema=False):
    arr=np.ascontiguousarray(data,dtype=fmt)
    a=dict(bufferView=view(arr.tobytes()),componentType={"<f4":5126,"<u2":5123,"<u4":5125}[fmt],count=len(arr),type=kind)
    if extrema:
        v=arr.reshape(len(arr),-1)
        a.update(min=v.min(0).tolist(),max=v.max(0).tolist())
    access.append(a)
    return len(access)-1

attrs=dict(POSITION=acc(pos[:body_count],"VEC3",extrema=True),NORMAL=acc(normals,"VEC3"),TEXCOORD_0=acc(uv,"VEC2"),
           JOINTS_0=acc(joints[:body_count],"VEC4","<u2"),WEIGHTS_0=acc(weights[:body_count],"VEC4"))
prim=dict(attributes=attrs,indices=acc(tris[:body_faces].flatten(),"SCALAR","<u2"),material=0)
portrait_attrs=dict(POSITION=acc(pos[body_count:],"VEC3",extrema=True),
                    NORMAL=acc(rotate(face_normals),"VEC3"),
                    COLOR_0=acc((col[body_count:]/255)**2.2,"VEC3"),
                    JOINTS_0=acc(joints[body_count:],"VEC4","<u2"),
                    WEIGHTS_0=acc(weights[body_count:],"VEC4"))
portrait=dict(attributes=portrait_attrs,indices=acc(face_tris.flatten(),"SCALAR","<u2"),material=1)
inverse=np.tile(np.eye(4),(len(nodes),1,1))
inverse[:,3,:3]=-np.array(centers)
skin=dict(name="Kit",joints=list(range(len(nodes))),skeleton=0,inverseBindMatrices=acc(inverse,"MAT4"))
animations=[]
def animate(name,seconds,tracks):
    times=np.linspace(0,seconds,round(seconds*30)+1)
    clock=acc(times,"SCALAR",extrema=True)
    samplers,channels=[],[]
    for joint,axis,angle in tracks:
        theta=np.radians(angle(times))/2
        q=np.zeros((len(times),4))
        q[:,axis]=np.sin(theta)
        q[:,3]=np.cos(theta)
        channels.append(dict(sampler=len(samplers),target=dict(node=joint,path="rotation")))
        samplers.append(dict(input=clock,output=acc(q,"VEC4"),interpolation="LINEAR"))
    animations.append(dict(name=name,samplers=samplers,channels=channels))

animate("Idle",4,[(2,0,lambda t:1.4*np.sin(t*math.pi/2)),(3,2,lambda t:.7*np.sin(t*math.pi/2)),(5,1,lambda t:4*np.sin(t*math.pi/2))])
def raise_arm(t):
    return fade(.05,.75,t)*(1-fade(1.96,2.7,t))
animate("Greeting",2.8,[(6,2,lambda t:44*raise_arm(t)),(7,2,lambda t:raise_arm(t)*(96+10*np.sin(9*t))),
                         (8,2,lambda t:raise_arm(t)*12*np.sin(9*t+.4)),(5,2,lambda t:-5*raise_arm(t)),(3,1,lambda t:-5*raise_arm(t))])
nodes.append(dict(name="Kit",mesh=0,skin=0))
img=view(image)
blob.extend(bytes(-len(blob)%4))
scene=dict(asset=dict(version="2.0"),scene=0,scenes=[dict(nodes=[0,len(nodes)-1])],nodes=nodes,
           skins=[skin],animations=animations,meshes=[dict(name="Kit",primitives=[prim,portrait])],
           textures=[dict(source=0)],images=[dict(bufferView=img,mimeType="image/jpeg")],
           materials=[dict(name="Work leathers",pbrMetallicRoughness=dict(baseColorTexture=dict(index=0),metallicFactor=0,roughnessFactor=.84)),dict(name="Portrait",pbrMetallicRoughness=dict(metallicFactor=0,roughnessFactor=.78))],
           buffers=[dict(byteLength=len(blob))],bufferViews=views,accessors=access)
meta=json.dumps(scene,separators=(",",":")).encode()
meta+=b' '*(-len(meta)%4)
with Path("../Kit-Rig-02.glb").open("xb") as out:
    out.write(struct.pack("<4sIII4s",b"glTF",2,28+len(meta)+len(blob),len(meta),b"JSON")+meta+struct.pack("<I4s",len(blob),b"BIN\0")+blob)
print(len(tris),"triangles",len(centers),"joints",len(animations),"clips")
