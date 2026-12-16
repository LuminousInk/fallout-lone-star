"""A fitted leather glove in bind space, with a separate thumb and four curved fingers."""
import numpy as np
def rebuild(p,tri,rgb,*,paired=False):
    # The scan joins two fingertips and folds the wrist through the cuff.
    # Remove only the waving hand below its watch, leaving the original sleeve.
    x,y,z=p.T
    crop=(z<-.207)&(y<.548)&(y>.451)
    if paired:
        # Cut both scans inside the new cuffs, including the two stray tabs.
        crop=(np.abs(z)>.200)&(y<.553)&(y>.451)
    tri=tri[~crop[tri].any(axis=1)]
    start=len(p)
    verts=list(p)
    faces=list(tri)
    colors=list(rgb)
    along=np.array([.34,-.928,.152])
    along/=np.linalg.norm(along)
    out=np.cross(along,[0,0,1])
    out/=np.linalg.norm(out)
    across=np.cross(along,out)
    origin=np.array([.229,.555,.010])
    tan=np.array([150,91,53])
    dark=np.array([73,44,30])
    brass=np.array([199,149,74])
    seams=np.array([188,130,87])
    def tube(stations,steps=16):
        if paired:
            steps=10 if steps==16 else 8
        first=len(verts)
        for j,(u,v,d,rx,rz,c) in enumerate(stations):
            for k in range(steps):
                angle=np.pi*2*k/steps
                cs,sn=np.cos(angle),np.sin(angle)
                a=origin+(.001*((u+rx*cs)*across+v*along+(d+rz*sn)*out))
                verts.append([a[2],a[1],-a[0]])
                colors.append(np.clip(c*(.88+.1*sn+.04*np.sin(3*angle)),0,255))
            if j:
                for k in range(steps):
                    a=first+(j-1)*steps+k
                    b=first+(j-1)*steps+(k+1)%steps
                    faces.extend([[a,a+steps,b],[b,a+steps,b+steps]])
        for k in range(1,steps-1):
            a=first
            b=len(verts)-steps
            faces.extend([[a,a+k,a+k+1],[b,b+k+1,b+k]])
    tube([(0,-11,0,17,15,dark),(0,0,0,16,14,dark),(0,9,0,14,12,tan),(0,18,1,18,12,tan),
          (0,31,1,21,11,tan),(0,40,0,21,9,tan),(0,45,0,19,8,dark),(0,48,0,17,6,tan)])
    if paired:
        tube([(0,-19,0,19,18,dark),(0,-11,0,23,21,dark),(0,-6,0,24,22,seams),
              (0,-4,0,24,22,dark),(0,3,0,18,16,dark)])
    tube([(0,1,0,16,14,dark),(0,3,0,18,15,brass),(0,5,0,18,15,dark),(0,10,0,17,14,dark),
          (0,11,0,17,14,seams),(0,13,0,16,13,dark)])
    for i,(u,length,spread,radius) in enumerate([(-14.7,41,-5.7,5.5),(-4.9,45,-1.5,5.7),(5.1,41,3.4,5.2),(14.7,33,7,4.5)]):
        rings=[]
        for t,scale,c in [(0,1.06,tan),(.14,1,tan),(.36,.91,tan),(.4,.9,dark),(.44,.95,tan),
                          (.62,.87,tan),(.69,.83,dark),(.72,.86,tan),(.88,.81,tan),(.96,.6,seams),(1,.16,tan)]:
            rings.append((u+spread*t,41+length*t,1+(5+i)*t*t,radius*scale,1.12*radius*scale,c))
        tube(rings,12)
    tube([(-8,14,3,7,7,tan),(-12,19,5,9,8,tan),(-17,26,7,9,7,tan),(-22,33,9,7,6,tan),
          (-25,38,10,6.8,6,dark),(-26,40,10,6.5,6,tan),(-31,48,12,5.8,5,tan),(-33,53,14,5,4.8,tan),
          (-33,56,15,3.2,3,seams),(-33,57,15,.6,.6,tan)])
    if paired:
        hand=np.asarray(verts[start:])
        other=np.asarray(faces[len(tri):])[:,[0,2,1]]+len(hand)
        verts.extend(hand*[1,1,-1])
        colors.extend(colors[start:])
        faces.extend(other)
    return np.asarray(verts),np.asarray(faces),np.asarray(colors,dtype=np.uint8),start
