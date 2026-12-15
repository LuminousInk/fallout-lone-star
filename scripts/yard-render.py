"""Render the baked review geometry, using the same terrain sampler as the place."""
import bpy, json, math, os
from mathutils import Vector,Matrix
from math import sin,cos,pi
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
info=json.load(open('build/yard.json'))
def material(col):
 m=bpy.data.materials.new(str(col))
 m.diffuse_color=tuple(c**2.2 for c in col)+(1,)
 m.use_nodes=True
 m.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value=m.diffuse_color
 return m
def mesh(name,pts,faces,col):
 data=bpy.data.meshes.new(name)
 data.from_pydata(pts,[],faces)
 data.materials.append(material(col))
 data.update()
 obj=bpy.data.objects.new(name,data)
 scene.collection.objects.link(obj)
 return obj
cf=info['engine']
basis=Matrix(((1,0,0),(0,0,-1),(0,1,0)))
rotation=basis@Matrix((cf[3:6],cf[6:9],cf[9:12]))@basis.transposed()
bpy.ops.import_scene.gltf(filepath=os.path.abspath('build/Fusion.glb'))
engine=next(o for o in scene.objects if o.type=='MESH')
points=[engine.matrix_world@v.co for v in engine.data.vertices]
mid=(Vector(map(min,zip(*points)))+Vector(map(max,zip(*points))))/2
scale=96/engine.dimensions.y
engine.matrix_world=Matrix.Identity(4)
for v,pt in zip(engine.data.vertices,points):
 v.co=rotation@((pt-mid)*scale)+basis@Vector(cf[:3])
engine.data.materials.clear()
engine.data.materials.append(material((.77,.39,.16)))
engine.data.update()
groups={}
for cf,size,col,cylinder,name in info['parts']:
 if os.getenv("CUT") and name in {"Roof","Monitor","Rooflight","Roof pitch","Clerestory","Glass","Flue","Flue crown"}:continue
 verts,faces=groups.setdefault(tuple(col),([],[]))
 center=Vector(cf[:3])
 mat=Matrix((cf[3:6],cf[6:9],cf[9:12]))
 X,Y,Z=[v*.5 for v in size]
 start=len(verts)
 n=64 if cylinder else 4
 for side in [-1,1]:
  for i in range(n):
   if cylinder: y,z=cos(2*pi*i/n)*Y,sin(2*pi*i/n)*Z
   else:y,z=[(Y,Z),(-Y,Z),(-Y,-Z),(Y,-Z)][i]
   x,y,z=mat@Vector((side*X,y,z))+center
   verts.append((x,-z,y))
 faces.extend([tuple(range(start+n-1,start-1,-1)),tuple(range(start+n,start+2*n))])
 for i in range(n):
  a=start+i;b=start+(i+1)%n
  faces.append((a,b,b+n,a+n))
for c,(v,f) in groups.items():
 ob=mesh('Yard',v,f,c)
 bevel=ob.modifiers.new('Edge catch','BEVEL')
 bevel.width=.13;bevel.segments=2;bevel.harden_normals=True;bevel.use_clamp_overlap=True
rows=info['terrain'];N=len(rows[0])
v=[(-960+i*8,1008-j*8,y) for j,row in enumerate(rows) for i,y in enumerate(row)]
f=[(a,a+N,a+N+1,a+1) for a in range(len(v)-N) if a%N<N-1]
floor=mesh('Strawn',v,f,(.66,.62,.54))
for p in floor.data.polygons:p.use_smooth=True
scene.world=bpy.data.worlds.new('Overcast')
scene.world.color=(.56,.64,.76)
bpy.ops.object.light_add(type='SUN',location=(-420,-320,590))
sun=bpy.context.object
sun.data.energy=3.4
sun.data.angle=.13
sun.rotation_euler=(-sun.location).to_track_quat('-Z','Y').to_euler()
scene.render.engine='CYCLES'
scene.cycles.samples=int(os.getenv("SAMPLES","6"))
scene.cycles.max_bounces=2
scene.cycles.use_denoising=True
scene.render.resolution_percentage=100
scene.render.resolution_x=int(os.getenv("W","1100"))
scene.render.resolution_y=round(scene.render.resolution_x*.725)
scene.view_settings.view_transform='AgX'
scene.view_settings.look='AgX - Medium High Contrast'
scene.view_settings.exposure=.32
bpy.ops.object.camera_add()
cam=bpy.context.object
scene.camera=cam
cam.data.type='ORTHO'
cam.data.clip_end=4000
shots={'Mainline':((72,-1070,803),(0,-36,8),1030),'Watch':((-345,-220,146),(-150,-14,26),325),'Fusion':((122,-88,62),(11,86,15),172),'Inside':((-14,102,1200),(-14,103,0),596),'Boneyard':((115,-1060,725),(0,29,8),796),'Plan':((0,-.1,1200),(0,0,0),915),'No6':((104,-243,107),(11,105,12),251)}
for name in os.getenv("SHOTS","Boneyard").split(','):
 pos,target,span=shots[name]
 cam.location=pos
 cam.rotation_euler=(Vector(target)-Vector(pos)).to_track_quat('-Z','Y').to_euler()
 cam.data.ortho_scale=span
 scene.render.filepath=os.path.abspath('../'+name+'.png')
 bpy.ops.render.render(write_still=True)
