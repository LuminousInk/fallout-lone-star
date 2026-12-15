"""Road atlas. Run from repository with Lune, Pillow and NumPy."""
import subprocess,json,math
from pathlib import Path
import numpy as np
from PIL import Image,ImageDraw,ImageFont
root=Path(__file__).resolve().parents[1]
tmp=root/'build'
tmp.mkdir(exist_ok=True)
(tmp/'drive-guide.luau').write_text("""
local rb=require("@lune/roblox")
local n=require("../strawn-world/WastelandNoise")
local fs=require("@lune/fs")
local b=require("@lune/luau").load(fs.readFile("src/shared/WorldBibleCatalog.luau"),{environment=table.clone(rb)})()
local slots=require("../fresh/Slots")(b)
local cfg=require("../fresh/Plan")(slots)
local line=require("../fresh/Mainline")
local h,rail={},{}
for x=-480,4480,16 do table.insert(rail,{x,line(x)}) end
for z=-384,2256,16 do
 local row={}
 for x=-480,4480,16 do
  table.insert(row,n.SampleColumn(x,z,cfg.seed,cfg.craters,{},cfg.pads,cfg.biomes).height)
 end
 table.insert(h,row)
end
local mail=require("../fresh/Roadside")
fs.writeFile("build/drive-guide.json",require("@lune/serde").encode("json",{roads=cfg.roads,h=h,rail=rail,mail={mail.x,mail.z},sites=slots}))
""")
subprocess.run(['lune','run','build/drive-guide.luau'],check=True,cwd=root)
data=json.loads((tmp/'drive-guide.json').read_text())
W,H=1680,1300
S=2
ink='#153333'; paper='#fff0c9'; rust='#b44222'; teal='#0c6664'
im=Image.new('RGB',(W*S,H*S),ink)
d=ImageDraw.Draw(im)
def line(points,c,w):d.line([(int(x*S),int(y*S)) for x,y in points],fill=c,width=w*S,joint='curve')
def text(x,y,s,size,c=ink,f='arialbd',outline=0):
 d.text((x*S,y*S),s,font=ImageFont.truetype('C:/Windows/Fonts/'+f+'.ttf',size*S),fill=c,anchor='lm',stroke_width=outline*S,stroke_fill=paper)
def dot(x,y,r,c):d.ellipse(((x-r)*S,(y-r)*S,(x+r)*S,(y+r)*S),fill=c)
def box(x,y,w,h,c):d.rectangle((x*S,y*S,(x+w)*S,(y+h)*S),fill=c)
def pt(x,z):return 160+x*.343,302+z*.343
a=np.array(data['h'],np.float32)
height=np.asarray(Image.fromarray(a).resize((3402,1812),Image.Resampling.BICUBIC))
y,x=np.gradient(height)
v=np.clip((x+y)*16,-35,32)-np.clip(height*.31,-8,38)
v-=np.where(height%12<.65,19,0)
v+=np.random.default_rng(65).normal(0,3,v.shape)
im.paste(Image.fromarray(np.clip(np.array([237,222,180])+v[:,:,None],0,255).astype('uint8')),(-9,340))
for x in range(0,4400,500):
 for z in range(0,2250,500):
  u,v=pt(x,z)
  line([(u-4,v),(u+4,v)],'#b9ac88',1);line([(u,v-4),(u,v+4)],'#b9ac88',1)
for r in data['roads']:
 line([pt(r['ax'],r['az']),pt(r['bx'],r['bz'])],'#998c71',4)
rail=[pt(*q) for q in data['rail']]
line(rail,ink,6);line(rail,paper,3)
for u,v in rail[::2]:line([(u,v-4),(u,v+4)],ink,2)
for width,color in [(18,paper),(11,None)]:
 for ix in [25,26,27,28,*range(29,39)]:
  r=data['roads'][ix]
  line([pt(r['ax'],r['az']),pt(r['bx'],r['bz'])],color or (teal if ix in (26,27) else rust),width)
