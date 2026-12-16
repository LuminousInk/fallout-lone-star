"""Run after bake-workshop.py using Python with Pillow and zstandard."""
import base64
import io
import json
from pathlib import Path
import struct
import sys
from PIL import Image

root = Path(__file__).resolve().parents[1]
stock = root / "build/rocketbox1216"
sys.path.insert(0, str(stock / "packages"))
import zstandard

data = (stock / "Studio/andre_casual.glb").read_bytes()
size, = struct.unpack_from("<I", data, 12)
doc = json.loads(data[20:20+size])
atlas = Image.new("RGBA", (512,512))
for mat in doc["materials"]:
    index = mat["pbrMetallicRoughness"]["baseColorTexture"]["index"]
    image = doc["images"][doc["textures"][index]["source"]]
    view = doc["bufferViews"][image["bufferView"]]
    start = 28+size+view["byteOffset"]
    tile = Image.open(io.BytesIO(data[start:start+view["byteLength"]])).convert("RGB")
    atlas.paste(tile.resize((512,256), Image.Resampling.LANCZOS), (0,256*(mat["name"]=="m007_body")))
atlas.save(stock/"atlas.png")
rgba = atlas.tobytes()
compressed = zstandard.ZstdCompressor(level=12).compress(rgba)
assert zstandard.frame_content_size(compressed) == len(rgba)
assert zstandard.ZstdDecompressor().decompress(compressed) == rgba
mesh = (stock/"andre-wave.bin").read_bytes()
nv,nf,ms,wave_ms,count = struct.unpack_from("<5H",mesh)
assert len(mesh) == 10 + nf*6 + nv*(64+count*6)
assert ms > 0 and wave_ms > 0 and count > 1
payload = mesh + compressed
out = root / "kit/WorkshopStock"
out.mkdir(exist_ok=True)
parts = []
for i in range(0,len(payload),135000):
    key = "Part"+str(len(parts)+1)
    parts.append('require(script:WaitForChild("'+key+'", 10))')
    encoded = base64.b64encode(payload[i:i+135000])
    (out/(key+".luau")).write_bytes(b'return "' + encoded + b'"\n')
notice = "\n".join((stock/f).read_text(encoding="utf8") for f in ("LICENSE","microsoft.txt"))
(out/"init.luau").write_bytes(("--[[\n"+notice+"\n]]\nreturn {"+", ".join(parts)+"}\n").encode())
print(nv, nf, ms, len(payload), len(parts))
