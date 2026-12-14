"""No. 6 pilot. Coordinate system in Roblox studs relative to the train.
Build using .tools/coach/Scripts/python.exe art/coach/pilot.py.
The GLB and the compressed Luau data use the same indexed triangles.
"""
from pathlib import Path
from math import sin, cos, pi, sqrt
import base64
import struct
import numpy as np
import trimesh
import manifold3d as md
import zstandard as zstd
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "build"
OUT.mkdir(exist_ok=True)
STEEL=(147,152,148)
MACHINE=(79,86,83)
TAR=(41,42,38)
ENAMEL=(246,226,185)
RUST=(126,65,39)
COPPER=(231,166,87)
ORANGE=(251,125,43)
GOLD=(255,217,141)
OXIDE=(100,56,36)
RUBBER=(28,31,29)
vertices, triangles, tints = [], [], []
def tone(col, k):
    return tuple(min(255,round(a*k)) for a in col)

def surface(point, us, vs, color, flip=False):
    # Independent lattices let crease lines split the normals exactly.
    start=len(vertices)
    m=len(us)
    for j,v in enumerate(vs):
        for i,u in enumerate(us):
            vertices.append(point(u,v))
            tints.append(color(u,v) if callable(color) else color)
            if not (i and j): continue
            d=start+j*m+i
            for face in [(d-m-1,d-m,d),(d-m-1,d,d-1)]:
                triangles.append(face[::-1] if flip else face)

def lathe(x,y,z, profile, n=24, c=STEEL):
    # Front view looks down -Z. From outer skirt to inner bore.
    for a,b in zip(profile,profile[1:]):
        r,t=a[0:2]; q,h=b[0:2]
        surface(lambda u,v:(x+cos(u)*(r+(q-r)*v),y+sin(u)*(r+(q-r)*v),z+t+(h-t)*v),
                np.linspace(0,2*pi,n+1),[0.,1.],a[2] if len(a)>2 else c)

def bolt(x,y,z,r,shade=STEEL,n=6):
    lathe(x,y,z,[(r,0,tone(shade,.44)),(r,.35*r,shade),(.77*r,.61*r,tone(shade,1.26)),(.025*r,.62*r)],n)

# Inward swept cheeks, a kicked lower edge, and broad reflective leading irons.
# The lower corners describe a different curve from the upper deck lip.
def prow(u,v,d=0):
    x=u*(9.65-.85*v)
    y=.27+6.75*v+.09*abs(u)+.19*abs(u)**4
    z=41.64-3.21*abs(u)**1.47-1.71*v+.62*sin(1.4*pi*v+2.48)+d
    return x,y,z
sectors=[0,.242,.49,.74,1]
for s in (-1,1):
    for section,(l,h) in enumerate(zip(sectors,sectors[1:])):
        # Steel blades, inset margins and rolled wear lips.
        u0=l+.013
        u1=h-.014
        surface(lambda u,v:prow(s*u,v,-.08),[l,h],np.linspace(0,1,9),TAR,s<0)
        surface(lambda u,v:prow(s*(u0+(u1-u0)*u),v,.023),
                [0,.04,.13,.5,.88,.96,1],[.035,.07,.19,.36,.51,.69,.88,.94,.98],
                lambda u,v:tone((77,79,72) if section%2==0 else (68,72,71),
                    (.55+.48*sin(pi*u)**.38)*(.53+.49*sin(pi*v)**.51)),s<0)
        for i in range(4):
            v=.12+i*.216
            for edge in [u0+.031,u1-.031]:
                x,y,z=prow(s*edge,v,.105)
                bolt(x,y,z,.11,STEEL)
        # Back web and bevels are visible in the gaps at a glancing angle.
        for j,dc in enumerate([-.17,.05]):
            u=l if j==0 else h
            surface(lambda d,v:prow(s*u,v,d),[-.86,dc],np.linspace(0,1,8),OXIDE,(s>0)==(j==0))
    for i,c in enumerate(sectors):
        if i==0 and s<0: continue
        w=.061 if i in (0,2,4) else .028
        lip=.59 if i in (0,2,4) else .29
        profile=[(-1.,-.48,TAR),(-1.,lip-.12,STEEL),(-.77,lip,ENAMEL),(-.51,lip+.03,ENAMEL),
                 (.51,lip+.03,ENAMEL),(.77,lip,ENAMEL),(1.,lip-.12,STEEL),(1.,-.48,TAR)]
        for (u,p,a),(b,q,col) in zip(profile,profile[1:]):
            surface(lambda r,v:prow(s*(c+w*(u+(b-u)*r)),v,p+(q-p)*r),[0.,1.],np.linspace(0,1,11),
                    lambda r,v:tone(a if r==0 else col,.58+.5*min(1,v*4)),s<0)
        if i in (0,2,4):
            surface(lambda u,v:prow(s*(c+w*u),v,lip+.055),[-.44,.44],[.048,.08,.28,.81,.95],
                    lambda u,v:tone(MACHINE,.62+v*.6),s<0)
            for v in [.107,.87]:
                bolt(*prow(s*c,v,lip+.08),.155,COPPER)
    for v,d,co in [(0,.13,STEEL),(.951,.12,ENAMEL)]:
        surface(lambda u,t:prow(s*u,t,d),np.linspace(0,1,18),[v,v+.05],co,s<0)
    surface(lambda u,d:prow(s*u,1,d),np.linspace(0,1,12),[-2.6,.16],MACHINE,s>0)

