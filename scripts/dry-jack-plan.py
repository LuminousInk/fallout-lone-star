"""Plot tests/dry-jack output in world coordinates with north up."""
from PIL import Image, ImageDraw, ImageFont
import json
from pathlib import Path
layout = json.loads(Path("build/dry-jack-layout.json").read_text())
im=Image.new("RGB",(1080,850),"#192d2d")
d=ImageDraw.Draw(im)
def text(x,y,s,size=20,c="#eddcb0",anchor="la"):
    d.text((x,y),s,font=ImageFont.truetype("arialbd.ttf",size),fill=c,anchor=anchor)
def xy(x,z):
    return (round(518+7*(x-448)),round(393+7*(z+4440)))
def road(x):
    return xy(x,-5400+(x+1710)*.48)
for x in range(0,1080,56):
    d.line((x,100,x,800),fill="#223637")
for y in range(100,800,56):
    d.line((0,y,1080,y),fill="#223637")
for w,c in [(230,"#634f3a"),(151,"#a99673"),(140,"#354340")]:
    d.line([road(312),road(480)],fill=c,width=w)
for x in range(315,455,9):
    d.line([road(x),road(x+4)],fill="#d5ad64",width=3)
palette={"Shop":"#bc6844","Shed":"#91533f","Brush":"#94a86a","Crate":"#ffcb4f","Pickup":"#54a9a5","Pump canopy":"#546c64","Island":"#baa683","Meter":"#aa4937","Highway sign":"#fdb857"}
for item in sorted(layout,key=lambda p:p['key']!='Pump canopy'):
    k=item["key"]
    poly=[xy(x,z) for x,z in item["corners"]]
    d.polygon(poly,palette.get(k,"#a79e80"),outline="#fff2d0" if k in palette else "#364740",width=2)
for k,name,x,y in [("Shop","Store",260,145),("Shed","Service shed",785,195),("Pickup","Abandoned pickup",813,534),("Crate","Shared spares",874,360),("Highway sign","Pylon",152,326),("Island","Fuel islands",224,541)]:
    v=next(p for p in layout if p["key"]==k)
    a,b=[sum(axis)/4 for axis in zip(*[xy(*pt) for pt in v["corners"]])]
    d.line([(a,b),(x,y)],fill="#fff3d1",width=2)
    d.ellipse((a-4,b-4,a+4,b+4),fill="#fff3d1")
    d.rounded_rectangle((x-112,y-20,x+112,y+20),6,fill="#132627")
    text(x,y,name,20,anchor="mm")
text(32,22,"DRY JACK    /    FUEL & ICE",34)
text(32,67,"HEADLESS SITE PLAN      •      X 448    Z −4440      •      NORTH UP",17,c="#a7c8b9")
text(22,730,"TO PHANTOM",20)
text(705,744,"TO WATTZ",20)
d.rectangle((0,800,1080,850),fill="#132627")
text(25,813,"Road shoulder in brown   /   Stock model footprints and canopy   /   8 studs per grid square",18)
im.save("docs/dry-jack-plan.png")
