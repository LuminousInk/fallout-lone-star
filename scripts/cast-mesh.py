"""Reduce decoded GLBs for private Studio review. Run in Blender in background."""
import bpy,sys,math,os,json
from pathlib import Path
from mathutils import Vector
root=Path.cwd()
patches={'oracle':(241,179,54,64,471,282,.77,.78),'bikermesh':(284,215,64,57,516,206,.95,1.03),'sistermesh':(256,270,61,66,339,175,1.05,1.03)}
out=root/'Concepts/Roundhouse/CastReview/Meshes'
out.mkdir(exist_ok=True)
for name in sys.argv[sys.argv.index('--')+1:]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(root/'build'/(name+'.glb')))
    obj=next(x for x in bpy.context.scene.objects if x.type=='MESH')
    bpy.ops.object.select_all(action='DESELECT')
    obj.select_set(True)
    bpy.context.view_layer.objects.active=obj
    mat=obj.matrix_world.copy()
    obj.parent=None
    obj.matrix_world=mat
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    obj.rotation_mode='XYZ'
    obj.rotation_euler.z=-math.pi/2
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    lo,hi=[f(p.co.z for p in obj.data.vertices) for f in (min,max)]
    h=hi-lo
    cen=(min(p.co.x for p in obj.data.vertices)+max(p.co.x for p in obj.data.vertices))/2
    level={'oracle':.704,'bikermesh':.79,'vaultmesh':.86,'devilmesh':.804,'sistermesh':.848}[name]
    import bmesh
    bm=bmesh.new()
    bm.from_mesh(obj.data)
    bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.000012*h)
    bm.to_mesh(obj.data)
    bm.free()
    obj.data.update()
    def head(v):return (v.co.z-lo)/h>level and abs(v.co.x-cen)<.072*h and v.co.y<0
    def count():return sum(head(v) for v in obj.data.vertices)
    original=count()
    original_faces=len(obj.data.polygons)
    if original_faces>17500:
        group=obj.vertex_groups.new(name='Body')
        group.add([v.index for v in obj.data.vertices if not head(v)],1,'REPLACE')
        mod=obj.modifiers.new('Protect the head','DECIMATE')
        mod.ratio=18200/original_faces
        mod.vertex_group=group.name
        mod.vertex_group_factor=5
        mod.use_collapse_triangulate=True
        bpy.ops.object.modifier_apply(modifier=mod.name)
        obj.vertex_groups.clear()
    print('CHECK',name,original_faces,len(obj.data.polygons),original,count(),lo,h,cen)
    # Transfer a small frontal patch from the model sheet into the original UVs.
    # Coordinates are measured in the orthographic check render and input sheet.
    if name in patches:
        x0,y0,rx,ry,u0,v0,sx,sy=patches[name]
        mesh=obj.data
        uv=mesh.uv_layers.active
        sheet=mesh.uv_layers.new(name='Reference')
        mask=mesh.color_attributes.new(name='Feather',type='FLOAT_COLOR',domain='POINT')
        uv=mesh.uv_layers[0]
        mesh.uv_layers.active_index=0
        ref=out.parent/(name.replace('mesh','')+'-full.png')
        if name=='sistermesh': ref=next((root/'.codex-attachments').glob('d35d16e0-*/**/11373.jpg'))
        picture=bpy.data.images.load(str(ref))
        w,hh=picture.size
        projected=[]
        for v in mesh.vertices:
            dx=(v.co.x-cen)/h*480/.31+240-x0
            dy=(level+.071-(v.co.z-lo)/h)*480/.31+240-y0
            projected.append(((u0+dx*sx)/w,1-(v0+dy*sy)/hh))
            weight=min(1,max(0,(1-(dx/rx)**2-(dy/ry)**2)*2.6))
            weight*=max(0,min(1,.85-v.normal.y*2.5))
            if v.co.y>.01*h:weight=0
            mask.data[v.index].color=(weight,weight,weight,1)
        for loop in mesh.loops:sheet.data[loop.index].uv=projected[loop.vertex_index]
        material=obj.active_material
        tree=material.node_tree
        def node(t):return tree.nodes.new('ShaderNode'+t)
        def wire(a,b):tree.links.new(a,b)
        base=next(n for n in tree.nodes if n.type=='BSDF_PRINCIPLED')
        original_image=base.inputs['Base Color'].links[0].from_node
        tex=node('TexImage')
        tex.image=picture
        coords=node('UVMap')
        coords.uv_map=sheet.name
        wire(coords.outputs[0],tex.inputs[0])
        blend=node('MixRGB')
        attr=node('VertexColor')
        attr.layer_name=mask.name
        wire(attr.outputs[0],blend.inputs[0])
        wire(original_image.outputs[0],blend.inputs[1])
        wire(tex.outputs[0],blend.inputs[2])
        emit=node('Emission')
        wire(blend.outputs[0],emit.inputs[0])
        dest=next(n for n in tree.nodes if n.type=='OUTPUT_MATERIAL')
        wire(emit.outputs[0],dest.inputs[0])
        target=node('TexImage')
        target.image=bpy.data.images.new(name+'-albedo',2048,2048,alpha=False)
        tree.nodes.active=target
        scene=bpy.context.scene
        scene.render.engine='CYCLES'
        scene.cycles.samples=1
        bpy.ops.object.bake(type='EMIT',margin=6,uv_layer=uv.name)
        target.image.pack()
        wire(target.outputs[0],base.inputs['Base Color'])
        wire(base.outputs[0],dest.inputs[0])
        mesh.uv_layers.remove(sheet)
        mesh.color_attributes.remove(mask)
        for n in [tex,coords,blend,attr,emit]:tree.nodes.remove(n)
    obj.name=name
    bpy.ops.export_scene.gltf(filepath=str(out/(name+'.glb')),export_format='GLB',use_selection=True,export_animations=False)
    scene=bpy.context.scene
    scene.render.engine='CYCLES'
    scene.cycles.samples=3
    scene.cycles.use_denoising=True
    scene.render.resolution_x=480
    scene.render.resolution_y=480
    scene.render.resolution_percentage=100
    scene.world=bpy.data.worlds.new('Neutral')
    scene.world.use_nodes=True
    scene.world.node_tree.nodes['Background'].inputs[0].default_value=(.72,.74,.8,1)
    scene.view_settings.view_transform='Standard'
    bpy.ops.object.light_add(type='SUN',location=(1,-3,5))
    sun=bpy.context.object
    sun.rotation_euler=(.85,0,-.45)
    sun.data.energy=1.3
    bpy.ops.object.camera_add(location=(cen,-2*h,lo+h*(level+.071)))
    cam=bpy.context.object
    cam.rotation_euler=(math.pi/2,0,0)
    cam.data.type='ORTHO'
    cam.data.ortho_scale=h*.31
    scene.camera=cam
    scene.render.filepath=str(root/'build'/(name+'-face.png'))
    bpy.ops.render.render(write_still=True)
