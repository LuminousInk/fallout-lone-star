"""Preserve helmet and clothing detail, sculpt exposed portraits in local head space."""
import numpy as np
import struct,subprocess

def reduce(verts,c,t,i):
    xyz,idx,rev=np.unique(verts,axis=0,return_index=True,return_inverse=True)
    t=rev.flatten()[t].astype('<u4')
    rgb=c[idx].astype('f4')
    # Emphasize pigment boundaries and retain surface detail above the collar.
    detail=np.clip((xyz[:,1]-.74)*10,0,1)
    color=rgb/255*(.5+detail[:,None]*1.65)
    geom=xyz.copy()
    geom[:,1]+=np.maximum(0,geom[:,1]-.76)*1.5
    cap=13100 if i in (1,2) else 8200
    data=struct.pack('<I',len(idx))+geom.astype('<f4').tobytes()+color.astype('<f4').tobytes()+t.tobytes()
    out=subprocess.check_output(['node','scripts/contact-lod.mjs',str(cap)],input=data)
    f=np.frombuffer(out,'<u4').reshape(-1,3)
    ids,rev=np.unique(f,return_inverse=True)
    return xyz[ids].astype(float),rev.reshape(-1,3),rgb[ids].astype(np.uint8)


def sculpt(v,f,col,i,cinematic=False):
    if i not in (0,3,4): return v,f,col
    # nose depth, chin height, centreline, half width, height, complexion, hair, iris
    front,base,cz,w,h,skin,hair,iris={
        0:(.033,.859,-.011,.032,.084,(182,132,101),(84,64,51),(147,103,42)),
        3:(.073,.878,.008,.036,.092,(220,157,120),(79,42,32),(47,103,96)),
        4:(.089,.766,-.002,.031,.078,(219,170,160),(52,25,47),(111,66,136))
    }[i]
    if cinematic and i==3:
        front,base,cz,w,h=.070,.861,.007,.039,.108
        skin=(211,145,107)
    X,Y,Z=v.T
    # Tuck the old expression behind the new surface. Lift low bangs and hat
    # brims only over the eyes, retaining the original outside silhouette.
    s=(Z-cz)/w
    a=abs(s)
    t=(Y-base)/h
    depth=(X-front)/w
    def smooth(l,r,x):
        z=np.clip((x-l)/(r-l),0,1)
        return z*z*(3-2*z)
    if i==3:
        Y+=.017*smooth(.18,.85,depth)*smooth(.36,.61,t)*(1-smooth(.82,1.9,a))
    elif i==4:
        Y+=.033*smooth(.32,1.15,depth)*smooth(.25,.54,t)*(1-smooth(.85,2.6,a))
    else:
        Y+=.017*smooth(.24,.55,t)*(1-smooth(.76,1,t))*(1-smooth(.6,1.3,a))*smooth(-.4,.22,depth)
    t=(Y-base)/h
    mask=smooth(-.2,.15,t)*(1-smooth(.72,.99,t))*(1-smooth(.77,1.1,a))*smooth(-.98,-.36,depth)
    if cinematic:
        # Blend the scan's lower lip and old chin behind the new jawline.
        mask=np.maximum(mask,smooth(-.13,.06,t)*(1-smooth(.45,.66,t))*(1-smooth(.58,1.04,a))*smooth(-.96,-.32,depth))
    X-=mask*np.maximum(X-front+w*.57,0)
    verts=list(v);colors=list(col);faces=list(f)
    def gauss(x,y,dx,dy):return np.exp(-(x/dx)**2-(y/dy)**2)
    def point(s,t,extra=0):
        a=abs(s)
        width=np.interp(t,[0,.04,.17,.38,.55,.78,1],[.20,.39,.73,.96,1,.99,.82])
        curve=.78*(np.sqrt(max(0,1-(s/width)**2))-1)
        depth=curve+np.interp(t,[0,.066,.19,.32,.54,.74,.96,1],[-.54,-.20,-.07,-.02,-.015,.02,-.12,-.26])
        depth+=.105*gauss(s,t-.43,.127,.23)+.169*gauss(s,t-.35,.15,.073)
        depth+=.064*gauss(a-.138,t-.336,.072,.038)+.048*gauss(s,t-.204,.32,.07)
        depth+=.07*gauss(a-.48,t-.415,.3,.12)-.066*gauss(a-.397,t-.564,.26,.09)
        return [front+(depth+extra)*w,base+h*t,cz+s*w]
    def add(s,t,c,extra=0):
        verts.append(point(s,t,extra))
        colors.append(np.clip(c,0,255))
        return len(verts)-1
    def grid(rows,cols,fn):
        start=len(verts)
        for j in range(rows+1):
            for k in range(cols+1):
                fn(k/cols,j/rows)
                if j and k:
                    d=start+j*(cols+1)+k
                    # Up crossed with model lateral is outward (+X).
                    faces.extend([[d-cols-2,d-1,d],[d-cols-2,d,d-cols-1]])
    def contour(u,t):
        s=(2*u-1)*np.interp(t,[0,.04,.17,.38,.55,.78,1],[.2,.39,.73,.96,1,.99,.82])
        a=abs(s)
        c=np.array(skin,dtype=float)
        c*=1-.185*a*a-.11*gauss(a-.39,t-.56,.31,.105)-.12*gauss(s,t-.303,.18,.029)
        c+=np.array([12,-10,-7])*gauss(a-.51,t-.385,.24,.1)
        c+=np.array([18,20,17])*gauss(s,t-.40,.099,.12)
        if cinematic: c+=np.array([10,-4,-3])*gauss(a-.5,t-.38,.22,.08)
        add(s,t,c)
    grid(38,36,contour)
    def band(left,right,mid,width,tint,extra):
        def stripe(u,b):
            s=left+u*(right-left)
            add(s,mid(u)+(b-.5)*width(u),tint,extra)
        grid(1,16,stripe)
    for sign in (-1,1):
        cx=sign*.396
        def white(u,b):
            q=2*u-1
            a=max(0,1-q*q)**.8
            add(cx+q*.233,.558+.012*sign*q+(.086*b-.035)*a,(243,226,203),.018)
        grid(4,18,white)
        def disk(s,t,rx,ry,c,d):
            center=add(s,t,c,d)
            start=len(verts)
            for k in range(24):
                theta=-k*np.pi/12
                add(s+rx*np.cos(theta),t+ry*np.sin(theta),c,d)
                faces.append([center,start+k,start+(k+1)%24])
        disk(cx,.564,.106,.044,(47,31,27),.028)
        disk(cx,.564,.088,.038,iris,.034)
        disk(cx,.57,.053,.030,(27,22,22),.04)
        disk(cx-.036,.58,.024,.009,(255,247,221),.049)
        band(cx-.244,cx+.244,lambda u:.555+.012*sign*(2*u-1)+.05*np.sin(np.pi*u)**.78,
             lambda u:.022*np.sin(np.pi*u)**.45+.004,(48,27,27),.048)
        band(cx-.22,cx+.22,lambda u:.556+.012*sign*(2*u-1)-.035*np.sin(np.pi*u),
             lambda u:.011*np.sin(np.pi*u),(112,63,54),.029)
        band(cx-.296,cx+.296,lambda u:.664+.042*np.sin(np.pi*u)+sign*.011*(2*u-1),
             lambda u:.042*np.sin(np.pi*u)**.52,hair,.017)
        disk(.11*sign,.323,.046,.011,(121,65,49),.018)
    def mouth(u):return .213+.026*(2*u-1)**2
    band(-.335,.335,lambda u:mouth(u)+.017+.006*np.sin(3*np.pi*u),lambda u:(.05 if cinematic else .033)*np.sin(np.pi*u),
         (148,63,59) if i!=4 else (112,49,77),.015)
    band(-.335,.335,lambda u:mouth(u)-.018,lambda u:(.053 if cinematic else .037)*np.sin(np.pi*u),
         (187,87,83) if i!=4 else (162,64,103),.017)
    band(-.35,.35,mouth,lambda u:.012*np.sin(np.pi*u)**.45,(77,35,34),.024)
    return np.array(verts),np.array(faces),np.array(colors,dtype=np.uint8)
