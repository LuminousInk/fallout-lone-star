"""Pack centered positions and per-triangle colors for the streamed wagon skins."""
import base64, json, struct
from pathlib import Path

def unpack_glb(path):
    raw=path.read_bytes()
    size=struct.unpack_from('<I',raw,12)[0]
    gltf=json.loads(raw[20:20+size])
    data=raw[28+size:]
    def read(i):
        a=gltf['accessors'][i]
        view=gltf['bufferViews'][a['bufferView']]
        offset=view.get('byteOffset',0)+a.get('byteOffset',0)
        fmt=struct.Struct('<'+{'SCALAR':'1','VEC3':'3','VEC4':'4'}[a['type']]+{5126:'f',5125:'I',5123:'H',5121:'B'}[a['componentType']])
        return [fmt.unpack_from(data,offset+j*view.get('byteStride',fmt.size)) for j in range(a['count'])]
    vertices={}
    faces=[]
    for prim in gltf['meshes'][0]['primitives']:
        pts=read(prim['attributes']['POSITION'])
        colors=read(prim['attributes']['COLOR_0'])
        indices=[j[0] for j in read(prim['indices'])]
        for n in range(0,len(indices),3):
            ids=indices[n:n+3]
            tri=[vertices.setdefault(tuple(round(x*512) for x in pts[j]),len(vertices)) for j in ids]
            if len(set(tri))<3: continue
            color=[round(255*min(1,max(0,sum(colors[j][axis] for j in ids)/3))**(1/2.2)) for axis in range(3)]
            faces.append(tri+color)
    assert 0<len(faces)<20000
    out=bytearray(struct.pack('<HH',len(vertices),len(faces)))
    for v in vertices: out+=struct.pack('<hhh',*v)
    for face in faces: out+=struct.pack('<HHHBBB',*face)
    return list(vertices),faces,base64.b64encode(out).decode()

if __name__=='__main__':
    dest=Path('cab/Wagons')
    dest.mkdir(exist_ok=True)
    preview={}
    for p in sorted(Path('yard/freight').glob('*.glb')):
        pts,faces,text=unpack_glb(p)
        print(p.stem,len(pts),len(faces),len(text))
        assert len(text)<190000
        (dest/(p.stem+'.luau')).write_bytes(('return "'+text+'"\n').encode())
        preview[p.stem]=[pts,faces]
    assert len(preview)==6
    # Keep the wheel and coupler colors, vary the livery on the painted surfaces.
    for model,name,color in [('box','oxide',(92,119,107)),('box','cream',(191,175,130)),
                             ('tank','silver',(175,176,163)),('tank','tar',(82,85,83))]:
        pts,faces=preview[model]
        shaded=[]
        data=bytearray(struct.pack('<HH',len(pts),len(faces)))
        for v in pts: data+=struct.pack('<hhh',*v)
        for face in faces:
            a,b,c,r,g,blue=face
            if r-blue>50:
                exposure=(g/86 if model=='box' else g/166)
                r,g,blue=[round(t*exposure) for t in color]
            shaded.append([a,b,c,r,g,blue])
            data+=struct.pack('<HHHBBB',*shaded[-1])
        preview[name]=[pts,shaded]
        (dest/(name+'.luau')).write_bytes(('return "'+base64.b64encode(data).decode()+'"\n').encode())
    Path('build/wagons.json').write_text(json.dumps(preview))
