"""Build clothed production meshes and their bone assignments in Blender."""
import sys, math, json, struct, subprocess
from pathlib import Path
from math import sin,cos,tau,pi,radians
import bpy, bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree
import numpy as np
sys.path.insert(0,str(Path(__file__).resolve().parent))
from anatomy import anatomy,weights,groups,ROOT

def unit(a):
    return a/max(np.linalg.norm(a),1e-6)
def lerp(a,b,t):return np.array(a)*(1-t)+np.array(b)*t
def mix(a,b,t):
    return bytes(round(x+(y-x)*t) for x,y in zip(bytes.fromhex(a),bytes.fromhex(b))).hex()
def matrix(axis,angle):
    x,y,z=unit(np.array(axis))
    s=np.array([[0,-z,y],[z,0,-x],[-y,x,0]])
    return np.eye(3)+sin(angle)*s+(1-cos(angle))*(s@s)

def mapping(key):
    if key=='head':return 'Head'
    if key=='neck_01':return 'Chest'
    if key.startswith('spine'):return 'Hips' if key=='spine_01' else 'Chest'
    if key in ('Root','pelvis'):return 'Hips'
    side=key[-1].upper()
    group=key.split('_')[0]
    if group=='clavicle':return 'Chest'
    return dict(upperarm='Arm',thigh='Thigh',calf='Shin',foot='Shin',ball='Shin').get(group,'Elbow')+side

