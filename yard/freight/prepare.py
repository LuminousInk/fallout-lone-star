"""Bake the known CC0 Train Kit 1.1 GLBs into single primitive static freight assets."""

import hashlib
from io import BytesIO
from pathlib import Path
from zipfile import ZipFile
import json, struct, math
from PIL import Image

archive = Path("build/freight-kenney.zip")
if (
    hashlib.sha256(archive.read_bytes()).hexdigest()
    != "cf50d77e8cbacbf38dd50826d4bce5392db8e4f67373d3c4e583b0ed0e474475"
):
    raise ValueError(
        "Expected the original Kenney Train Kit 1.1 archive from OpenGameArt"
    )
z = ZipFile(archive)
folder = Path("yard/freight")
folder.mkdir(exist_ok=True)
(folder / "License.txt").write_bytes(
    (
        "\n".join(
            line.rstrip() for line in z.read("License.txt").decode().splitlines()
        ).strip()
        + "\n"
    ).encode()
)
png = Image.open(BytesIO(z.read("Models/GLB format/Textures/colormap.png"))).convert(
    "RGB"
)


def car(name, src, height):
    d = z.read("Models/GLB format/train-carriage-" + src + ".glb")
    end = 20 + struct.unpack_from("<I", d, 12)[0]
    j = json.loads(d[20:end])
    binary = d[end + 8 :]

    def read(i):
        a = j["accessors"][i]
        v = j["bufferViews"][a["bufferView"]]
        fmt = (
            "<"
            + {5126: "f", 5125: "I", 5123: "H", 5121: "B"}[a["componentType"]]
            * {"VEC3": 3, "VEC2": 2, "SCALAR": 1}[a["type"]]
        )
        return [
            struct.unpack_from(
                fmt,
                binary,
                v.get("byteOffset", 0)
                + a.get("byteOffset", 0)
                + k * v.get("byteStride", struct.calcsize(fmt)),
            )
            for k in range(a["count"])
        ]

    pos = []
    norm = []
    colors = []
    idx = []
    # Preserve only visible triangles, flattening the wheels and cargo into the body.
    for node in j["nodes"]:
        assert not set(node.keys()) - {"translation", "name", "children", "mesh"}, node
        for prim in j["meshes"][node["mesh"]]["primitives"]:
            at = prim["attributes"]
            idx.extend((i + len(pos),) for i, in read(prim["indices"]))
            pos.extend(
                tuple(p + t for p, t in zip(v, node.get("translation", [0, 0, 0])))
                for v in read(at["POSITION"])
            )
            norm.extend(read(at["NORMAL"]))
            for u, v in read(at["TEXCOORD_0"]):
                colors.append(
                    png.getpixel(
                        (
                            int(u * png.width) % png.width,
                            int(v * png.height) % png.height,
                        )
                    )
                )
    print(name, len(idx) // 3, len(pos))
    lo = list(map(min, zip(*pos)))
    hi = list(map(max, zip(*pos)))
    scale = [s / (b - a) for s, a, b in zip([11.7, height, 38], lo, hi)]
    center = [(hi[0] + lo[0]) / 2, lo[1], (hi[2] + lo[2]) / 2]
    pos = [tuple((v - c) * s for v, c, s in zip(p, center, scale)) for p in pos]
    norm = [tuple(v / s for v, s in zip(n, scale)) for n in norm]
    norm = [tuple(v / math.hypot(*n) for v in n) for n in norm]
    return pos, norm, colors, idx


cars = {
    "box": ("container-red", 15),
    "tank": ("tank-large", 15),
    "flat": ("flatbed", 10),
    "coal": ("coal", 15),
    "hopper": ("box", 13),
    "lumber": ("lumber", 13),
}
for name, (src, h) in cars.items():
    pos, norm, colors, idx = car(name, src, h)

    # Sample the original palette in sRGB and write linear vertex colors.
    def paint(rgb):
        r, g, b = rgb
        if r > g * 1.4 and b > g:
            rgb = (r * 0.76, g * 1.16, b * 0.75)
        elif r > g and r > 1.5 * b:
            rgb = (r * 0.85, g * 0.87, b * 1.05)
        else:
            rgb = (r * 0.82 + 7, g * 0.77 + 6, b * 0.64 + 4)
        return tuple((c / 255) ** 2.2 for c in rgb)

    colors = list(map(paint, colors))
    blob = bytearray()
    views = []
    acc = []
    for i, arr in enumerate([pos, norm, colors, idx]):
        fmt = "<H" if i == 3 else "<fff"
        data = b"".join(struct.pack(fmt, *v) for v in arr)
        views.append(
            dict(
                buffer=0,
                byteOffset=len(blob),
                byteLength=len(data),
                target=34963 if i == 3 else 34962,
            )
        )
        acc.append(
            dict(
                bufferView=i,
                componentType=5123 if i == 3 else 5126,
                type="SCALAR" if i == 3 else "VEC3",
                count=len(arr),
            )
        )
        if i == 0:
            acc[0].update(min=list(map(min, zip(*pos))), max=list(map(max, zip(*pos))))
        blob += data
        blob += bytes(-len(blob) % 4)
    assert max(idx)[0] < len(pos) == len(norm) == len(colors)
    gltf = dict(
        asset=dict(version="2.0", copyright="Kenney.nl CC0"),
        scenes=[dict(nodes=[0])],
        scene=0,
        nodes=[dict(name=name, mesh=0)],
        meshes=[
            dict(
                primitives=[
                    dict(attributes=dict(POSITION=0, NORMAL=1, COLOR_0=2), indices=3)
                ]
            )
        ],
        buffers=[dict(byteLength=len(blob))],
        accessors=acc,
        bufferViews=views,
    )
    meta = json.dumps(gltf).encode()
    meta += b" " * (-len(meta) % 4)
    (folder / (name + ".glb")).write_bytes(
        struct.pack(
            "<4sIII4s", b"glTF", 2, len(meta) + len(blob) + 28, len(meta), b"JSON"
        )
        + meta
        + struct.pack("<I4s", len(blob), b"BIN\x00")
        + blob
    )
