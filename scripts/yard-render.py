"""Render the baked review geometry, using the same terrain sampler as the place."""
import bpy, json, math, os
from mathutils import Vector,Matrix
from math import sin,cos,pi
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
site=os.getenv('SITE','yard')
online=os.getenv('SHOTS','').split(',')[0] in ('Turntable','Online','YardDusk','LookoutDusk','CrossingDusk')
info=json.load(open('build/'+('online' if online else site)+'.json'))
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
if site=='yard':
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
 fleet=json.load(open('build/wagons.json'))
 templates={}
 for name, (points,faces) in fleet.items():
  obj=mesh(name,[(x/512,-z/512,y/512) for x,y,z in points],[f[:3] for f in faces],(.3,.3,.3))
  mats={}
  for poly,f in zip(obj.data.polygons,faces):
   rgb=tuple(v/255 for v in f[3:])
   if rgb not in mats:
    mats[rgb]=len(obj.data.materials)
    obj.data.materials.append(material(rgb))
   poly.material_index=mats[rgb]
  templates[name]=obj.data
  bpy.data.objects.remove(obj,do_unlink=True)
 for name,cf in info['wagons']:
  obj=bpy.data.objects.new(name,templates[name])
  scene.collection.objects.link(obj)
  obj.matrix_world=(basis@Matrix((cf[3:6],cf[6:9],cf[9:12]))@basis.transposed()).to_4x4()
  obj.location=basis@Vector(cf[:3])
groups={}
def expand_trusses(parts):
 for part in parts:
  cf,size,col,cylinder,name=part[:5]
  if name!='Access truss':
   yield part
   continue
  for x in (-.84,.84):
   m=cf.copy();m[0]+=x
   yield m,[.32,size[1],.4],col,False,name
  for i in range(0,int(size[1])+1,2):
   m=cf.copy();m[1]+=i-size[1]/2
   yield m,[1.8,.23,.3],col,False,name
for cf,size,col,cylinder,name,*legend in expand_trusses(info['parts']):
 if cylinder=='ball':
  bpy.ops.mesh.primitive_uv_sphere_add(segments=48,ring_count=24,location=(cf[0],-cf[2],cf[1]))
  obj=bpy.context.object
  obj.scale=(size[0]/2,size[2]/2,size[1]/2)
  obj.data.materials.append(material(tuple(col)))
  bpy.ops.object.shade_smooth()
  continue
 if legend and legend[0]:
  bpy.ops.object.text_add(location=(cf[0],-cf[2]+.2,cf[1]),rotation=(pi/2,0,pi))
  lettering=bpy.context.object
  lettering.data.body=legend[0]
  lettering.data.align_x=lettering.data.align_y='CENTER'
  lettering.data.size=4.2
  lettering.data.materials.append(material((.97,.88,.65)))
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
 if online and (c[0]>.99 and .71<c[1]<.76):
  node=ob.data.materials[0].node_tree.nodes.get('Principled BSDF')
  node.inputs['Emission Color'].default_value=tuple(x**2.2 for x in c)+(1,)
  node.inputs['Emission Strength'].default_value=4.0
 bevel=ob.modifiers.new('Edge catch','BEVEL')
 bevel.width=.13;bevel.segments=2;bevel.harden_normals=True;bevel.use_clamp_overlap=True
