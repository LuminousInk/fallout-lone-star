"""From rebuild, run py scripts/kit-wrist.py. Writes a new local GLB only.

The two hands share a mirrored bind pose. Copy the fitted glove onto the
right wrist without resampling animation channels or re-exporting materials.
"""
import json
import struct
from pathlib import Path

source = Path("../Kit-Rig-04-compact.glb")
out = Path("build/Kit-Rig-05-gloves.glb")
with source.open("rb") as f:
    assert f.read(8) == b"glTF\x02\0\0\0"
    f.read(4)
    size, tag = struct.unpack("<I4s", f.read(8))
    assert tag == b"JSON"
    gltf = json.loads(f.read(size))
    size, tag = struct.unpack("<I4s", f.read(8))
    assert tag == b"BIN\0"
    blob = bytearray(f.read(size))

body, detail = gltf["meshes"][0]["primitives"]
joints = [gltf["nodes"][i]["name"] for i in gltf["skins"][0]["joints"]]
left, right = joints.index("Hand.L"), joints.index("Hand.R")


def layout(index):
    acc = gltf["accessors"][index]
    view = gltf["bufferViews"][acc["bufferView"]]
    assert "byteStride" not in view and not acc.get("byteOffset")
    width = {"VEC3": 3, "VEC4": 4, "SCALAR": 1}[acc["type"]]
    fmt = struct.Struct("<" + str(width) + {5123: "H", 5126: "f"}[acc["componentType"]])
    return acc, view, fmt


def read(index):
    acc, view, fmt = layout(index)
    data = blob[view["byteOffset"]:view["byteOffset"] + view["byteLength"]]
    assert len(data) == fmt.size * acc["count"]
    return list(fmt.iter_unpack(data))


def write(index, rows):
    acc, view, fmt = layout(index)
    blob.extend(bytes(-len(blob) % 4))
    view["byteOffset"] = len(blob)
    view["byteLength"] = len(rows) * fmt.size
    acc["count"] = len(rows)
    for key, op in (("min", min), ("max", max)):
        if key in acc:
            acc[key] = list(map(op, zip(*rows)))
    for row in rows:
        blob.extend(fmt.pack(*row))


def triangles(primitive):
    values = iter(i for i, in read(primitive["indices"]))
    return list(zip(values, values, values, strict=True))


# Remove only the fused fingertips and palm below the sleeve on the body.
points = read(body["attributes"]["POSITION"])
weights = read(body["attributes"]["JOINTS_0"])
cut = {i for i, (p, j) in enumerate(zip(points, weights)) if j[0] == right and p[1] < .548}
assert 40 < len(cut) < 60
kept = [face for face in triangles(body) if cut.isdisjoint(face)]
write(body["indices"], [(i,) for face in kept for i in face])

attrs = detail["attributes"]
bones = read(attrs["JOINTS_0"])
glove = [i for i, row in enumerate(bones) if row[0] == left]
assert len(glove) == 912
remap = {old: len(bones) + new for new, old in enumerate(glove)}
faces = triangles(detail)
reflected = []
for a, b, c in faces:
    if any(i in remap for i in (a, b, c)):
        reflected.append((remap[a], remap[c], remap[b]))
for semantic, index in attrs.items():
    rows = read(index)
    for i in glove:
        row = rows[i]
        if semantic in {"POSITION", "NORMAL"}:
            row = (-row[0], *row[1:])
        elif semantic == "JOINTS_0":
            row = (right, *row[1:])
        elif semantic == "WEIGHTS_0":
            assert row == (1, 0, 0, 0)
        rows.append(row)
    write(index, rows)
write(detail["indices"], [(i,) for face in faces + reflected for i in face])

blob.extend(bytes(-len(blob) % 4))
gltf["buffers"][0]["byteLength"] = len(blob)
meta = json.dumps(gltf, separators=(",", ":")).encode()
meta += b" " * (-len(meta) % 4)
with out.open("xb") as f:
    f.write(struct.pack("<4sIIII", b"glTF", 2, 28 + len(meta) + len(blob), len(meta), 0x4E4F534A))
    f.write(meta)
    f.write(struct.pack("<I4s", len(blob), b"BIN\0"))
    f.write(blob)
print(out, len(kept) + len(faces) + len(reflected), "triangles", len(glove), "glove vertices")
