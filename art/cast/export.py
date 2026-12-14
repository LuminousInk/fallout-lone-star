"""Run from project root using Blender background mode. Outputs a .blend, GLB and Luau for each actor."""
from pathlib import Path
import sys
sys.path.insert(0,str(Path(__file__).resolve().parent))
from tailoring import *

styles={
'Envoy5':(True,'f5debb','ce4522','e6a582','8a2716',(.75,.10,.15),.22),
'Envoy2':(False,'3a5365','d49845','c28262','a99c87',(.77,.17,.06),.75,.61),
'Envoy3':(True,'303044','b7342f','b77751','281e1b',(.47,.28,.25),.28),
'Envoy1':(True,'366a58','f78134','995536','201a1b',(.33,.51,.16),.76),
'Envoy6':(False,'946139','a3371f','c47d56','3b2522',(.64,.14,.22),.53,.16),
'Envoy7':(True,'28333b','b07e43','a5775a','877163',(.66,.15,.19),.14),
'Medic':(True,'d8d1ae','b62121','b9704e','3a2321',(.51,.18,.31),.23),
'Driver':(True,'855037','31989e','c57955','292021',(.6,.21,.19),.57),
'Engineer':(True,'2e7c74','ed9729','e3a475','8a402a',(.68,.08,.24),.47),
'Mercenary':(False,'454c55','a44631','935637','261e21',(.2,.7,.1),.91,.12),
'Trader':(False,'7b3432','53b09c','c48866','bfb39a',(.6,.16,.24),.17,.64),
'Worker':(False,'bb6028','ffc451','bc754b','4e301d',(.45,.25,.3),.53),
'Grower':(True,'4c7457','df854e','804730','2b2225',(.13,.78,.09),.61,.08),
'Joiner':(False,'8a4540','e0af68','d8a07b','b9a696',(.69,.14,.17),.51,.78),
'Weaver':(True,'584460','d1af78','bc7856','443030',(.19,.15,.66),.25,.46),
'Surveyor':(False,'365b62','af5037','774028','372923',(.16,.75,.09),.38,.21),
'Courier':(True,'485b75','bb8241','e7a87d','783426',(.68,.07,.25),.46,.07),
'Mason':(False,'81745d','643729','bc764d','2d2621',(.28,.21,.51),.87,.12),
'Saddler':(True,'794630','70aca0','b7774f','48362b',(.47,.24,.29),.55,.32),
'Scout':(False,'697651','b04429','d19260','3a2922',(.66,.06,.28),.43),
'Officer':(False,'394d59','d09a4b','905339','46332d',(.19,.75,.06),.81,.33)
}

def export(s,save):
    o=s.object(s.role);mesh=o.data
    # Orient closed clothing pieces and triangulate concave panels consistently.
    bm=bmesh.new();bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
    bmesh.ops.triangulate(bm,faces=list(bm.faces))
    bm.to_mesh(mesh);bm.free();mesh.update()
    budget={'Envoy2':11800,'Envoy5':17500,'Envoy3':9900,'Envoy1':9400,'Envoy7':13700}.get(s.role,8200)
    if len(mesh.polygons)>budget:
        bpy.context.view_layer.objects.active=o
        dec=o.modifiers.new("Triangle budget","DECIMATE")
        dec.ratio=budget/len(mesh.polygons)
        dec.use_collapse_triangulate=True
        bpy.ops.object.modifier_apply(modifier=dec.name)
        mesh=o.data
    # Collapsing small fittings can leave a pair of coincident triangles.
    # Clean the final topology once, before both the actual payload and GLB.
    if mesh.validate():
        mesh.update()
    assert not mesh.validate(verbose=True), s.role
    points=np.array([v.co[:] for v in mesh.vertices])
    center=(points.max(axis=0)+points.min(axis=0))/2
    def rob(b):
        return (-b[0],b[2],b[1])
    def blender(p):return np.array((p[0],-p[2],p[1]))
    bones=list(s.pivots)
    bdata=bytearray(struct.pack('<HHBB',len(points),len(mesh.polygons),len(s.pal),len(bones)))
    for val in s.pal:bdata+=bytes.fromhex(val)
    for name,(parent,p) in s.pivots.items():
        data=name.encode('ascii')
        bdata+=struct.pack('<BBfff',len(data),bones.index(parent)+1 if parent else 0,*rob(blender(p)))+data
    # Bake a coarse contact shadow into vertex colours. Normals and actual sunlight
    # are still evaluated live as the skin deforms.
    bvh=BVHTree.FromPolygons(points,[f.vertices[:] for f in mesh.polygons],all_triangles=True)
    rays=[Vector((sin(i*2.4)*math.sqrt(1-h*h),cos(i*2.4)*math.sqrt(1-h*h),h)) for i in range(22) for h in [(i+.5)/11-1]]
    occlusion=[]
    for p,vertex in zip(points,mesh.vertices):
        n=vertex.normal; weight=0;shadow=0
        start=vertex.co+n*.006
        for direction in rays:
            cosine=n.dot(direction)
            if cosine<.05:continue
            weight+=cosine
            t=bvh.ray_cast(start,direction,.32)[3]
            if t:shadow+=cosine*(1-t/.32)
        shade=round(15-9.5*shadow/max(.01,weight))
        occlusion.append(shade)
        influences=sorted(((g.weight,g.group) for g in vertex.groups if g.weight>.0001),reverse=True)
        if not influences:influences=[(1,0)]
        a,i=influences[0];b,j=influences[1] if len(influences)>1 else (0,i)
        bdata+=struct.pack('<hhhBBBB',*(round(x*4096) for x in rob(p)),i,j,round(255*a/(a+b)),shade)
    for face in mesh.polygons:
        bdata+=struct.pack('<HHHB',*face.vertices,face.material_index)
    assert len(points)<60000 and len(mesh.polygons)<20000, (len(points),len(mesh.polygons))
    path=ROOT/'build'/('Mesh'+s.role+'.bin')
    path.write_bytes(bdata)
    print(s.role,len(points),'verts',len(mesh.polygons),'triangles',len(bones),'bones',flush=True)
    if save:
        data=bpy.data.armatures.new(s.role+' Skeleton')
        rig=bpy.data.objects.new(data.name,data);bpy.context.collection.objects.link(rig)
        bpy.context.view_layer.objects.active=rig
        bpy.ops.object.mode_set(mode='EDIT')
        for name,(parent,p) in s.pivots.items():
            bone=data.edit_bones.new(name)
            bone.head=blender(p)
            bone.tail=bone.head+Vector((0,0,.107 if name in ('Head','Lids','Jaw','Chest','Hips') else -.188))
            if parent:bone.parent=data.edit_bones[parent]
        bpy.ops.object.mode_set(mode='OBJECT')
        mod=o.modifiers.new("Articulation","ARMATURE");mod.object=rig;o.parent=rig
        bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'build'/(s.role+'.blend')),compress=True)
        bpy.ops.export_scene.gltf(filepath=str(ROOT/'build'/(s.role+'.glb')),export_format='GLB',export_yup=True,export_animations=False)
    subprocess.run(['node',str(ROOT/'art/cast/encode.cjs'),str(path)],check=True)

requested=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else list(styles)
for role in requested:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s=Skin(role,*styles[role])
    if role=="Envoy7":winona(s)
    facial(s)
    utility(s)
    if role=='Envoy5':keeper(s)
    else:uniform(s)
    if role=="Envoy7":gambler(s)
    if role in residents:workwear(s)
    export(s,True)