box(0,0,1680,170,ink)
box(0,1070,1680,230,ink)
text(48,43,'LONE STAR     /     COUNTY MOTOR GUIDE                  FIELD SHEET   01',23,'#eeb15c','consolab')
text(46,106,'Strawn to Perdido',64,paper,'georgiab')
text(1183,56,'EASTBOUND',31,paper)
text(1183,105,'Both gates lead to I-20.',25,paper,'arial')
def pin(x,z,n):
 u,v=pt(x,z)
 dot(u,v,24,paper);dot(u,v,20,ink)
 text(u-7,v,str(n),24,paper)
def name(x,y,title,coords):
 text(x,y,title,34,ink,'georgiab',3)
 text(x,y+36,coords,21,ink,'consolab',2)
pin(0,0,1)
name(95,216,'Strawn','X 0   Z 0')
pin(1672,1496,2)
name(398,887,'Last Exit Market','X 1672   Z 1496')
pin(*data['mail'],3)
name(832,581,'Dead Letter Exchange','X 2752   Z 1242')
line([(1104,644),(1104,698)],ink,2)
pin(4016,1959,4)
name(1184,916,'Perdido','X 4016   Z 1959')
text(1184,993,'Governor crate',24,rust,'arialbd',2)
text(386,276,'EAST GATE',22,teal,'arialbd',3)
text(94,505,'SOUTH GATE',22,rust,'arialbd',3)
text(709,749,'I-20',22,ink,'arialbd',2)
text(1392,662,'REFINERY BEND',19,rust,'arialbd',2)
text(793,357,'DOUBLE TRACK',20,ink,'consolab',2)
# Printed landmark silhouettes.
for u,h in [(1350,58),(1383,84),(1415,44)]:
 line([(u,894),(u,894-h)],ink,8)
 line([(u-6,894-h),(u+6,894-h)],ink,3)
 line([(u-6,904-h),(u+6,904-h)],rust,4)
box(1336,874,98,19,ink)
for u in (1348,1370,1392,1414):box(u,880,9,6,paper)
box(1278,588,94,51,teal)
line([(1279,589),(1325,618),(1371,589)],paper,4)
line([(1279,638),(1308,610)],paper,3)
line([(1371,638),(1342,610)],paper,3)
for i in range(3):line([(1246+i*6,598+i*10),(1273,598+i*10)],teal,3)
box(563,850,84,5,ink)
for u in (571,631):box(u,855,5,11,ink)
box(575,817,64,30,teal)
text(585,832,'I-20',19,paper)
# Field key, compass and mileage rule
box(1190,201,347,110,paper)
for i,(c,s) in enumerate([(rust,'South gate / main road'),(teal,'East gate approach')]):
 y=236+i*44
 line([(1212,y),(1260,y)],c,8);text(1277,y,s,21)
text(1594,224,'N',25)
line([(1603,302),(1603,252)],ink,4)
line([(1591,272),(1603,247),(1615,272)],ink,4)
line([(62,1005),(233.5,1005)],ink,5)
for u in (62,233.5):line([(u,997),(u,1014)],ink,4)
text(62,974,'500 STUDS',20,ink,'consolab')
for i,(title,details) in enumerate([
 ('THE BONEYARD',['Take a buggy or pickup.','Return the governor to No. 6','at X 25, Z -56.']),
 ('LAST EXIT',['Pull the taxi relay and fit it','to the sign. Trade 4 scrap','for up to 18 camp hull.']),
 ('DEAD LETTER',['Find the key by the van.','Unlock the mailbox for','6 shared scrap.']),
 ('PERDIDO',['Recover the governor.','Use rail dispatch to return','or drive the route back.'])]):
 x=42+i*410
 text(x,1123,f'0{i+1}   {title}',25,'#f3b55f','consolab')
 for j,t in enumerate(details):text(x,1173+j*34,t,23,paper,'arial')
 if i:line([(x-24,1106),(x-24,1263)],'#50716a',2)
im=im.resize((W,H),Image.Resampling.LANCZOS)
im.save(root.parent/'Drive-Guide.png')
im.resize((840,650)).save(tmp/'drive-guide-thumb.png')