class Skin:
    def __init__(self,role,female,coat,band,skin,hair,ancestry,muscle,age=0):
        self.role,self.female=role,female
        self.coat,self.band,self.skin,self.hair=coat,band,skin,hair
        self.v,self.j=anatomy(female,ancestry,muscle,age,role)
        v,j=self.v,self.j
        self.w={}
        self.pivots={'Hips':(None,np.zeros(3)),'Chest':('Hips',j['spine_02']),'Head':('Chest',j['neck_01']+[0,.105,0])}
        self.pal=[]
        self.points=[];self.joints=[];self.polys=[];self.inks=[]
        for key,indices in weights.items():
            bone=mapping(key)
            for i,amt in indices:
                w=self.w.setdefault(i,{})
                w[bone]=w.get(bone,0)+amt
        # Relax the arms from the source pose and move the wrists clear of the hips.
        bind=self.v.copy()
        for sign,side in ((1,'L'),(-1,'R')):
            sh=j['upperarm_'+side.lower()]
            el=j['lowerarm_'+side.lower()]
            wr=j['hand_'+side.lower()]
            a=matrix((0,0,1),-sign*radians(32))
            b=matrix((1,0,0),radians(28))@a
            new_el=sh+a@(el-sh)
            j['wrist'+side]=new_el+b@(wr-el)
            self.pivots['Arm'+side]=('Chest',sh)
            self.pivots['Elbow'+side]=('Arm'+side,new_el)
            self.pivots['Thigh'+side]=('Hips',j['thigh_'+side.lower()])
            self.pivots['Shin'+side]=('Thigh'+side,j['calf_'+side.lower()])
            for bone,posed in [('Arm'+side,sh+(bind-sh)@a.T),('Elbow'+side,new_el+(bind-el)@b.T)]:
                weight=np.array([self.w.get(i,{}).get(bone,0) for i in range(len(v))])
                v+=(posed-bind)*weight[:,None]
        # Enlarge cranial features slightly for the in-game conversation camera.
        self.hc=np.array([0,5.30,.14])
        self.hs=np.array([1.17,1.13,1.13])
        for i,w in self.w.items():
            v[i]=lerp(v[i],self.facepos(v[i]),w.get('Head',0))
        self.eye=self.facepos(j['joint-l-eye'])
        self.source()
    def facepos(self,p):return (np.array(p)-self.hc)*self.hs+self.hc
    def vertex(self,p,w):
        i=len(self.points)
        self.points.append(p)
        self.joints.append({w:1} if isinstance(w,str) else w)
        return i
    def face(self,idx,ink):
        if ink not in self.pal:self.pal.append(ink)
        self.polys.append(idx);self.inks.append(self.pal.index(ink))
    def source(self):
        v=self.v
        # The continuous suit and glove layers are opaque. No body surface under clothing.
        lookup={}
        for layer in ('helper-tights','body'):
            for f in groups[layer]:
                p=v[list(f)].mean(0)
                x,y,z=p; x=abs(x)
                if layer=='body':
                    if y>4.83:
                        ink=self.skin
                        if z>.438 and x<.105 and abs(y-5.104)<.036*(1-(x/.135)**2):
                            ink=mix(self.skin,'681e29',.72 if self.female else .39)
                        if z>.46 and abs(y-5.102)<.009 and x<.086:ink='451f25'
                        if abs(y-self.eye[1])<.041 and abs(x-self.eye[0])<.082 and z>.4:
                            ink=mix(ink,'452526',.31)
                    elif y<3.30 and x>.676 and max(self.w[i].get('ElbowL',0)+self.w[i].get('ElbowR',0) for i in f)>.3:
                        ink='442e2a' if self.female else '3c302a'
                    else:continue
                else:
                    if y<.91 or y>4.99:continue
                    if 3.419<y<4.43 and x<.425:continue
                    if 2.91<y<3.34 and self.role=='Trader' and x<.632:ink=self.coat
                    elif y<3.19:ink='393540' if self.female else '393e44'
                    elif y<3.8 and x<.65:ink='412f2d' if self.role=='Envoy5' else self.coat
                    elif y>4.76:ink='352f30'
                    else:ink=self.coat
                    if x>.692 and y<3.72:ink='46332c'
                ids=[]
                for i in f:
                    if i not in lookup:
                        pos=v[i].copy()
                        if layer=='helper-tights':
                            # Loose fabric through the thighs and broken creases at the knees.
                            a,h,d=pos
                            if h<2.7:
                                leg=math.copysign(.35+(.12*(2.9-h)),a)
                                factor=.093+.046*sin(h*38+5*a)+.026*sin(h*72+3*d)
                                pos+=np.array([a-leg,0,d-.11])*factor
                            elif h<4.8 and abs(a)<.65:
                                pos[0]*=1.03 if self.female else 1.093
                                pos[2]+=(d-.07)*(.045 if self.female else .13)
                        lookup[i]=self.vertex(pos,self.w[i])
                    ids.append(lookup[i])
                self.face(ids,ink)
        self.simplify()
    def object(self,name):
        mesh=bpy.data.meshes.new(name)
        mesh.from_pydata([(x,-z,y) for x,y,z in self.points],[],self.polys)
        obj=bpy.data.objects.new(name,mesh)
        bpy.context.collection.objects.link(obj)
        for c in self.pal:
            mat=bpy.data.materials.get(c) or bpy.data.materials.new(c)
            mat.diffuse_color=[(i/255)**2.2 for i in bytes.fromhex(c)]+[1.]
            mesh.materials.append(mat)
        for p,i in zip(mesh.polygons,self.inks):
            p.material_index=i;p.use_smooth=True
        for k in self.pivots:obj.vertex_groups.new(name=k)
        for i,w in enumerate(self.joints):
            for k,n in w.items():
                if n>.0001:obj.vertex_groups[k].add([i],n,'REPLACE')
        mesh.update()
        return obj
    def simplify(self):
        # Preserve the face, eyelid and finger loops while reducing flat areas.
        o=self.object("Tailor")
        bpy.context.view_layer.objects.active=o
        m=o.modifiers.new("Drape","SMOOTH")
        m.factor=.22;m.iterations=2
        bpy.ops.object.modifier_apply(modifier=m.name)
        m=o.modifiers.new("Game topology","DECIMATE")
        m.ratio=.36 if self.role in ('Envoy5','Envoy2') else .26
        bpy.ops.object.modifier_apply(modifier=m.name)
        self.points=[(p.co.x,p.co.z,-p.co.y) for p in o.data.vertices]
        self.joints=[{o.vertex_groups[g.group].name:g.weight for g in p.groups} for p in o.data.vertices]
        self.polys=[list(f.vertices) for f in o.data.polygons]
        self.inks=[f.material_index for f in o.data.polygons]
        bpy.data.objects.remove(o,do_unlink=True)
    def loft(self,bone,ink,rows,n=16,shaper=None,caps=True):
        # Ring cross-sections bottom to top. Rows specify height, half-width, depth, centre Z and X.
        prev=None
        for index,row in enumerate(rows):
            y,w,d,z,x=(*row,0,0)[:5]
            ring=[]
            for i in range(n):
                a=tau*i/n
                p=np.array((x+w*sin(a),y,z+d*cos(a)))
                if shaper:p=shaper(p,a,index)
                ring.append(self.vertex(p,bone))
            if prev:
                color=ink[index-1] if isinstance(ink,list) else ink
                for i in range(n):self.face((prev[i-1],prev[i],ring[i],ring[i-1]),color)
            elif caps:self.face(ring[::-1],ink[0] if isinstance(ink,list) else ink)
            prev=ring
        if caps:self.face(ring,ink[-1] if isinstance(ink,list) else ink)
    def tube(self,bone,color,path,radius,n=7,caps=True):
        path=np.array(path);prev=None
        for k,p in enumerate(path):
            tang=unit(path[min(k+1,len(path)-1)]-path[max(k-1,0)])
            if k==0:
                side=unit(np.cross(tang,[1,0,0] if abs(tang[0])<.82 else [0,1,0]))
            side=unit(side-np.dot(side,tang)*tang);other=np.cross(tang,side)
            radiusK=radius[k] if type(radius) in (list,tuple) else radius
            ring=[self.vertex(p+(cos(tau*i/n)*side+sin(tau*i/n)*other)*radiusK,bone) for i in range(n)]
            if prev:
                c=color[k-1] if isinstance(color,list) else color
                for i in range(n):self.face((prev[i-1],prev[i],ring[i],ring[i-1]),c)
            elif caps:self.face(ring[::-1],color[0] if isinstance(color,list) else color)
            prev=ring
        if caps:self.face(ring,color[-1] if isinstance(color,list) else color)
    def panel(self,bone,c,points,thick=.035):
        p=np.array(points)
        a=[self.vertex(x,bone) for x in p]
        b=[self.vertex(x-[0,0,thick],bone) for x in p]
        self.face(a,c);self.face(b[::-1],c)
        for i in range(len(p)):self.face((a[i],a[i-1],b[i-1],b[i]),c)
    def disc(self,b,c,x,y,z,r,d=.024,n=10):
        self.tube(b,c,[(x,y,z-d),(x,y,z)],r,n)
    def loop(self,b,c,x,y,z,r,w,n=18,axis='z',minor=5):
        def p(a):
            return (x+sin(a)*r,y+cos(a)*r,z) if axis=='z' else (x+sin(a)*r,y,z+cos(a)*r)
        self.tube(b,c,[p(tau*i/n) for i in range(n+1)],w,minor,False)
