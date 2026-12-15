"""Draw a roof-off field guide from the local market placement offsets."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import re,math
root=Path(__file__).resolve().parents[1]
items=re.findall(r'put\("([A-Za-z]+)", (\d+), (\d+),', (root/'fresh/Market.luau').read_text(encoding='utf8'))
ink='#1d302e';paper='#f3e5be';gold='#ffbd5e';dull='#aebcb1';rust='#9e4928'
im=Image.new('RGB',(2800,1540),ink)
d=ImageDraw.Draw(im)
def text(x,y,label,size,col=paper,bold=False,a='lm'):
 f=ImageFont.truetype('C:/Windows/Fonts/'+('arialbd.ttf' if bold else 'arial.ttf'),size*2)
 d.text((x*2,y*2),label,fill=col,font=f,anchor=a)
def rect(x,y,w,h,col):
 d.rectangle((2*x,2*y,2*(x+w),2*(y+h)),fill=col)
def number(x,y,i):
 d.ellipse((2*x-41,2*y-41,2*x+41,2*y+41),fill=gold,outline=ink,width=4)
 text(x,y,str(i),21,ink,True,'mm')
text(48,47,'LONE STAR    /    I-20 LOOP                                          FIELD GUIDE     08',19,gold,True)
text(47,113,'Last Exit Market',62,paper,True)
text(1350,103,'BENEATH THE EAST DECK',21,dull,True,'rm')
rect(50,178,810,532,'#d5ba88')
for x in range(66,860,54):rect(x,180,1,528,'#c6aa75')
for y in range(191,708,54):rect(50,y,810,1,'#c6aa75')
def at(x,z):return 455+(x-50)*10,450+(z-72)*10
for z in (51,93):
 for x in range(50,850,22):rect(x,at(0,z)[1],13,3,rust)
for x in (16,84):
 for z in (60,84):
  a,b=at(x,z)
  rect(a-34,b-34,68,68,'#a28d68')
  rect(a-23,b-23,46,46,ink)
text(455,210,'FROM THE JUNCTION',17,ink,True,'mm')
text(455,683,'SOUTH     /     BROKEN OVERPASS ABOVE',16,ink,True,'mm')
for k,x,z in items:
 x,z=int(x),int(z)
 a,b=at(x,z)
 if k=='Shop' or k=='Stop':
  name='SHOP' if k=='Shop' else 'SHELTER'
  rect(a-75,b-43,150,86,'#546558')
  text(a,b,name,17,paper,True,'mm')
 elif k=='Taxi':
  rect(a-64,b-28,128,56,rust)
  rect(a-31,b-22,62,44,ink)
 elif k=='Sign':rect(a-24,b-6,48,12,ink)
 elif k=='Fence':rect(a-4 if z==66 else a-33,b-33 if z==66 else b-4,8 if z==66 else 66,66 if z==66 else 8,ink)
 elif k in ['Drum','Crate','Bin']:rect(a-10,b-10,20,20,rust)
 elif k=='Brush':d.ellipse((a*2-22,b*2-22,a*2+22,b*2+22),fill='#8c8e57')
points=[at(65,63),at(52,56),at(36,69)]
d.line([(x*2,y*2) for x,y in points],fill=ink,width=6)
for i,(x,y) in enumerate(points):number(x,y,i+1)
for i,(title,one,two) in enumerate([('Search the taxi','Take the relay from the wreck','beside the east pier.'),('Restore the sign','Any teammate can fit the relay.','The crew earns two scrap.'),('Trade for repairs','Four scrap restores up to 18 hull.','A full camp costs nothing.')]):
 y=221+i*150
 number(925,y,i+1)
 text(963,y,title,27,paper,True)
 text(963,y+42,one,22,dull)
 text(963,y+72,two,22,dull)
text(911,688,'M    /    Select I-20 to get a bearing',21,gold,True)
text(50,739,'NORTH UP     /     SCHEMATIC     /     STRUCTURE SIZES APPROXIMATE',15,dull,True)
im.resize((1400,770),Image.Resampling.LANCZOS).save(root.parent/'Market-Guide.png')
