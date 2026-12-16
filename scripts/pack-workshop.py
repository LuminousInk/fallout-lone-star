"""Run after bake-workshop.py using Python with Pillow and zstandard."""
import base64
import io
import json
from pathlib import Path
import struct
import sys
from PIL import Image
from workshop_atlas import PROFESSIONS, CREW, layout

root = Path(__file__).resolve().parents[1]
stock = root / "build/rocketbox1216"
sys.path.insert(0, str(stock / "packages"))
import zstandard

# Preserve insertion order for the original vendor IDs and weathering seeds.
cloth_tint = {
    "luca_smart": (1, .96, .85),
    "mia_smart": (.83, .84, .72),
    "marcus_formal": (1, .91, .77),
    "olivia_smart": (.88, .96, .86),
    "Delivery_Male_01": (.96, .89, .74),
    "Construction_Male_04": (.92, .87, .78),
    "Pilot_Female_01": (.87, .92, .89),
    "Construction_Female_01": (.97, .89, .68),
    "Military_Female_01": (.87, .91, .76),
    "Fire_Male_02": (.95, .81, .67),
    "Wood_Male_01": (.82, .83, .78),
    "Chef_Female_01": (.95, .88, .75),
    "Pilot_Male_01": (.89, .86, .78),
    "Gardener_Male_01": (.96, .84, .68),
    "Construction_Male_07": (.84, .78, .71),
    "Security_Female_01": (.83, .77, .68),
}
roster = list(cloth_tint)
vendor = sys.argv[-1] if "--vendor" in sys.argv else None
source = stock / "Studio/andre_casual.glb"
notices = stock
if vendor:
    notices = stock.parent / "rocketbox-extra/Studio"
    source = notices / (vendor+".glb")
    stock = notices.parent / vendor
crew = "--crew" in sys.argv
if crew:
    assert vendor in CREW
    stock = stock.with_name(CREW[vendor])
    stock.mkdir(exist_ok=True)
medic = vendor == "Medical_Female_02"
profession = PROFESSIONS[vendor][1] if vendor in PROFESSIONS else None
if profession:
    source = stock.parents[1] / "rocketbox-professions/Studio" / (vendor + ".glb")
data = source.read_bytes()
size, = struct.unpack_from("<I", data, 12)
doc = json.loads(data[20:20+size])
atlas = Image.new("RGBA", (512,512))
tiles = layout(m["name"] for m in doc["materials"] if not m["name"].endswith("_pistol"))
for mat in doc["materials"]:
    if mat["name"].endswith("_pistol"):
        continue
    index = mat["pbrMetallicRoughness"]["baseColorTexture"]["index"]
    image = doc["images"][doc["textures"][index]["source"]]
    view = doc["bufferViews"][image["bufferView"]]
    start = 28+size+view["byteOffset"]
    tile = Image.open(io.BytesIO(data[start:start+view["byteLength"]])).convert("RGBA" if mat["name"].endswith("_opacity") else "RGB")
    if vendor and not medic and mat["name"].endswith("_body"):
        import numpy as np
        pixels = np.array(tile, dtype=float)
        # Fade the cloth and grind ochre dust into the low-frequency creases.
        rng = np.random.default_rng(roster.index(vendor))
        grit = np.zeros(pixels.shape[:2])
        for width, weight in [(10,.26),(42,.17),(144,.08)]:
            grain = Image.fromarray(rng.random((width,width)).astype("float32"))
            grit += weight*np.asarray(grain.resize(tile.size, Image.Resampling.BICUBIC))
        dust = np.clip(grit + rng.normal(0,.045,grit.shape),0,.6)[:,:,None]
        value = pixels.mean(2,keepdims=True)
        cloth = pixels*.61 + value*.39
        cloth *= cloth_tint[vendor]
        tile = Image.fromarray(np.clip(cloth*(1-dust)+dust*[128,96,66],0,255).astype("uint8"))
    kind = mat["name"].split("_")[-1]
    x, y, width = tiles[kind]
    atlas.paste(tile.resize((width,256), Image.Resampling.LANCZOS), (x, y))
atlas.save(stock/"atlas.png")
rgba = atlas.tobytes()
compressed = zstandard.ZstdCompressor(level=12).compress(rgba)
assert zstandard.frame_content_size(compressed) == len(rgba)
assert zstandard.ZstdDecompressor().decompress(compressed) == rgba
mesh = (stock/("talk.bin" if vendor else "andre-wave.bin")).read_bytes()
nv,nf,ms,wave_ms,count = struct.unpack_from("<5H",mesh)
assert len(mesh) == 10 + nf*6 + nv*(64+count*6)
assert ms > 0 and wave_ms > 0 and count > 1
payload = mesh + compressed
out = root / "kit/WorkshopStock"
if vendor:
    payload = zstandard.ZstdCompressor(level=12).compress(payload)
    assert len(mesh) + len(compressed) <= 2400000
    out = root / "cab" / (CREW[vendor] if crew else profession or "VendorStock"+str(roster.index(vendor)+1))
out.mkdir(exist_ok=True)
parts = []
chunk = 135000
if crew:
    count = 9 if vendor == "Construction_Female_01" else 8
    chunk = (len(payload)+count-1)//count
    assert chunk <= 135000
for i in range(0,len(payload),chunk):
    key = "Part"+str(len(parts)+1)
    parts.append('require(script:WaitForChild("'+key+'", 10))')
    encoded = base64.b64encode(payload[i:i+chunk])
    (out/(key+".luau")).write_bytes(b'return "' + encoded + b'"\n')
notice = "\n".join((notices/f).read_text(encoding="utf8") for f in ("LICENSE","microsoft.txt"))
(out/"init.luau").write_bytes(("--[[\n"+notice+"\n]]\nreturn {"+", ".join(parts)+"}\n").encode())
print(nv, nf, ms, len(payload), len(parts))
