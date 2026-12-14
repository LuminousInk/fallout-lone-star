"""Blender post-pass on reduced meshes. Fit lens rims to the head surface."""
import bpy, math, sys
from pathlib import Path
root=Path.cwd()
out=root/'Concepts/Roundhouse/CastReview/Meshes'
specs={'vaultmesh':(.86,[(201,236,24,.72),(251,236,24,.72)]),'devilmesh':(.804,[(232,205,24,1)]),'oracle':(.704,[(230,193,12,1),(244,161,12,1),(282,177,12,1)])}
for name in sys.argv[sys.argv.index('--')+1:]:
    level,lenses=specs[name]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    path=out/(name+'.glb')
    bpy.ops.import_scene.gltf(filepath=str(path))
    obj=next(x for x in bpy.context.scene.objects if x.type=='MESH' and x.name==name)
    if len([x for x in bpy.context.scene.objects if x.type=='MESH'])!=1:raise ValueError('Rebuild base first')
    bpy.context.view_layer.objects.active=obj
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    lo,hi=[f(p.co.z for p in obj.data.vertices) for f in (min,max)]
    h=hi-lo
    unit=h*.31/480
    cen=(min(p.co.x for p in obj.data.vertices)+max(p.co.x for p in obj.data.vertices))/2
    def surface(label,col,metal,rough,glow):
        m=bpy.data.materials.new(label)
        m.use_nodes=True
        node=m.node_tree.nodes.get('Principled BSDF')
        for key,val in [('Base Color',(*col,1)),('Metallic',metal),('Roughness',rough),('Emission Color',(*col,1)),('Emission Strength',glow)]:
            node.inputs[key].default_value=val
        return m
    mats=[surface('Oxide',(.042,.032,.036),.6,.39,0),surface('Brass',(.44,.225,.084),.78,.26,0),surface('Glass',(.025,.013,.017) if name=='vaultmesh' else (.39,.008,.002) if name=='devilmesh' else (.24,.58,.014),.16,.15,0 if name=='vaultmesh' else 1.0)]
    verts,faces,slots=[],[],[]
    for px,py,r,aspect in lenses:
        x=cen+(px-240)*unit
        z=lo+h*(level+.071)+(240-py)*unit
        hit,pos,_,_=obj.ray_cast((x,-2*h,z),(0,1,0))
        assert hit
        rings=[(.03,-.5,0),(.87,-.5,0),(1,.12,0),(.97,.37,1),(.8,.47,1),(.74,.35,0),(.68,.37,0),(.52,.54,2),(.28,.63,2),(.03,.65,2)]
        if name=='vaultmesh':rings=[(a,b,2 if i>4 else c) for i,(a,b,c) in enumerate(rings)]
        if name=='vaultmesh':pos.y-=.004*h
        n=20
        start=len(verts)
        for i,(radius,d,slot) in enumerate(rings):
            for j in range(n):
                theta=j*2*math.pi/n
                verts.append((x+math.cos(theta)*radius*r*unit,pos.y-d*r*unit,z+math.sin(theta)*radius*r*unit*aspect))
                if i:
                    a=start+(i-1)*n+j
                    b=start+(i-1)*n+(j+1)%n
                    faces.append((a,b,b+n,a+n))
                    slots.append(slot)
        faces.extend([tuple(range(start+n-1,start-1,-1)),tuple(range(len(verts)-n,len(verts)))])
        slots.extend([0,2])
    mesh=bpy.data.meshes.new('Optics')
    mesh.from_pydata(verts,[],faces)
    for m in mats:mesh.materials.append(m)
    for p,slot in zip(mesh.polygons,slots):
        p.material_index=slot
        p.use_smooth=True
    trim=bpy.data.objects.new('Optics',mesh)
    bpy.context.collection.objects.link(trim)
    obj.select_set(True)
    trim.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(path),export_format='GLB',use_selection=True,export_animations=False)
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
