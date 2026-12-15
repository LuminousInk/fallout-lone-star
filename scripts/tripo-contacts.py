"""Bake the five local Tripo GLBs as reduced vertex-coloured NPCs. Run from rebuild.
Install numpy, Pillow and fast-simplification into the active Python environment.
Install the Node decoder using npm install --prefix build/tripo-py meshoptimizer.
The original numbered GLB files must exist in ../Tripo."""
from pathlib import Path
import io, struct, json, base64
import numpy as np
from PIL import Image
import fast_simplification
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
    for i in range(5):
        path=next(Path('../Tripo').glob(f'{i}-*.glb'))
        verts,c,t=load(path)
        xyz,idx,rev=np.unique(verts,axis=0,return_index=True,return_inverse=True)
        t=rev.flatten()[t].astype(np.int32)
        v,f=fast_simplification.simplify(xyz,t,target_count=5600)
        # Sample the original atlas at the closest surviving source vertex.
        # Pick from the original seam-welded points to avoid sampling blank atlas space.
        col=np.empty((len(v),3),np.uint8)
        for j in range(0,len(v),48):
            d=v[j:j+48].astype(np.float32)[:,None,:]-xyz[None,:,:]
            nearest=np.argmin(np.einsum('ijk,ijk->ij',d,d),axis=1)
            col[j:j+48]=c[idx[nearest]]
        # Transform +X front to Roblox -Z. Feet on origin, normalized height.
        v=v[:,[2,1,0]]*[1,1,-1]
        v[:,1]-=v[:,1].min()
        v/=v[:,1].max()
        packed=np.column_stack([np.ascontiguousarray(np.rint(v*32000),dtype='<i2').view(np.uint8),col])
        assert f.min()>=0 and f.max()<len(v) and len(f)<15000
        stream=struct.pack('<HH',len(v),len(f))+packed.tobytes()+f.astype('<u2').tobytes()
        b64=base64.b64encode(stream).decode()
        print(path,len(v),len(f),len(b64))
        Path(f'cab/TripoData{i}.luau').write_text(f'-- {path.name}\nreturn "{b64}"\n',newline="\n")