# Formed orange end beam. The deck bends into two shoulders around the steps.
def hood(u,y,off=0):
    return (u*8.65,y,39.26-2.1*u*u-1.29*u**12+off)
for y,h,depth1,depth2,col in [
    (6.93,7.23,.16,.15,TAR),(7.23,7.55,.15,.31,STEEL),(7.55,7.68,.31,.18,ENAMEL),
    (7.68,7.88,.18,.19,OXIDE),(7.88,8.03,.19,.27,COPPER),(8.03,9.57,.27,.27,ORANGE),
    (9.57,9.68,.27,.22,ORANGE),(9.68,9.78,.22,.05,GOLD),(9.78,9.95,.05,0,TAR),
    (9.95,10.02,0,-.11,STEEL),(10.02,10.03,-.11,-4.35,MACHINE)]:
    surface(lambda u,v:hood(u,y+(h-y)*v,depth1+(depth2-depth1)*v),
            np.linspace(-1.,1.,33),[0,.21,.79,1] if col==ORANGE else [0,1],
            lambda u,v:tone(col,(.68+.34*v)*(.96+.05*cos(8*u))))
for s in [-1,1]:
    for u in [.62,.83]:
        surface(lambda x,y:hood(s*x,y,.285),[u,u+.012],[7.91,9.63],OXIDE,s<0)
    for u in np.linspace(.62,.905,5):
        for y in [8.19,9.39]:
            bolt(*hood(s*u,y,.317),.115,MACHINE)
    # Hand-drawn, tapered chrome speed lines in front of the waist.
    for k in range(3):
        a,b=1.2,5.02-.64*k
        for i,j,col in [(0,.23,MACHINE),(.23,.78,ENAMEL),(.78,1,GOLD)]:
            surface(lambda x,t:hood(s*x/8.65,8.16+.52*k+.39*t+.12*x,.52+.1*sin(t*pi)),
                    np.linspace(a,b,7),[i,j],col,s<0)

# Raised number casting. Use a CAD cross-section with an actual hole in
# the counter of the six, cut using Manifold, then extrude the solid.
def relief(face, x,y,z,depth,col):
    solid=md.Manifold.extrude(face,depth)
    assert solid.volume()>0 and solid.status()==md.Error.NoError
    m=solid.to_mesh()
    for f in m.tri_verts:
        start=len(vertices)
        for i in f:
            a,b,d=m.vert_properties[i,:3]
            vertices.append((x+a,y+b,z+d))
            tints.append(col if d>depth*.5 else tone(col,.43))
        triangles.append((start,start+1,start+2))

lathe(0,8.86,39.1,[(1.86,-.44,TAR),(1.86,.76,MACHINE),(1.76,.89,STEEL),(1.69,.95,ENAMEL),
      (1.58,.95,COPPER),(1.48,.89,OXIDE),(1.42,.77,TAR),(1.38,.78,(36,59,57)),(.01,.78)],48)
for i in range(12):
    a=i*pi/6
    bolt(1.63*cos(a),8.86+1.63*sin(a),40.07,.084,MACHINE)
