import bpy,os, math
from mathutils import Vector
for suffix in ["","-compact"]:
 bpy.ops.wm.read_factory_settings(use_empty=True)
 bpy.ops.import_scene.gltf(filepath=os.path.abspath("../Kit-Rig-04"+suffix+".glb"))
 rig=next(o for o in bpy.data.objects if o.type=="ARMATURE")
 assert len(rig.data.bones)==19
 assert len(bpy.data.actions)==2
 for t in rig.animation_data.nla_tracks:t.mute=True
 rig.animation_data.action=next(a for a in bpy.data.actions if 'Greeting' in a.name)
 s=bpy.context.scene
 hand=rig.pose.bones["Hand.L"]
 # The glove faces -X in bind space, turned outward around the forearm.
 palm=Vector((-.928,0,-.34)).normalized()
 thumb=Vector((-.052,-.988,.14)).normalized()
 facing=[]
 for frame in range(69):
  s.frame_set(frame)
  d=hand.matrix.to_3x3() @ hand.bone.matrix_local.to_3x3().inverted()
  if 18<=frame<=47:
   facing.append(-(d@palm).y)
   assert (d@thumb).x<0, "thumb on wrong side"
 print("CHECK",suffix,len(rig.data.bones),min(facing),max(facing),flush=True)
 assert min(facing)>.75
