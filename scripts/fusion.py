import bpy, struct, base64
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=bpy.path.abspath('build/engine-original.glb'))
obj=next(o for o in bpy.context.scene.objects if o.type=='MESH')
bpy.context.view_layer.objects.active=obj
mod=obj.modifiers.new('Rail','DECIMATE')
mod.ratio=19500/len(obj.data.polygons)
bpy.ops.object.modifier_apply(modifier=mod.name)
bpy.ops.export_scene.gltf(filepath='build/Fusion.glb',export_format='GLB')
pts=[obj.matrix_world@v.co for v in obj.data.vertices]

lo=Vector(map(min,zip(*pts)))
hi=Vector(map(max,zip(*pts)))
scale=96/(hi.y-lo.y)
faces=[tuple(f.vertices) for f in obj.data.polygons]
assert len(faces)<20000 and all(len(f)==3 for f in faces)
data=bytearray(struct.pack('<HH',len(pts),len(faces)))
for v in pts:
    x,y,z=(v-(hi+lo)/2)*scale
    data+=struct.pack('<hhh',round(x*512),round(z*512),round(-y*512))
for f in faces:
    data+=struct.pack('<HHH',*f)
encoded=base64.b64encode(data).decode()
for i,chunk in enumerate((encoded[:120000],encoded[120000:])):
    with open(f'cab/Fusion{i}.luau','w') as out:
        out.write('return "'+chunk+'"\n')
print(len(pts),len(faces), (hi-lo)*scale)