circle=md.CrossSection.circle
six=(circle(.63,32).translate((0,-.39))+md.CrossSection([[(-.629,-.38),(-.52,.22),(-.28,.66),(.12,1.01),(.64,1.01),(.64,.77),(.28,.71),(-.04,.45),(-.18,.22),(.08,.09)][::-1]]))-circle(.316,24).translate((0,-.39))
assert six.bounds()[3]>.96
relief(six,0,8.86,39.9,.17,ENAMEL)

# A stepped Fresnel lens, housing and dogs. The runtime lit lens stays
# in front of the glass when pilot power comes online.
lathe(0,14.28,26.85,[(2.04,-.65,TAR),(2.04,.06,MACHINE),(1.89,.23,STEEL),(1.82,.31,STEEL),
    (1.57,.31,TAR),(1.49,.57,MACHINE),(1.31,.62,ENAMEL),(1.25,.69,COPPER),
    (1.17,.69,OXIDE),(1.11,.54,TAR)],40)
for i in range(14):
    a=i*pi/7
    bolt(1.70*cos(a),14.28+1.70*sin(a),27.2,.105,COPPER)
for i in range(7):
    r=1.075-i*.151
    lathe(0,14.28,27.59,[(r,.02,(94,126,130)),(r-.048,.067,(172,201,196)),(r-.146,.025)],28)
# Wrap around the shoulders with a rolled return and individual hinge strips.
def cowl(u,y,d):
    return (u*7.88,y,26.77+.08*sin((y-11.9)*.72)-.14*u*u-1.29*u**16+d)
for y,b,d,e,col in [(11.6,11.91,-.07,.02,TAR),(11.91,12.11,.02,.07,MACHINE),
    (12.11,12.24,.07,.10,OXIDE),(12.24,15.63,.10,.10,ORANGE),
    (15.63,16.19,.10,.10,ORANGE),(16.19,16.31,.10,.125,COPPER),
    (16.31,16.52,.125,.11,ENAMEL),(16.52,16.65,.11,-.01,STEEL),
    (16.65,16.67,-.01,-1.8,TAR)]:
    surface(lambda u,v:cowl(u,y+(b-y)*v,d+(e-d)*v),np.linspace(-1.,1.,37),
            [0,.2,.65,1] if b-y>1 else [0,1],
            lambda u,v:tone(col,(.84+.16*v)*(.97+.08*cos(12*u))))
for s in (-1,1):
    for u in [.38,.77,.91]:
        surface(lambda x,y:cowl(s*x,y,.135),[u,u+.009],[12.19,16.27],OXIDE,s<0)
        for y in [12.63,13.88,15.09,15.95]:
            bolt(*cowl(s*(u+.027),y,.165),.079,MACHINE)
    for y in [12.74,13.1,13.46]:
        surface(lambda u,t:cowl(s*u,y+.24*t,.20),[.427,.739],[0,1],TAR,s<0)
        surface(lambda u,t:cowl(s*u,y+.19+.1*t,.42-.22*t),[.421,.749],[0,1],COPPER,s<0)
    for y in [14.82,15.015]:
        surface(lambda u,t:cowl(s*u,y+.094*t,.22),[.43,.725],[0,1],ENAMEL,s<0)
    # Gasketed sloping window with dark band and reflected sky.
    def wind(u,y,d=0):
        return s*(.19+u*5.05),y,25.79-.113*(y-16.65)-.153*u*u+d
    def window(u,v):
        return wind(u,16.81+3.57*v,.03)
    surface(window,[0,.09,.66,.88,1],[0,.09,.48,.8,1],
            lambda u,v:tone((85,123,128),.48+.61*v-.14*u),s<0)
    for u,v in [(.06,.22),(.24,.275)]:
        surface(lambda x,t:wind(x+.56*t,16.97+3.11*t,.056),[u,v],[0,1],(105,143,146),s<0)
    for y in [16.77,20.22]:
        surface(lambda u,t:wind(u,y+t,.137),[-.03,1.02],[0,.11,.19],
                lambda u,t:TAR if t==.11 else STEEL,s<0)
    for x in [-.018,.968]:
        surface(lambda u,y:wind(x+u,y,.15),[0,.035,.061],[16.88,20.24],
                lambda u,y:STEEL if u==.035 else TAR,s<0)
    surface(lambda u,t:wind(u+.61*t,17.02+2.21*t,.216),[.14,.173],[0,1],TAR,s<0)
    bolt(*wind(.16,17.02,.24),.166,STEEL)
    for j in range(3):
        y=17.25+j*1.36
        lathe(s*6,y,25.62,[(.635,-.67,TAR),(.635,.02,STEEL),(.57,.19,ENAMEL),(.48,.19,TAR),
             (.43,.105,(143,34,29)),(.14,.134,(224,60,37)),(.015,.134)],16)