rows=info['terrain'];N=len(rows[0])
v=[(-960+i*8,1008-j*8,y) for j,row in enumerate(rows) for i,y in enumerate(row)]
radius=info.get('radius',420)
if site!='yard':v=[(-radius+i*5,radius-j*5,y) for j,row in enumerate(rows) for i,y in enumerate(row)]
f=[(a,a+N,a+N+1,a+1) for a in range(len(v)-N) if a%N<N-1]
floor=mesh('Strawn',v,f,(.66,.62,.54))
if 'colors' in info:
 floor.data.materials.append(material((.32,.29,.25)))
 floor.data.materials.append(material((.18,.15,.13)))
 earth=floor.data.materials[0]
 nodes=earth.node_tree.nodes
 links=earth.node_tree.links
 tex=nodes.new('ShaderNodeTexNoise')
 tex.inputs['Scale'].default_value=.22
 tex.inputs['Detail'].default_value=7
 ramp=nodes.new('ShaderNodeValToRGB')
 ramp.color_ramp.elements[0].color=(.10,.06,.035,1)
 ramp.color_ramp.elements[1].color=(.61,.40,.21,1)
 links.new(nodes.new('ShaderNodeTexCoord').outputs['Object'],tex.inputs['Vector'])
 links.new(tex.outputs['Fac'],ramp.inputs[0])
 links.new(ramp.outputs[0],nodes.get('Principled BSDF').inputs['Base Color'])
 bump=nodes.new('ShaderNodeBump')
 bump.inputs['Strength'].default_value=.38
 bump.inputs['Distance'].default_value=.32
 links.new(tex.outputs['Fac'],bump.inputs['Height'])
 links.new(bump.outputs['Normal'],nodes.get('Principled BSDF').inputs['Normal'])
 # Interpolate the sampled surface masks between survey points.
 attr=floor.data.attributes.new('paving','FLOAT','POINT')
 attr.data.foreach_set('value',[min(1,float(i)) for row in info['colors'] for i in row])
 mask=nodes.new('ShaderNodeAttribute')
 mask.attribute_name='paving'
 edge=nodes.new('ShaderNodeValToRGB')
 edge.color_ramp.elements[0].position=.05
 edge.color_ramp.elements[1].position=.85
 links.new(mask.outputs['Fac'],edge.inputs[0])
 mix=nodes.new('ShaderNodeMixRGB')
 links.new(edge.outputs[0],mix.inputs[0])
 links.new(ramp.outputs[0],mix.inputs[1])
 mix.inputs[2].default_value=(.073,.062,.052,1)
 links.new(mix.outputs[0],nodes.get('Principled BSDF').inputs['Base Color'])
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
shots={'Freight':((304,-276,93),(138,-132,12),232),'Junction':((173,-1080,766),(0,-27,9),918),'Switchyard':((173,-1080,766),(0,-27,9),918),'TrackPlan':((0,-38,1150),(0,-37,0),1060),'Mainline':((72,-1070,803),(0,-36,8),1030),'Watch':((-345,-220,146),(-150,-14,26),325),'Fusion':((122,-88,62),(11,86,15),172),'Inside':((-14,102,1200),(-14,103,0),596),'Boneyard':((115,-1060,725),(0,29,8),796),'Plan':((0,-.1,1200),(0,0,0),915),'No6':((104,-243,107),(11,105,12),251)}
if site!='yard':
 sun.location=(-310,-165,300) if site=="CrackingUnit" else (240,340,295)
 sun.rotation_euler=(-sun.location).to_track_quat('-Z','Y').to_euler()
 sun.data.color=(1,.79,.55)
 sun.data.energy=5
 scene.world.color=(.42,.52,.66)
 scene.world.use_nodes=True
 sky=scene.world.node_tree.nodes.get('Background')
 sky.inputs[0].default_value=(.5,.62,.8,1)
 sky.inputs[1].default_value=.72
 scene.render.resolution_y=int(scene.render.resolution_x*.62)
 cam.data.type='PERSP'
 cam.data.lens=52
 shots['Flyover']=((167,470,184),(-12,0,16),406)
 shots['CrackingUnit']=((-95,-211,100),(0,0,39),115)
 shots.update({
 'SanSaba':((133,-126,39),(-3,7,16),262),
 'Webb':((52,163,36),(-4,0,15),270),
 'Phantom':((93,-255,55),(0,0,26),280),
 'Wattz':((-163,-210,62),(0,10,20),320),
 'Ordo':((-241,178,101),(0,-22,24),301),
 'Sinkhole':((-100,279,77),(0,0,0),303),
 'Comanches':((201,-83,35),(89,89,12),303)})
 if site not in ('Flyover','CrackingUnit'):
  cam.data.lens=32
  sun.location=(255,-235,223)
  sun.rotation_euler=(-sun.location).to_track_quat('-Z','Y').to_euler()
if online:
 sun.location=(-320,425,120)
 sun.rotation_euler=(-sun.location).to_track_quat('-Z','Y').to_euler()
 sun.data.energy=1.8
 sun.data.color=(1,.44,.19)
 scene.world.use_nodes=True
 bg=scene.world.node_tree.nodes.get('Background')
 bg.inputs[0].default_value=(.18,.24,.45,1)
 bg.inputs[1].default_value=.56
 for pos in info['lights']:
  bpy.ops.object.light_add(type='POINT',location=pos)
  lamp=bpy.context.object.data
  lamp.energy=6300
  lamp.color=(1,.72,.44)
  lamp.shadow_soft_size=3
 cam.data.type='PERSP'
 cam.data.lens=43
 scene.render.resolution_y=int(scene.render.resolution_x*.58)
 shots['Turntable']=((129,-248,85),(16,72,19),270)
 shots['Online']=((83,-161,47),(13,85,19),280)
 shots['YardDusk']=((-190,-329,139),(13,50,14),400)
 shots['LookoutDusk']=((-248,-121,71),(-130,4,37),180)
 shots['CrossingDusk']=((202,-248,42),(50,-93,9),212)
 cam.data.lens=34
if os.getenv('SHOTS','').split(',')[0] in ('WestGate','TowerDeck','SouthGate','Apron'):
 cam.data.type='PERSP'
 cam.data.lens=27
 scene.render.resolution_y=int(scene.render.resolution_x*.58)
 sun.location=(-440,-140,205)
 sun.rotation_euler=(-sun.location).to_track_quat('-Z','Y').to_euler()
 sun.data.energy=5.4
 sun.data.color=(1,.80,.61)
 shots['WestGate']=((-306,-7,16),(-60,48,17),240)
 shots['TowerDeck']=((-140,-50,78),(25,70,12),280)
 shots['SouthGate']=((3,-286,18),(10,55,27),220)
 shots['Apron']=((-46,-17,11),(14,94,20),230)
if radius==800 and site!='yard':
 cam.data.type='ORTHO'
 scene.render.resolution_y=int(scene.render.resolution_x*.72)
 sun.location=(-390,-300,252)
 sun.rotation_euler=(-sun.location).to_track_quat('-Z','Y').to_euler()
 scene.view_settings.exposure=-.15
 shots[site]=((140,-1340,1050),(0,0,16),1190)
 if os.getenv('STREET'):
  cam.data.type='PERSP'
  cam.data.lens=35
  scene.render.resolution_y=int(scene.render.resolution_x*.56)
  shots['Phantom']=((9,-215,28),(0,100,27),200)
  shots['SanSaba']=((39,-150,18),(-86,-12,19),200)
  shots['Comanches']=((-197,-68,24),(-405,110,11),240)
for name in os.getenv("SHOTS","Boneyard").split(','):
 pos,target,span=shots[name]
 cam.location=pos
 cam.rotation_euler=(Vector(target)-Vector(pos)).to_track_quat('-Z','Y').to_euler()
 cam.data.ortho_scale=span
 scene.render.filepath=os.path.abspath('../'+name+os.getenv('SUFFIX','')+'.png')
 bpy.ops.render.render(write_still=True)
