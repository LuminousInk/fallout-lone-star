"""Run after lune run scripts/world-scan from the project directory."""
import json, base64, io, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont
out=Path('..')
data=np.fromfile('build/county-grid.bin',dtype=[('h','<i2'),('m','u1')]).reshape(4096,4096)
h=data['h'].astype('f')/64
m=data['m']
layout=json.loads(Path('build/world-layout.json').read_bytes())
print(h.min(),h.max(),np.bincount(m.ravel()))
levels=[-60,-20,0,15,32,54,80,120,160,200]
colors=np.array([[52,65,62],[92,105,81],[145,141,99],[189,161,108],[209,167,107],[195,130,77],[170,99,65],[149,83,57],[199,150,110],[247,222,176]])
def relief():
    Image.fromarray((data['h'].astype('i')+32768).astype('uint16')).save(out/'Elevation.png')
    img=Image.fromarray(h)
    rgb=np.empty((*h.shape,3),'uint8')
    broad=[np.asarray(img.resize((w,w),Image.Resampling.BOX).resize(img.size,Image.Resampling.BICUBIC)) for w in (512,128,32)]
    for i in range(0,4096,256):
        s=slice(i,i+256)
        a=h[s]
        b=m[s]
        p=max(0,i-1)
        dz,dx=[v[i-p:i-p+256] for v in np.gradient(h[p:i+257],1.65)]
        light=(.74*dx+.67*dz+.84)/np.sqrt(1+dx**2+dz**2)
        oc=sum(np.tanh((a-v[s])/k)*w for v,k,w in zip(broad,[3,11,39],[.15,.19,.18]))
        shade=np.clip(.63+.46*light+oc,.22,1.61)
        for j in range(3):
            c=np.interp(a,levels,colors[:,j])
            for code,tint,weight in [(1,(95,62,51),.5),(2,(51,47,38),.9),(3,(150,132,92),.55),(4,(240,218,170),.77)]:
                mask=b==code
                c[mask]=c[mask]*(1-weight)+tint[j]*weight
            c=c*shade+np.maximum(0,1-shade)*[4,21,34][j]
            wet=b>=5
            c[wet]=[51,113,121][j]+np.clip(a[wet]+32,-22,10)*[1,2,2][j]
            rgb[s,:,j]=np.clip(c,0,255)
    Image.fromarray(rgb).save(out/'Terrain-Base.png',compress_level=2)
if 'reuse' not in sys.argv: relief()

base=Image.open(out/'Terrain-Base.png')
names=['Roundhouse','San Saba','Wattz','Webb Airfield','Perdido','Fort Phantom',"Devil's Sinkhole",'I-20 Loop','Rust-Maw']
paper='#efe3bd'
ink='#172825'
def font(n,size):
    return ImageFont.truetype('C:/Windows/Fonts/'+n+'.ttf',size)
sheet=Image.new('RGB',(2208,2448),ink)
sheet.paste(base.resize((2048,2048),Image.Resampling.LANCZOS),(80,192))
d=ImageDraw.Draw(sheet,'RGBA')
def label(x,y,t,sz=26,face='consolab',color=paper,anchor='lm',stroke=0):
    d.text((x,y),t,font=font(face,sz),fill=color,anchor=anchor,stroke_width=stroke,stroke_fill=ink)
label(77,81,'BRAZOS SCORCH',82,'georgiab')
label(2128,62,'T E R R A I N    /    0 1',32,'consolab','#edb76c','rm')
label(2128,114,'16,384  x  16,384 STUDS     /     4 STUDS PER SAMPLE',27,'consola',paper,'rm')
for j in range(9):
    x,y=80+256*j,192+256*j
    d.line((x,192,x,2240),(255,244,202,52),2)
    d.line((80,y,2128,y),(255,244,202,52),2)
    if j<8:
        label(x+128,165,chr(65+j),24,anchor='mm')
        label(47,y+128,str(j+1),24,anchor='mm')
