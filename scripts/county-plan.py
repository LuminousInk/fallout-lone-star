"""Produce the county sheet from the deployed Luau geography. Requires Lune, Pillow, NumPy."""
import json, subprocess
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont
root=Path(__file__).resolve().parents[1]
cache=root/'build'
cache.mkdir(exist_ok=True)
probe=cache/'county.luau'
probe.write_text("""
local n=require("../strawn-world/WastelandNoise")
local rb=require("@lune/roblox")
local fs=require("@lune/fs")
local bible=require("@lune/luau").load(fs.readFile("src/shared/WorldBibleCatalog.luau"),{environment=table.clone(rb)})()
local slots,metro=require("../fresh/Slots")(bible)
local cfg=require("../fresh/Plan")(slots)
local line=require("../fresh/Mainline")
local rail,rows={},{}
for z=-8192,8192,32 do
 local row={}
 for x=-8192,8192,32 do
  table.insert(row,math.round(n.SampleColumn(x,z,cfg.seed,cfg.craters,{},cfg.pads,cfg.biomes).height*10)/10)
 end
 table.insert(rows,row)
 table.insert(rail,{z,line(z)})
end
fs.writeFile("build/county.json",require("@lune/serde").encode("json",{slots=slots,metro=metro,roads=cfg.roads,rail=rail,rows=rows}))
""")
subprocess.run(['lune','run','build/county.luau'],cwd=root,check=True)
data=json.loads((cache/'county.json').read_text())
h=np.array(data["rows"])
print(np.percentile(h,[0,10,25,50,75,90,98,100]))
S=2
size=1200
ink='#20322e'
cream='#f4e8ca'
gold='#efb757'
rust='#a63e25'
im=Image.new("RGB",(1800*S,1340*S),ink)
F=Path("C:/Windows/Fonts")
faces={"b":"ARIALNB.TTF","m":"consolab.ttf","r":"arial.ttf","h":"georgiab.ttf"}
def pt(x,y):return (round(S*x),round(S*y))
def xy(x,z):return (630+x*size/16384,690+z*size/16384)
def line(pts,color=ink,w=2): d.line([pt(*p) for p in pts],fill=color,width=round(w*S),joint="curve")
def circle(x,y,r,color):d.ellipse([pt(x-r,y-r),pt(x+r,y+r)],color)
def box(x,y,w,t,c):d.rectangle([pt(x,y),pt(x+w,y+t)],c)
def txt(x,y,s,n,col=ink,f="b",a="lm",halo=0):
 d.text(pt(x,y),s,font=ImageFont.truetype(str(F/faces[f]),n*S),anchor=a,fill=col,stroke_width=halo*S,stroke_fill=cream)
d=ImageDraw.Draw(im)
# Contours in 12-stud intervals over hillshade from an oblique NW light.
grid=np.asarray(Image.fromarray(h.astype('float32')).resize((size*S,)*2,Image.Resampling.BICUBIC))
dy,dx=np.gradient(grid)
light=np.clip((dy+dx)*55,-55,42)-14*(grid%12<.38)
palette=np.array([[153,164,146],[214,205,163],[233,211,165],[203,164,117],[162,107,74],[117,81,56]])
land=np.stack([np.interp(grid,[-25,-4,7,26,48,100],c)+light for c in palette.T],axis=2)
land+=np.random.default_rng(2294).normal(0,3,(*grid.shape,1))
im.paste(Image.fromarray(land.clip(0,255).astype('uint8')),pt(30,90))
for k in range(1,8):
 x=30+150*k;y=90+150*k
 line([(x,90),(x,1290)],'#aa906c',.5)
 line([(30,y),(1230,y)],'#aa906c',.5)
 txt(x,106,str((k-4)*2048),13,ink,"m","mm")
 txt(39,y-11,str((k-4)*2048),13,ink,"m")
for col,w in [(ink,7),(cream,3.5)]:
 for r in data['roads']:
  line([xy(r['ax'],r['az']),xy(r['bx'],r['bz'])],col,w)
