"""Offline orthographic proof from the same UVs and vertex tracks sent to Studio."""
from pathlib import Path
import struct
import numpy as np
from PIL import Image

import sys
vendor = sys.argv[-1] if "--vendor" in sys.argv else None
root = Path(__file__).resolve().parents[1] / "build/rocketbox1216"
if vendor:
    root = root.parent / "rocketbox-extra" / vendor
data = (root/("talk.bin" if vendor else "andre-wave.bin")).read_bytes()
nv,nf,ms,wave_ms,count = struct.unpack_from("<5H",data)
texture = np.asarray(Image.open(root/"atlas.png"))
faces = np.frombuffer(data,"<u2",nf*3,10).reshape(-1,3)
uv = np.frombuffer(data,"<u2",nv*2,10+nf*6).reshape(-1,2)/65535*512
points = np.frombuffer(data,"<i2",offset=10+nf*6+nv*4).reshape(10+count,nv,3)


def pose(t):
    def between(x,y,f):
        return points[x]*(1-f)+points[y]*f
    frame = t*1000/ms
    idle = between(int(frame),int(frame)+1,frame%1)
    sample = t*1000/wave_ms
    if sample >= count-1:
        return idle
    weight = min(1,t/.35,((count-1)*wave_ms/1000-t)/.35)
    weight = weight**2*(3-2*weight)
    wave = between(10+int(sample),11+int(sample),sample%1)
    return idle*(1-weight)+wave*weight


def render(x0,seconds,scale,offset,yaw):
    p = pose(seconds)
    cs,sn = np.cos(yaw), np.sin(yaw)
    p = p @ np.array([[cs,0,sn],[0,-1,0],[-sn,0,cs]]) * scale
    p[:,:2] += offset
    normals = np.zeros_like(p)
    a,b,c = p[faces].transpose(1,0,2)
    n = np.cross(b-a,c-a)
    for col in faces.T:
        np.add.at(normals,col,n)
    normals /= np.maximum(np.linalg.norm(normals,axis=1,keepdims=True),1e-8)
    depth = np.full((720,420),-1e9)
    for ids in faces[n[:,2] < -1e-6]:
        tri = p[ids]
        x,y = np.maximum(tri[:,:2].min(0).astype(int),0)
        X,Y = np.minimum(tri[:,:2].max(0).astype(int)+1,[420,720])
        if X<=x or Y<=y:
            continue
        iy,ix = np.mgrid[y:Y,x:X]
        sample = np.array([ix.ravel(),iy.ravel(),np.ones(ix.size)])
        w = np.linalg.solve(np.vstack([tri[:,:2].T,np.ones(3)]),sample)
        z = tri[:,2]@w
        visible = (w.min(0)>=-1e-8)&(z>depth[iy,ix].ravel())
        J,I = iy.ravel()[visible],ix.ravel()[visible]
        U,V = (uv[ids].T@w[:,visible]).astype(int)
        keep = texture[V,U,3] >= 128
        visible[visible] = keep
        J,I,U,V = J[keep],I[keep],U[keep],V[keep]
        light = .64+.54*np.maximum(0,(normals[ids]@[-.36,.48,-.8])@w[:,visible])
        out[J,I+x0] = np.minimum(255,texture[V,U,:3]*light[:,None])
        depth[J,I] = z[visible]


out = np.full((720,1280,3),[44,43,40],dtype=np.uint8)
render(0,0,.064,[210,680],-.32)
render(430,1.2,.056,[238,682],0)
render(860,2.8,.204,[222,2115],.22)
Image.fromarray(out).save(root/"greeting.png")