d.rectangle((80,192,2128,2240),outline=paper,width=3)
for site,title in zip(layout['sites'],names):
    x=1104+site['x']/8
    y=1216+site['z']/8
    d.ellipse((x-13,y-13,x+13,y+13),ink,paper,3)
    d.ellipse((x-6,y-6,x+6,y+6),'#ffbf52')
    label(x,y+39,title,34,'arialbd',paper,'mm',4)
for x,y,t in [(153,32,'N O R T H   D I V I D E'),(59,177,'IMPACT FIELD'),(344,62,'HIGH DUNES'),(452,163,'TRINITY'),(100,453,'SALT FLATS'),(218,333,'SPLIT RIDGE'),(432,448,'RED BLUFFS')]:
    label(80+x*4,192+y*4,t,26,'georgiai','#ffefcf','mm',3)
label(2021,259,'N',32,'georgiab',paper,'mm',3)
d.polygon([(2021,284),(1995,365),(2021,348),(2047,365)],paper,ink,width=3)
d.polygon([(2021,294),(2021,344),(2041,358)],ink)
label(80,2298,'ELEVATION   /   STUDS',24)
for x in range(900):
    c=tuple(int(np.interp(x/900*260-60,levels,colors[:,i])) for i in range(3))
    d.line((80+x,2329,80+x,2359),c)
for i in [-60,0,60,120,200]:
    label(80+(i+60)/260*900,2390,str(i),24,anchor='mm')
for y,c,t in [(2300,'#428690','Open water'),(2350,'#ded1a9','Salt pan'),(2400,'#fbbb50','Site anchor')]:
    d.ellipse((1116,y-10,1136,y+10),c,paper,2)
    label(1155,y,t,28,'consola')
for i in range(4):
    d.rectangle((1616+128*i,2330,1744+128*i,2350),paper if i%2==0 else ink,paper,2)
label(1616,2385,'0')
label(2128,2385,'4,096 STUDS',anchor='rm')
sheet.save(out/'Brazos-Relief.png')

def encode(image,fmt,**opts):
    f=io.BytesIO()
    image.save(f,fmt,**opts)
    return base64.b64encode(f.getvalue()).decode()
