"""Render the headless Webb route and collision footprints after tests/webb-path."""
from pathlib import Path
import json
from PIL import Image, ImageDraw, ImageFont

data = json.loads(Path("build/webb-route.json").read_bytes())
paper = "#f2e5c1"
amber = "#ffb267"
teal = "#80e5d6"
page = Image.new("RGB", (1500, 690), "#152629")
d = ImageDraw.Draw(page)

def label(pos, text, size, color=paper):
    for name in ("arialbd.ttf", "DejaVuSans-Bold.ttf"):
        try:
            face = ImageFont.truetype(name, size)
            break
        except OSError:
            face = ImageFont.load_default()
    d.text(pos, text, fill=color, font=face)

def xy(x, z):
    return 1416 + x, 443 + z

label((40, 26), "Webb Airfield   /   Ground Crew", 36)
label((1145, 39), "RUNWAY  09   /   27      N  ^", 21, teal)
d.rectangle((40,105,1460,550), "#233638")
for x in range(-1300,1,100):
    d.line([(1416+x,105),(1416+x,550)], "#2c4142")
d.rectangle((*xy(-1345,-162),*xy(23,-98)), "#4a5352")
for x in range(-1320,10,42):
    d.line([xy(x,-130),xy(x+17,-130)], paper, 2)
wing = {"Wing root","Wingtip","Outer spar","Twin fin","Tailplane","Sheared tip"}
for name, footprint in data["walls"]:
    if any(not (40 <= u <= 1460 and 105 <= v <= 550) for u,v in (xy(*p) for p in footprint)):
        continue
    color = "#778585"
    if name in wing:
        color = "#de9151"
    elif -1250 < footprint[0][0] < -725:
        color = "#af7955" if name not in ("Crate","Drum","Van") else paper
    d.polygon([xy(*p) for p in footprint], fill=color, outline="#203033")
route = [xy(*p) for p in data["route"]]
d.line(route, teal, 4)
for x,y in (route[0], route[-1]):
    d.ellipse((x-8,y-8,x+8,y+8),fill=teal,outline="#11272c",width=2)
label((104, 406), "W 08", 20, amber)
label((690, 160), "W 19", 20, amber)
label((390, 162), "02   Recorder", 20, teal)
d.line([(506,192),route[-1]],teal,2)
d.rectangle((1242,445,1445,480),"#152629")
label((1252,450), "01   Flight log", 20, teal)
d.line([(1380,445),route[0]],teal,2)
label((42,578), f"Airframe clearance    /    Nearest attached wing is {data['margin']:.1f} studs beyond the runway edge", 23)
label((42,624), "Headless plan from assembled collision geometry. Walkway shown in teal. One grid interval is 100 studs.", 17, "#abc6c1")
page.save("docs/webb-route.png")
