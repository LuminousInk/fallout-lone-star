"""Blender source for the five original Dryline relics. Units are Roblox studs.
Run in Blender's background interpreter from the project root. Each connected
strip has shared normals, separate hard breaks and baked patina. No uploads."""
from pathlib import Path
from math import pi, tau, sin, cos, copysign
from random import Random
from struct import pack
from mathutils import Vector
import bpy
import bmesh

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "build"
OUT.mkdir(exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
V = Vector
Z, X, Y = V((0,0,1)), V((1,0,0)), V((0,1,0))
PAINTS = [
    ("Ember",   0xb74223,0xffb24a, .34,.17,.27,1.04,0,.12),
    ("Rattler", 0x216e68,0x8effc8, .38,.20,.85,1.74,-.041,.119),
    ("Sundog",  0x9b331c,0xff9723, .54,.21,.96,1.95,-.138,.113),
    ("Arcwell", 0x305786,0x70f2ff, .40,.20,.83,2.04,0,.139),
    ("Zenith",  0xd68d22,0xffdc7c, .60,.26,1.13,2.36,.027,.168)
]
ink,iron,steel,edge,brass,lit,bone,oxide,paint,lamp,dark,accent=range(12)
def rgb(n):
    return tuple((n>>j)&255 for j in (16,8,0))
def signed_pow(a,e):
    return copysign(abs(a)**e,a)
def point(p):
    p=V(p)
    verts.append((p.x,-p.z,p.y))
    return len(verts)-1
def face(ids,shade):
    faces.append(ids)
    colors.append(shade)
def bridge(a,b,shade,wrap=True):
    for i in range(0 if wrap else 1,len(a)):
        face((a[i-1],a[i],b[i],b[i-1]),shade)
def basis(axis):
    a=V(axis).normalized()
    u=Y.cross(a).normalized() if abs(a.y)<.98 else X
    return u,a.cross(u),a
def lathe(center,axis,profile,n=32,e=1,start=0,end=tau):
    # profiles run clockwise from outer wall to inset. Closed ends when r=0.
    u,v,a=basis(axis)
    loop=(end-start>=tau-.00001)
    last=None
    for depth,r,c in profile:
        if isinstance(r,tuple): rx,ry=r
        else: rx=ry=r
        ring=[]
        for j in range(n if loop else n+1):
            t=start+(end-start)*j/n
            p=V(center)+depth*a+rx*signed_pow(cos(t),e)*u+ry*signed_pow(sin(t),e)*v
            ring.append(point(p))
        if last: bridge(last,ring,c,loop)
        last=ring
def bezel(p,a,r,d,n=32,base=brass):
    lathe(p,a,[(0,.98*r,ink),(.25*d,r,iron),(.73*d,r,base),(.94*d,.952*r,lit),
               (d,.88*r,base),(.92*d,.856*r,oxide),(.65*d,.81*r,ink),(.6*d,.72*r,iron)],n)
def pin(p,a,r):
    lathe(p,a,[(0,r,ink),(.002,r,ink),(.005,.74*r,steel),(.006,.55*r,edge),(.006,.05*r,iron)],8)
def arc_ticks(p,a,r,n):
    u,v,w=basis(a)
    for j in range(n):
        t=tau*j/n
        k=1.5 if j%4==0 else 1
        q=V(p)+r*(u*cos(t)+v*sin(t))
        du=(-u*sin(t)+v*cos(t))*.0022*k
        dv=(u*cos(t)+v*sin(t))*.0045*k
        face(tuple(point(q+du*i+dv*l) for i,l in ((-1,-1),(1,-1),(1,1),(-1,1))),bone if k>1 else lit)
def ribbon(points,width,normal,c):
    last=None
    for j,p in enumerate(points):
        t=points[min(j+1,len(points)-1)]-points[max(0,j-1)]
        b=t.cross(normal).normalized()*width*.5
        pair=[point(p-b),point(p+b)]
        if last: bridge(last,pair,c,False)
        last=pair
def tube(path,r,c,n=7):
    last=None
    for j,p in enumerate(path):
        tangent=path[min(j+1,len(path)-1)]-path[max(j-1,0)]
        u,v,_=basis(tangent)
        ring=[point(p+r*(u*cos(tau*i/n)+v*sin(tau*i/n))) for i in range(n)]
        if last: bridge(last,ring,c)
        last=ring
def emblem(p,normal,size,k):
    p=V(p)
    # Five pierced metal badges, each built from a different compass rosette.
    u,v,a=basis(normal)
    bezel(p,normal,size,.022,32)
    lathe(p,a,[(.013,.81*size,ink),(.014,.65*size,dark),(.016,.06*size,paint)],32)
    rays=(8,6,12,4,5)[k-1]
    center=point(p+a*.023)
    for j in range(rays):
        t=tau*j/rays+pi/2
        pts=[]
        for off,mag in ((-.5,.28),(0,.75),(.5,.28)):
            ang=t+off*tau/rays
            pts.append(point(p+a*.019+size*mag*(u*cos(ang)+v*sin(ang))))
        face((center,pts[0],pts[1]),bone)
        face((center,pts[1],pts[2]),brass)
    pin(p+a*.022,a,.014)
def build(k,data):
    name,col,glow,w,h,reach,length,x,r=data
    rng=Random(834+k)
    rear=.28 if k==1 else .365
    front=-reach-.115
    a,b=.5*w+.035,h+.022
    # Hammered enamel shell with flared shoulders, shadow seams, and brass piping.
    z=front
    profile=[]
    def step(z,dx,dy,c):
        profile.append((z,(a+dx,b+dy),c))
    step(front-.009,-.042,-.035,ink)
    step(front+.02,0,0,steel)
    step(front+.05,.004,.005,iron)
    step(front+.06,.002,.003,lit)
    step(front+.08,0,0,brass)
    step(front+.087,-.005,-.006,oxide)
    for j in range(13):
        f=j/12
        bulge=.009*sin(f*pi)
        step(front+.092+(rear-front-.24)*f,bulge,bulge-.003,paint)
    step(rear-.14,.003,0,brass)
    step(rear-.125,.005,0,lit)
    step(rear-.117,.003,0,oxide)
    step(rear-.109,-.005,-.003,ink)
    step(rear-.102,0,.003,steel)
    step(rear-.048,.009,.008,iron)
    step(rear-.024,.007,.006,iron)
    step(rear-.012,.004,.003,steel)
    step(rear+.003,-.005,-.006,brass)
    step(rear+.008,-.010,-.011,lit)
    step(rear+.009,-.021,-.022,oxide)
    step(rear+.010,-.031,-.035,ink)
    # Cut away the interior for the separate light meter and animated sun wheel.
    lathe((0,0,0),Z,profile,40,.39)
    dial=V((x,-.008,rear+.02))
    bezel(dial,Z,r+.011,.025,48,steel if k==4 else brass)
    arc_ticks(dial+Z*.0258,Z,r+.002,36)
    for j in range(8):
        ang=j*pi/4+pi/8
        q=dial+V((cos(ang),sin(ang),0))*(r+.014)
        if abs(q.x)<a-.016 and q.y<h-.05:
            pin(q-Z*.01,Z,.009)
    for sign in (-1,1):
        normal=X*sign
        # Bowed enamel side panels. Different silhouette on every casting.
        baseZ=.5*(rear+front)-.022
        lengthZ=(rear-front)*.41
        center=V((sign*(a+.006),-.008,baseZ))
        prof=[]
        for depth,scale,c in ((-.014,1,ink),(.003,1,iron),(.008,.98,steel),(.013,.94,brass),
                              (.014,.89,lit),(.011,.85,oxide),(.009,.83,dark),(.011,.64,paint),
                              (.012,.42,paint),(.013,.04,paint)):
            prof.append((depth,(lengthZ*scale,b*.68*scale),c))
        lathe(center,normal,prof,36,[.68,.35,.53,.83,.30][k-1])
        # Discrete square enamel chips. Edges wear faster than the panel's centre.
        for _ in range(54):
            xx=rng.uniform(-.68,.68)
            yy=rng.uniform(-.7,.7)
            anchor=center+normal*.0136+Z*(xx*lengthZ)+Y*(yy*b*.68)
            side=rng.uniform(.001,.004)
            face(tuple(point(anchor+Y*side*dy+Z*side*dz) for dz,dy in ((-2,0),(0,1),(2,.3),(1,-.4))),rng.choice((dark,oxide,steel)))
        for j in range(2):
            pin(center+normal*.013+Z*((j*2-1)*lengthZ*.79),normal,.014)
        # The raised coin and curved pinstriping face the viewer in inspection.
        badge=center+normal*.016+Z*(lengthZ*.37)
        emblem(badge,normal,min(b*.46,lengthZ*.25),k)
        for j in range(k+1):
            tip=center+normal*.017-Z*(lengthZ*(.11+.082*j))
            ribbon([tip+Y*(.028*cos(u*pi))+Z*(.023*(u-.5)) for u in (0,.25,.5,.75,1)],.009,normal,lit if j==0 else bone)
        # Polished shoulder ridge. The highlight rolls around the edge with the camera.
        path=[]
        for j in range(21):
            f=j/20
            pos=front+.04+f*(rear-front-.11)
            path.append(V((sign*(a*.88+.012*sin(f*pi)),b*.815+.01*sin(f*pi),pos)))
        tube(path,.011 if k<4 else .015,brass,8)
        # Dark enamel and gilded top seam.
        for offset,c in ((.54,brass),(.60,dark)):
            path=[V((sign*a*offset,b+.005+.011*sin(pi*j/20),front+.08+(rear-front-.22)*j/20)) for j in range(21)]
            tube(path,.004,c,6)
        for j in range(10):
            zz=front+.1+(rear-front-.27)*j/9
            pin((sign*a*.42,b+.001+.009*sin(pi*j/9),zz),Y,.006)
    if k in (4,5):
        # Segmented raised panels on the broad faces, with rolled edges and
        # a narrow enamel reveal around the embossed seal.
        for sign in (-1,1):
            normal=X*sign
            if k==4:
                x,y,z,d,hy=.295,-.028,-.42,.333,.131
                x2,y2,z2,d2,hy2=.34,.055,.113,.211,.205
            else:
                x,y,z,d,hy=.418,-.018,-.532,.563,.208
                x2,y2,z2,d2,hy2=.384,.022,.26,.141,.259
            frame=V((sign*x,y,z))
            for q,az,ay,fill,back in ((frame,d,hy,bone if k==4 else iron,paint),
                    (V((sign*x2,y2,z2)),d2,hy2,bone if k==4 else paint,dark)):
                lathe(q,normal,[(-.017,(az,ay),ink),(.001,(az,ay),steel),(.009,(az*.96,ay*.94),lit),
                    (.015,(az*.93,ay*.88),back),(.017,(az*.91,ay*.83),brass),(.016,(az*.88,ay*.79),oxide),
                    (.018,(az*.85,ay*.76),fill),(.021,(az*.56,ay*.47),fill),(.021,(az*.03,ay*.03),fill)],24,.40)
                for j in (-1,1):
                    pin(q+normal*.022+Z*(j*az*.73),normal,.014)
            if k==4:
                for j in range(3):
                    path=[]
                    for l in range(17):
                        f=l/16
                        path.append(V((sign*(.366+.012*sin(pi*f)),.025+j*.04+.046*sin(pi*f),.236-.252*f)))
                    tube(path,.011,steel if j!=1 else brass,6)
            else:
                for j in range(3):
                    p=V((sign*.409,-.11+.12*j,.265))
                    ribbon([p+V((0,-.047,-.068)),p+V((0,.01,0)),p+V((0,.067,.068))],.035,normal,ink)
    if k==1:
        # Enameled lantern and knurled fluting.
        lathe((0,0,0),Z,[(-1.028,.119,ink),(-1.003,.15,steel),(-.95,.157,dark),
            (-.918,.158,brass),(-.903,.162,lit),(-.89,.164,oxide),(-.76,.172,bone),
            (-.73,.168,iron),(-.703,.195,brass),(-.69,.205,lit),(-.66,.21,oxide)],32)
        for j in range(16):
            t=tau*j/16
            v=V((cos(t),sin(t),0))
            tube([v*.165-Z*.89,v*.174-Z*.82,v*.17-Z*.733],.006,brass,5)
        bezel((-.205,0,-.544),-X,.096,.022)
        arc_ticks(V((-.228,0,-.544)),-X,.088,24)
    elif k==2:
        # Overlapping turquoise scales across the near flank.
        for j in range(5):
            z=-.66+j*.133
            lathe((-.287,.041,z),-X,[(-.02,(.125,.17),iron),(.005,(.131,.164),dark),
                (.02,(.121,.151),brass),(.027,(.109,.139),paint),(.03,(.088,.117),paint),
                (.034,(.026,.05),dark)],18,.68)
            pin((-.32,.071,z+.031),-X,.017)
        for i in range(6):
            bezel((0,-.03,-1.42+i*.073),Z,.189-.004*i,.027,24,paint)
    elif k==3:
        bezel((.138,-.008,rear+.045),Z,.119,.021)
        arc_ticks(V((.138,-.008,rear+.067)),Z,.107,24)
        for side in (-1,1):
            for j in range(4):
                bezel((side*.124,.022,-1.9+.108*j),Z,.147,.032,24,brass if j%2 else steel)
            for j in range(6):
                bezel((side*.188,.155,.309-.242*j),Z,.111,.034,20,iron)
        emblem((-.346,.012,-.69),-X,.115,k)
    elif k==4:
        # Twin sweeping helical arcs around the blue luminous field.
        for j in range(3):
            path=[]
            for i in range(84):
                f=i/83
                t=4*pi*f+tau*j/3
                r=.197+.055*sin(f*pi)
                path.append(V((cos(t)*r,sin(t)*r,-.997-.924*f)))
            tube(path,.017,lit if j==0 else steel,9)
        for sign in (-1,1):
            emblem((sign*.317,-.015,-.37),X*sign,.118,k)
    else:
        for sign in (-1,1):
            emblem((sign*.44,.012,-.343),sign*X,.163,k)
            for j in range(5):
                p=V((sign*.441,.005,-.59-.10*j))
                ribbon([p+V((0,.113,.041)),p,p+V((0,-.113,-.041))],.042,X*sign,paint)
        for j in range(5):
            bezel((0,0,-2.025+j*.137),Z,.269+.031*sin(pi*j/4),.046,30,brass if j%2 else steel)
    return [0x181b1d,0x495055,0x858f8e,0xe1d4b7,0xb57837,0xf7c674,0xe7d9ae,0x583324,
            col,glow,tuple(int(v*.55) for v in rgb(col)),0x754736]
def write(k,data):
    palette=build(k,data)
    palette=[rgb(c) if type(c)==int else c for c in palette]
    mesh=bpy.data.meshes.new(data[0])
    mesh.from_pydata(verts,[],faces)
    obj=bpy.data.objects.new(data[0],mesh)
    bpy.context.collection.objects.link(obj)
    obj.location=(k*1.3-3.9,0,0)
    for i,color in enumerate(palette):
        mat=bpy.data.materials.new(data[0]+' '+str(i))
        mat.diffuse_color=tuple((ch/255)**2.2 for ch in color)+(1,)
        mat.metallic=.66
        mat.roughness=.32
        mesh.materials.append(mat)
    for face,c in zip(mesh.polygons,colors):
        face.material_index=c
        face.use_smooth=True
    bm=bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.triangulate(bm,faces=list(bm.faces))
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()
    assert not mesh.validate()
    # Encode position, vertex wear and palette index. No runtime network calls.
    raw=bytearray(pack("<HHB",len(mesh.vertices),len(mesh.polygons),len(palette)))
    for item in palette: raw+=pack('BBB',*item)
    rng=Random(610+k)
    for v in mesh.vertices:
        x,z,y=v.co
        ao=max(6,min(15,round(12.2+10.4*y+rng.uniform(-1.62,1.62))))
        raw+=pack('<hhhB',round(x*8192),round(y*8192),round(-z*8192),ao)
    for f in mesh.polygons:
        raw+=pack('<HHHB',*f.vertices,f.material_index)
    (OUT/('Relic%d.bin'%k)).write_bytes(raw)
    print(data[0],len(mesh.vertices),len(mesh.polygons),len(raw))

for k,data in enumerate(PAINTS,1):
    verts,faces,colors=[],[],[]
    write(k,data)
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/"Dryline.blend"),compress=True)
