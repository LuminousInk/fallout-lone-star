"""Run after lune run tests/ore-tram."""
import json
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

data = json.loads(Path("build/tram-profile.json").read_text())
page = Image.new("RGB", (1140, 662), "#162528")
draw = ImageDraw.Draw(page)
paper, copper = "#f6e8ca", "#ffb66b"
def label(x, y, text, size, color=paper):
    for font in ("arialbd.ttf", "DejaVuSans-Bold.ttf"):
        try:
            face = ImageFont.truetype(font, size)
            break
        except OSError:
            face = ImageFont.load_default()
    draw.text((x, y), text, font=face, fill=color)

def point(x, y):
    return (70 + (x + 1550)*4, 579 - y*4)

label(64, 26, "Copper Breaks   /   Ore tram", 33)
label(831, 37, "LONE STAR     /     01", 17, copper)
for level in range(0, 121, 20):
    y = point(0, level)[1]
    draw.line((70, y, 1070, y), "#314143")
    label(27, y-8, str(level), 14, "#a8bcbc")
ground = [point(*p) for p in data["surface"]]
draw.polygon(ground + [(1070,579),(70,579)], "#875037")
draw.line(ground, copper, 3)
for cable in data["cables"]:
    draw.line([point(*p) for p in cable], "#91c5c3", 3)
for name, ax, ay, bx, by, w, h in data["parts"]:
    a, b = point(ax,ay)
    if name == "Brace":
        draw.line([(a,b),point(bx,by)],paper,max(2,round(w*4)))
    elif name != "Apron":
        draw.rectangle((a-w*2,b-h*2,a+w*2,b+h*2),copper if name=="Ore skip" else paper)
label(112, 321, "WEST WINCH", 17)
label(873, 321, "EAST WINCH", 17)
label(68, 607, "Headless elevation study    /    Terrain at Z 852    /    Height in studs", 18)
page.save("docs/ore-tram-profile.png")
