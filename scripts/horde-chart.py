"""Render the server's planned first-wave timings. Run from rebuild with Lune in PATH."""
from pathlib import Path
import json
import subprocess
from PIL import Image, ImageDraw, ImageFont

probe = """
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local function get(key)
 return luau.load(fs.readFile("fresh/"..key..".luau"))()
end
local h,a,r=get("Horde"),get("Approach"),get("Round")
local result={}
for _,party in {1,4} do
 local s=r.new()
 r.begin(s,party)
 local group={}
 for _,p in h.plan(a,1,party,s.remaining) do
  table.insert(group,{p.lane.name,p.at,p.at+(p.distance-a.breach)/p.speed})
 end
 table.insert(result,group)
end
print(require("@lune/serde").encode("json",result))
"""
groups=json.loads(subprocess.check_output(["lune","run","-"],input=probe.encode()))
ink,light,gray,amber="#18272a","#f8ebcd","#a6b9b3","#ffd167"
im=Image.new("RGB",(1080,650),ink)
d=ImageDraw.Draw(im)
def txt(x,y,content,size,color=light,anchor="lm"):
    try: f=ImageFont.truetype("arialbd.ttf",size)
    except OSError: f=ImageFont.truetype("DejaVuSans-Bold.ttf",size)
    d.text((x,y),content,font=f,fill=color,anchor=anchor)
txt(42,42,"BONEYARD    /    FIRST WAVE",30)
txt(42,84,"Ironhide arrivals if nobody intercepts them",21,amber)
x=lambda t: 203+12*t
for t in range(0,61,10):
    txt(x(t),136,f"{t}s",16,gray,"mm")
    d.line((x(t),163,x(t),554),fill="#344449")
for j,rows in enumerate(groups):
    top=175+215*j
    txt(42,top,["SOLO","FOUR PLAYERS"][j],17,amber)
    for i,(lane,color) in enumerate(zip(["South","East","West"],["#e99167","#95ccb8","#f2cc71"])):
        y=top+40+i*47
        txt(42,y,lane,18)
        unit=sorted((s,b) for side,s,b in rows if side==lane)
        for n,(s,b) in enumerate(unit):
            v=y+(-7+14*n if len(unit)>1 else 0)
            d.line((x(s),v,x(b),v),fill=color,width=5)
            d.ellipse((x(b)-6,v-6,x(b)+6,v+6),fill=color)
        txt(x(unit[-1][1])+16,y," / ".join(f"{b:.1f}s" for _,b in unit),16)
d.line((42,578,1038,578),fill="#617471")
txt(42,611,"Headless timing model     /     Line = approach     /     Dot = gate reached",17,gray)
im.save(Path("docs/first-wave.png"))
