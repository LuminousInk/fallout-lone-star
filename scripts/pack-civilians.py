"""Prepare original clothing GLBs, preserving the source motion buffers."""
from pathlib import Path
from io import BytesIO
import json
import struct
from PIL import Image

import sys

extra = "--extra" in sys.argv
root = Path(__file__).resolve().parents[1] / "build" / ("rocketbox-extra" if extra else "rocketbox1216")
pattern = "*.glb" if extra else "*_casual.glb"
output = root / "Studio"
output.mkdir(exist_ok=True)


def pack(path):
    data = path.read_bytes()
    size = struct.unpack_from("<I", data, 12)[0]
    doc = json.loads(data[20:20+size])
    binary = data[28+size:]
    assert doc["extensionsUsed"] == ["EXT_texture_webp"]
    del doc["extensionsUsed"], doc["extensionsRequired"]
    # These GLBs have a single rig and leaf clothing nodes. Keep all joint
    # indices and animation targets stable by dropping only unused leaf bindings.
    keep = {"Body", "Hair", "Skin_original", "Outfit_original"}
    meshes = []
    for node in doc["nodes"]:
        if "mesh" in node:
            if node["name"] in keep:
                meshes.append(doc["meshes"][node["mesh"]])
                node["mesh"] = len(meshes)-1
            else:
                del node["mesh"], node["skin"]
    doc["meshes"] = meshes
    primitives = [p for mesh in meshes for p in mesh["primitives"]]
    accessors = [p["attributes"] for p in primitives]
    accessors.extend(t for p in primitives for t in p.get("targets", []))

    def compact(key, refs):
        items = []
        mapping = {}
        for obj, field in refs:
            old = obj[field]
            if old not in mapping:
                mapping[old] = len(items)
                items.append(doc[key][old])
            obj[field] = mapping[old]
        doc[key] = items

    refs = [(a, k) for a in accessors for k in a]
    refs += [(p, "indices") for p in primitives]
    refs += [(s, "inverseBindMatrices") for s in doc["skins"]]
    refs += [(s, k) for a in doc["animations"] for s in a["samplers"] for k in ("input", "output")]
    compact("accessors", refs)
    compact("materials", [(p, "material") for p in primitives])
    compact("textures", [(v, "index") for m in doc["materials"]
                         for group in (m, m["pbrMetallicRoughness"])
                         for k, v in group.items() if k.endswith("Texture")])
    for texture in doc["textures"]:
        texture["source"] = texture.pop("extensions")["EXT_texture_webp"]["source"]
    compact("images", [(t, "source") for t in doc["textures"]])
    views = doc["accessors"] + doc["images"]
    views += [a["sparse"][k] for a in doc["accessors"] if "sparse" in a for k in ("indices", "values")]
    compact("bufferViews", [(o, "bufferView") for o in views if "bufferView" in o])
    images = {i["bufferView"]: i for i in doc["images"]}
    buf = bytearray()
    for index, view in enumerate(doc["bufferViews"]):
        start = view.get("byteOffset", 0)
        payload = binary[start:start+view["byteLength"]]
        if index in images:
            stream = BytesIO()
            image = Image.open(BytesIO(payload))
            image.thumbnail((1024, 1024), Image.Resampling.LANCZOS)
            image.save(stream, "PNG", compress_level=1)
            payload = stream.getvalue()
            images[index]["mimeType"] = "image/png"
        view.update(byteOffset=len(buf), byteLength=len(payload))
        buf.extend(payload)
        buf.extend(bytes(-len(buf) % 4))
    doc["buffers"] = [{"byteLength": len(buf)}]
    header = json.dumps(doc, separators=(",", ":")).encode()
    header += b" " * (-len(header) % 4)
    (output / path.name).write_bytes(struct.pack("<4sIII4s", b"glTF", 2,
        28+len(header)+len(buf), len(header), b"JSON") + header +
        struct.pack("<I4s", len(buf), b"BIN")+buf)


for source in root.glob(pattern):
    pack(source)