config=dict(sites=[[p['x'],p['z'],n] for p,n in zip(layout['sites'],names)],roads=[[p[k] for k in ('ax','az','bx','bz')] for p in layout['plan']['roads']])
html="""<!doctype html><meta charset=utf-8><meta name=viewport content="width=device-width,initial-scale=1"><title>Brazos Scorch / Relief</title>
<style>*{box-sizing:border-box}body{margin:0;display:flex;height:100dvh;flex-direction:column;background:#162421;color:#eee1bc;font:15px Consolas,monospace}header,footer{padding:10px 2%;display:flex;align-items:center;flex-wrap:wrap;gap:9px}strong{font: bold 21px Georgia;letter-spacing:2px;margin-right:auto}button{font:inherit;background:none;color:inherit;border:1px solid #718078;border-radius:4px;padding:6px 11px;cursor:pointer}button:hover,button[aria-pressed=true]{background:#ebcd92;color:#182824}canvas{width:100%;flex:1;min-height:0;touch-action:none;cursor:crosshair;background:#0f1a18}output{margin-left:auto;color:#ffcd7f}</style>
<header><strong>BRAZOS SCORCH</strong><button id=sites aria-pressed=true>Sites</button><button id=roads aria-pressed=false>Roads</button><button id=sub>-</button><button id=add>+</button><button id=fit>Fit world</button></header>
<canvas id=map></canvas><footer>16,384 x 16,384 studs &nbsp; / &nbsp; Drag to pan &nbsp; / &nbsp; Scroll to zoom<output id=pos>North up</output></footer>
<script>
const cfg=CONFIG, el=document.getElementById('map'),ctx=el.getContext('2d'), img=new Image(),height=new Image(),grid=document.createElement('canvas'),g=grid.getContext('2d',{willReadFrequently:true}),btn=id=>document.getElementById(id);
let x,y,s,w,h,drag;
function reset(){w=el.clientWidth;h=el.clientHeight;el.width=w*devicePixelRatio;el.height=h*devicePixelRatio;ctx.setTransform(devicePixelRatio,0,0,devicePixelRatio,0,0);s=Math.min(w,h);x=(w-s)/2;y=(h-s)/2;draw()}
function draw(){
 x=Math.max(Math.min(x,Math.max(0,(w-s)/2)),Math.min(w-s,(w-s)/2));y=Math.max(Math.min(y,Math.max(0,(h-s)/2)),Math.min(h-s,(h-s)/2));
 ctx.clearRect(0,0,w,h);if(!img.naturalWidth)return;ctx.drawImage(img,x,y,s,s);
 const X=a=>x+s*(a/16384+.5),Y=b=>y+s*(b/16384+.5);
 if(btn('roads').ariaPressed==='true'){ctx.beginPath();for(let [a,b,c,d] of cfg.roads){ctx.moveTo(X(a),Y(b));ctx.lineTo(X(c),Y(d))}ctx.strokeStyle='#2b261c';ctx.lineWidth=4;ctx.stroke();ctx.strokeStyle='#f4de98';ctx.lineWidth=1.6;ctx.stroke()}
 if(btn('sites').ariaPressed==='true')for(let [a,b,t] of cfg.sites){
 let u=X(a),v=Y(b);ctx.fillStyle='#ffe2a1';ctx.strokeStyle='#182220';ctx.lineWidth=2;ctx.beginPath();ctx.arc(u,v,4,0,7);ctx.fill();ctx.stroke();ctx.textAlign='center';ctx.font='bold '+Math.min(16,Math.max(10,s/55))+'px Arial';ctx.lineWidth=3;ctx.strokeText(t,u,v+21);ctx.fillText(t,u,v+21)}
}
function zoom(a,b,k){let n=Math.min(12,Math.max(1,s*k/Math.min(w,h)))*Math.min(w,h);x=a-(a-x)*n/s;y=b-(b-y)*n/s;s=n;draw()}
el.onpointerdown=e=>{drag=[e.clientX-x,e.clientY-y];el.setPointerCapture(e.pointerId)};
el.onpointerup=el.onpointercancel=()=>drag=null;
el.onpointermove=e=>{if(drag){x=e.clientX-drag[0];y=e.clientY-drag[1];draw()}
let a=(e.offsetX-x)/s,b=(e.offsetY-y)/s;
btn('pos').value=a<0||a>=1||b<0||b>=1?'North up':'X '+Math.floor(a*16384-8192)+'   Z '+Math.floor(b*16384-8192)+'   Bed ~ '+(g.getImageData(a*2048,b*2048,1,1).data[0]*1.1-60).toFixed(0)+' studs'};
el.onwheel=e=>{e.preventDefault();zoom(e.offsetX,e.offsetY,Math.exp(-e.deltaY*.0015))};
el.ondblclick=e=>zoom(e.offsetX,e.offsetY,2);
for(let id of ['roads','sites'])btn(id).onclick=()=>{let b=btn(id);b.ariaPressed=b.ariaPressed==='true'?'false':'true';draw()};
btn('fit').onclick=window.onresize=reset;btn('add').onclick=()=>zoom(w/2,h/2,1.6);btn('sub').onclick=()=>zoom(w/2,h/2,1/1.6);
grid.width=grid.height=2048;height.onload=()=>g.drawImage(height,0,0);height.src='data:image/png;base64,HEIGHTDATA';img.onload=reset;img.src='data:image/jpeg;base64,MAPDATA';reset()
</script>"""
(out/'Terrain-Atlas.html').write_text(html.replace('CONFIG',json.dumps(config)).replace('HEIGHTDATA',encode(Image.fromarray(np.rint((h[::2,::2]+60)/1.1).astype('uint8')),'PNG')).replace('MAPDATA',encode(base,'JPEG',quality=94)),encoding='utf8')