rail=[xy(*p) for p in data['rail']]
line(rail,rust,7);line(rail,cream,2)
for x,y in rail[::4]:line([(x,y-5),(x,y+5)],rust,2)
names=['Boneyard','San Saba','Wattz','Webb Airfield','Perdido','Fort Phantom','Devil’s Sinkhole','I-20 Loop','Rust-Maw']
notes=['Turntable & fusion engine','Limestone mission & well','Conveyor hall & returns dock','Hangar 3 & foam station','Cracking towers & tar basin','Radar domes & ridge relay','Vault 39 & suspended casino','Last Exit Market & flyover','Bucket wheel & slag furnaces']
offsets=[(0,-58),(-42,-35),(0,-47),(-42,33),(38,32),(0,-43),(0,47),(0,48),(-37,-32)]
for i,r in enumerate(data['slots']):
 x,y=xy(r['x'],r['z'])
 c=rust if i in [0,4,7] else ink
 circle(x,y,26,cream);circle(x,y,22,c)
 txt(x,y,str(i+1),26,cream,'m','mm')
 u,v=offsets[i]
 txt(x+u,y+v,names[i],28,c,'b','rm' if u<0 else 'lm' if u else 'mm',3)
 yy=225+i*107
 line([(1260,yy-45),(1762,yy-45)],'#617066',1)
 circle(1283,yy,21,gold if i in [0,4,7] else cream)
 txt(1283,yy,str(i+1),23,ink,'m','mm')
 txt(1322,yy-9,names[i],31,gold if i in [0,4,7] else cream)
 txt(1762,yy-8,f"{r['x']:+d}  {r['z']:+d}",18,'#c4cebc','m','rm')
 txt(1322,yy+24,notes[i],21,'#dae0d4','r')
import re
stop=(root/'fresh/Roadside.luau').read_text(encoding='utf-8-sig')
coords=re.search(r'x\s*=\s*(-?\d+),\s*z\s*=\s*(-?\d+)',stop)
x,y=xy(*map(int,coords.groups()))
line([(x,y),(x+34,y-33),(x+50,y-33)],ink,2)
box(x-10,y-10,20,20,cream)
box(x-7,y-7,14,14,rust)
txt(x+58,y-33,'Dead Letter Exchange',24,rust,'b','lm',2)
m=data['metro'];x,y=xy(m['x'],m['z'])
line([(x-12,y-12),(x+12,y+12)],ink,3);line([(x+12,y-12),(x-12,y+12)],ink,3)
txt(x,y+34,"FORT WORTH",21,ink,'b','mm',2)
txt(x,y+58,"RESERVED",16,ink,'m','mm',2)
txt(30,44,"LONE STAR   /   COUNTY SURVEY",36,cream)
txt(1230,44,"STRAWN   •   TEXAS   /   2294",21,gold,'m','rm')
txt(1260,58,"District plan",48,cream,'h')
txt(1262,120,"SAVE SLOT ORDER",19,gold,"m")
txt(1760,120,"X    /    Z   STUDS",17,cream,"m","rm")
txt(30,1315,"TERRAIN SAMPLE   32 STUDS      /      GRID   2,048 STUDS",17,cream,'m')
txt(1230,1315,"NORTH   −Z     /     EAST   +X",17,cream,'m','rm')
line([(1260,1140),(1762,1140)],'#617066',1)
for x,c,t in [(1280,gold,"In build"),(1512,cream,"Planned")]:
 circle(x,1180,10,c);txt(x+25,1180,t,23,cream)
box(1260,1224,54,4,cream);txt(1330,1226,"Road",23,cream)
box(1490,1220,50,12,cream);box(1490,1224,50,4,ink);txt(1557,1226,"Double track",23,cream)
txt(1260,1280,"Landmarks show design intent.",19,'#c4cebc','r')
txt(94,178,'N',24,ink,'m','mm')
d.polygon([pt(94,197),pt(77,247),pt(94,237),pt(111,247)],fill=ink)
box(70,1240,300,7,ink);box(220,1241,149,5,cream)
for j in range(3):txt(70+j*150,1218,str(j*2048),17,ink,"m","mm",1)
txt(400,1242,"STUDS",17,ink,'m','lm',1)
im.resize((1800,1340),Image.Resampling.LANCZOS).save(root.parent/"County-Market.png")
