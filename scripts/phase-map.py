"""Draw an offline relief chart from scripts/phase-survey.luau. Run from repo root."""
from pathlib import Path
import json
import numpy as np
from PIL import Image, ImageDraw, ImageFont

data = json.loads(Path("build/phase-routes.json").read_bytes())
h = np.fromfile("build/phase-relief.bin", dtype="<i2").reshape(512,512) / 64
dz, dx = np.gradient(h, 32)
shade = np.clip((1 + 1.8*dx + 2.2*dz) / np.sqrt(1+dx*dx+dz*dz), .42, 1.43)
rgb = np.array([[49,74,79],[115,132,117],[207,180,127],[192,130,76],[135,76,55],[241,207,158]])
colors = np.stack([np.interp(h,[-60,-15,10,48,100,210],c) for c in rgb.T], axis=2)
chart = Image.fromarray(np.clip(colors*shade[:,:,None],0,255).astype("uint8")).resize((1200,1200),Image.Resampling.BICUBIC)
ink="#172427"
cream="#ffedc9"
page=Image.new("RGB",(1264,1392),ink)
page.paste(chart,(32,104))
d=ImageDraw.Draw(page)
def font(n):
    for name in ("arialbd.ttf","DejaVuSans-Bold.ttf"):
        try: return ImageFont.truetype(name,n)
        except OSError: pass
    return ImageFont.load_default()
def point(x,z):
    return round(632+x*1200/16384), round(704+z*1200/16384)
d.text((32,24),"LONE STAR    /    TERRAIN SURVEY",font=font(34),fill=cream)
d.text((32,68),"16,384 × 16,384 studs     /     NORTH UP     /     sampled every 32 studs",font=font(18),fill=cream)
for r in data["roads"]:
    d.line([point(r["ax"],r["az"]),point(r["bx"],r["bz"])],fill="#fff1cf",width=2)
for line in [data["line"]]+[s["points"] for s in data["spurs"]]:
    d.line([point(*p) for p in line],fill=ink,width=4)
def label(x,z,name,offset):
    a,b=point(x,z)
    u,v=a+offset[0],b+offset[1]
    f=font(18)
    w=d.textlength(name,font=f)
    d.line((a,b,u+w/2,v+11),fill=ink,width=2)
    d.ellipse((a-6,b-6,a+6,b+6),fill="#ffd04c",outline=ink,width=2)
    d.rectangle((u-6,v-3,u+w+6,v+22),fill=ink)
    d.text((u,v),name,font=f,fill=cream)
for site,name,off in zip(data["slots"],["Boneyard","San Saba","Wattz","Webb","Perdido","Fort Phantom","Sinkhole","I-20 Loop","Rust Maw (planned)"],[(12,-48),(10,-36),(-47,-51),(12,12),(18,8),(14,-40),(20,14),(-74,26),(-70,-43)]):
    label(site["x"],site["z"],name,off)
label(-1994,-854,"West Mail",(-112,10))
label(-4170,-3256,"Bitter Well",(-128,-2))
label(2752,1242,"Dead Letter Exchange",(15,19))
label(3392,294,"Mile 47",(22,-60))
label(2848,-3240,"Starlite Drive-In",(22,-24))
label(448,-4440,"Dry Jack",(19,-48))
label(1088,64,"Last Pull",(-67,45))
label(1084,3904,"Split Crown",(18,6))
label(-1088,4785,"Rescue 92",(-102,18))
label(-2880,4032,"Bell Ranch",(18,10))
label(-1430,760,"Copper Breaks",(-155,6))
d.text((32,1328),"Pale lines   Roads       /       Dark lines   Rail corridors       /       Gold dots   Destinations",fill=cream,font=font(19))
d.line((1040,1341,1190,1341),fill=cream,width=4)
d.text((1073,1351),"2,048 studs",font=font(15),fill=cream)
page.save("docs/phase-one-relief.jpg",quality=93)