# Slightly crowned eave. Roll the corners back to the original shell.
for a,b,d,e,c in [(20.36,20.52,0,.33,TAR),(20.52,20.66,.33,.51,STEEL),
    (20.66,21.23,.51,.51,MACHINE),(21.23,21.55,.51,.25,STEEL),(21.55,21.92,.25,-1.25,MACHINE)]:
    surface(lambda u,v:(7.38*u,a+(b-a)*v+.125*(1-u*u),25.89+d+(e-d)*v-.93*u**12),
            np.linspace(-1,1,27),[0,1],c)
# Manufacture a tile with directional oxide trails, flaked paint and scratches.
def patina():
    rng=np.random.default_rng(71303)
    def noise(x,y):
        field=rng.normal(size=(y,x)).astype('float32')
        im=Image.fromarray(np.tile(field,(3,3)))
        return np.asarray(im.resize((768,768),Image.Resampling.BICUBIC))[256:512,256:512]
    weather=noise(10,8)*.51+noise(44,46)*.42+noise(128,128)*.23
    score=noise(82,5)*.43+weather+noise(256,256)*.23
    plate=np.clip(220+weather*28+noise(256,256)*10,133,251)
    rgba=np.stack([plate,plate,plate,np.full_like(plate,255)],axis=2)
    rgba[score>1.61]=[187,118,84,255]
    rgba[score>1.96]=[113,76,46,255]
    rgba[score< -2.14]=[255,255,252,255]
    return np.uint8(rgba)
def module(name,data):
    enc=base64.b64encode(zstd.ZstdCompressor(level=17).compress(data)).decode()
    print(name,len(data),len(enc))
    if name=='PilotGeometry':
        assert len(enc)<396000
        (ROOT/'src'/'shared'/'PilotTail.luau').write_text('-- Generated by art/coach/pilot.py\nreturn "'+enc[len(enc)//2:]+'"\n', encoding="ascii")
        enc=enc[:len(enc)//2]
    assert len(enc)<198000
    (ROOT/'src'/'shared'/(name+'.luau')).write_text('-- Generated by art/coach/pilot.py\nreturn "'+enc+'"\n', encoding="ascii")
def emit():
    pos=np.array(vertices)
    tri=np.array(triangles)
    assert len(tri)<20000 and len(pos)<65535
    mesh=trimesh.Trimesh(vertices=pos,faces=tri,process=False)
    assert np.min(mesh.area_faces)>1e-8 and np.isfinite(mesh.vertex_normals).all()
    assert np.min(np.linalg.norm(mesh.vertex_normals,axis=1))>.98
    rgba=patina()
    Image.fromarray(rgba).save(OUT/'PilotWeather.png')
    uv=np.column_stack((pos[:,0]*.111+pos[:,2]*.047,pos[:,1]*.117+pos[:,2]*.039))
    colors=np.asarray(tints,dtype='uint8')
    mesh.visual.vertex_colors=colors
    mesh.export(OUT/'SixPilot.glb')
    check=trimesh.load_scene(OUT/'SixPilot.glb')
    assert sum(len(g.faces) for g in check.geometry.values())==len(tri)
    center=mesh.bounds.mean(axis=0)
    h=struct.pack('<HHfff',len(pos),len(tri),*center)
    for v,n,c,t in zip(pos-center,mesh.vertex_normals,colors,uv):
        h+=struct.pack('<3h3b3B2h',*np.round(v*1024).astype(int),*np.round(n*127).astype(int),*c,*np.round(t*4096).astype(int))
    print(len(pos),'vertices',len(tri),'triangles',mesh.bounds)
    module('PilotGeometry',h+np.asarray(tri,dtype='<u2').tobytes())
    module('PilotWeather',rgba.tobytes())
if __name__=='__main__':
    emit()
