"""Bake the five local Tripo GLBs as reduced vertex-coloured NPCs. Run from rebuild.
Install numpy and Pillow into the active Python environment.
Install meshoptimizer with npm install --prefix build/tripo-py meshoptimizer.
The original numbered GLB files must exist in ../Tripo."""
from pathlib import Path
import io, struct, json, base64
import numpy as np
from PIL import Image
from portraits import reduce,sculpt
import subprocess

def load(p,full=False):
    raw=p.read_bytes()
    length=struct.unpack_from('<I',raw,12)[0]
    j=json.loads(raw[20:20+length])
    data=subprocess.check_output(['node','-e',"""
const m=require('./build/tripo-py/node_modules/meshoptimizer/meshopt_decoder.cjs');
const raw=require('fs').readFileSync(process.argv[1]),len=raw.readUInt32LE(12)
const views=JSON.parse(raw.subarray(20,20+len)).bufferViews
m.ready.then(()=>{for(const v of views.slice(1)){
const ext=v.extensions.EXT_meshopt_compression, b=Buffer.alloc(v.byteLength),start=len+28+ext.byteOffset
m.decodeGltfBuffer(b,ext.count,ext.byteStride,raw.subarray(start,start+ext.byteLength),ext.mode,ext.filter)
process.stdout.write(b)
}})
""",str(p)])
    def view(i):
        v=j['bufferViews'][i]
        if v["buffer"]==1: return data[v["byteOffset"]:v["byteOffset"]+v["byteLength"]]
        start=28+length+v.get('byteOffset',0)
        return raw[start:start+v['byteLength']]
    def array(i):
        a=j['accessors'][i]
        return np.frombuffer(view(a['bufferView']),dtype={5120:'i1',5126:'<f4',5123:'<u2',5125:'<u4'}[a['componentType']],offset=a.get('byteOffset',0)).reshape(a['count'],-1)
    prim=j['meshes'][0]['primitives'][0]
    xyz=array(prim['attributes']['POSITION'])
    uv=array(prim['attributes']['TEXCOORD_0'])
    faces=array(prim['indices']).reshape(-1,3)
    if full:
        n=array(prim['attributes']['NORMAL'])[:,:3].astype(float)
        n/=np.maximum(1e-9,np.linalg.norm(n,axis=1,keepdims=True))
        return xyz,uv,faces,n,view(j['images'][0]['bufferView'])
    tex=np.asarray(Image.open(io.BytesIO(view(j['images'][0]['bufferView']))).convert('RGB'))
    px=np.clip((uv*tex.shape[1::-1]).astype(int),0,np.array(tex.shape[1::-1])-1)
    return xyz,tex[px[:,1],px[:,0]],faces


if __name__ == "__main__":
    import argparse
    from kit_glove import rebuild
    parser=argparse.ArgumentParser()
    parser.add_argument("--only",type=int,choices=range(5))
    parser.add_argument("--review",type=Path,help="Export unencoded vertex and triangle data for offline pose review")
    args=parser.parse_args()
    if args.review and args.only is None:
        parser.error("--review requires --only")
    for i in range(5) if args.only is None else [args.only]:
        path=next(Path('../Tripo').glob(f'{i}-*.glb'))
        verts,c,t=load(path)
        v,f,col=sculpt(*reduce(verts,c,t,i),i,cinematic=i==3)
        if i==3:
            # The source baked a light across the front plate. Keep the
            # mottled relief while returning the leather to mid-tones.
            x,y,z=v.T
            def ramp(a,b,val):
                mix=np.clip((val-a)/(b-a),0,1)
                return mix*mix*(3-2*mix)
            chest=ramp(.57,.64,y)*(1-ramp(.775,.805,y))*(1-ramp(.085,.118,np.abs(z)))*ramp(.004,.044,x)
            neck=ramp(.761,.798,y)*(1-ramp(.837,.861,y))*(1-ramp(.045,.068,np.abs(z)))
            leather=(.39+.68*col.mean(axis=1)/255)[:,None]*[128,83,52]
            cloth=(.74+.38*col.mean(axis=1)/255)[:,None]*[62,68,76]
            tint=col+(leather-col)*chest[:,None]
            col=np.clip(tint+(cloth-tint)*neck[:,None],0,255).astype(np.uint8)
            v,f,col,start=rebuild(v,f,col,paired=True)
            count=(len(v)-start)//2
            assert np.allclose(v[start:start+count]*[1,1,-1],v[start+count:])
            ids,rev=np.unique(f,return_inverse=True)
            v,col,f=v[ids],col[ids],rev.reshape(-1,3)
        # Transform +X front to Roblox -Z. Feet on origin, normalized height.
        v=v[:,[2,1,0]]*[1,1,-1]
        v[:,1]-=v[:,1].min()
        v/=v[:,1].max()
        packed=np.column_stack([np.ascontiguousarray(np.rint(v*32000),dtype='<i2').view(np.uint8),col])
        quantized=np.rint(v*32000).astype(np.int64)
        a,b,d=quantized[f].transpose(1,0,2)
        f=f[np.any(np.cross(b-a,d-a)!=0,axis=1)]
        assert f.min()>=0 and f.max()<len(v) and len(f)<15000
        stream=struct.pack('<HH',len(v),len(f))+packed.tobytes()+f.astype('<u2').tobytes()
        if args.review:
            args.review.write_bytes(stream)
            print(path,len(v),len(f),"triangles")
            continue
        b64=base64.b64encode(stream).decode()
        print(path,len(v),len(f),len(b64))
        Path(f'cab/TripoData{i}.luau').write_text(f'-- {path.name}\nreturn "{b64}"\n',newline="\n")
