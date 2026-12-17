"""Build R15-named GLB review skins from the shipped contact meshes (NumPy).
Heuristic weights need visual checks for coats, hats and held props before import.
Run from the repo root. The output is a single skinned mesh, not a catalog avatar.
"""
import base64
import json
from pathlib import Path
import struct
import numpy as np

out = Path("build/guide-skins")
out.mkdir(parents=True, exist_ok=True)


def build(index, name):
    raw = base64.b64decode(Path(f"cab/TripoData{index}.luau").read_text().split('"')[1])
    n, faces = struct.unpack_from("<HH", raw)
    data = np.frombuffer(raw, dtype=[("p", "<i2", 3), ("rgb", "u1", 3)], count=n, offset=4)
    points = data["p"].astype(float) / 32000
    colors = (data["rgb"] / 255.0) ** 2.2
    triangles = np.frombuffer(raw, "<u2", offset=4 + 9*n)
    assert triangles.size == faces*3 and triangles.max() < n
    x, y, z = points.T
    # Penny carries a tall headdress and holds her arms closer to the body.
    height = .86 if index == 4 else 1
    width = .71 if index == 4 else 1
    x, y = x / width, y / height
    # Landmarks in units of total model height. Anchor the feet at ground level.
    nodes, pivots = [], []

    def bone(label, parent, pos):
        k = len(nodes)
        offset = np.array(pos, float) * [width, height, 1]
        pivots.append(offset)
        if parent is not None:
            nodes[parent].setdefault("children", []).append(k)
            offset = offset - pivots[parent]
        nodes.append(dict(name=label, translation=offset.tolist()))
        return k

    hips = bone("LowerTorso", None, [0, .49, 0])
    chest = bone("UpperTorso", hips, [0, .57, 0])
    bone("Head", chest, [0, .80, 0])
    for side, sign in [("Left", -1), ("Right", 1)]:
        arm = bone(side+"UpperArm", chest, [.131*sign, .748, 0])
        elbow = bone(side+"LowerArm", arm, [.19*sign, .62, 0])
        bone(side+"Hand", elbow, [.234*sign, .53, 0])
        leg = bone(side+"UpperLeg", hips, [.072*sign, .47, 0])
        knee = bone(side+"LowerLeg", leg, [.084*sign, .264, 0])
        bone(side+"Foot", knee, [.086*sign, .078, 0])

    def fade(a, b, t):
        u = np.clip((t-a)/(b-a), 0, 1)
        return u*u*(3-2*u)

    w = np.zeros((n, 15))
    arms = fade(.11, .16, abs(x) - np.clip(.68-y, 0, .2)*.32)
    arms *= fade(.38, .46, y)*(1-fade(.735, .798, y))
    legs = (1-arms)*(1-fade(.425, .509, y))
    body = 1-arms-legs
    w[:, 0] = body*(1-fade(.53, .615, y))
    w[:, 2] = body*fade(.765, .831, y)
    w[:, 1] = body-w[:, 0]-w[:, 2]
    for start, mask in [(3, x < 0), (9, x >= 0)]:
        for k, total, high, low in [(start, arms, .62, .53), (start+3, legs, .264, .078)]:
            active = total*mask
            w[:, k] = active*fade(high-.034, high+.034, y)
            w[:, k+2] = active*(1-fade(low-.025, low+.025, y))
            w[:, k+1] = active-w[:, k]-w[:, k+2]
    joints = np.argsort(-w, axis=1)[:, :4]
    weights = np.take_along_axis(w, joints, axis=1)
    joints[weights <= 0] = 0
    weights = np.maximum(weights, 0)
    weights /= weights.sum(axis=1, keepdims=True)
    assert np.isfinite(weights).all() and np.allclose(weights.sum(axis=1), 1)
    inv = np.tile(np.eye(4), (15, 1, 1))
    inv[:, 3, :3] = -np.array(pivots)
    buf, views, access = bytearray(), [], []

    def add(a, kind, comp=5126, bounds=False):
        a = np.ascontiguousarray(a, dtype="<f4" if comp == 5126 else "<u2")
        buf.extend(bytes(-len(buf) % 4))
        views.append(dict(buffer=0, byteOffset=len(buf), byteLength=a.nbytes))
        buf.extend(a.tobytes())
        entry = dict(bufferView=len(views)-1, componentType=comp, count=len(a), type=kind)
        if bounds:
            entry.update(min=a.min(axis=0).tolist(), max=a.max(axis=0).tolist())
        access.append(entry)
        return len(access)-1

    attrs = dict(POSITION=add(points, "VEC3", bounds=True), COLOR_0=add(colors, "VEC3"),
                 JOINTS_0=add(joints, "VEC4", 5123), WEIGHTS_0=add(weights, "VEC4"))
    prim = dict(attributes=attrs, indices=add(triangles, "SCALAR", 5123), material=0)
    for view in views[:-1]:
        view["target"] = 34962
    views[-1]["target"] = 34963
    skin = dict(joints=list(range(15)), skeleton=0, inverseBindMatrices=add(inv, "MAT4"))
    nodes.append(dict(name=name, mesh=0, skin=0))
    time = add(np.array([[0], [1.6], [3.2]]), "SCALAR", bounds=True)
    rot = add([[0, 0, 0, 1], [.01399954, 0, 0, .999902], [0, 0, 0, 1]], "VEC4")
    clip = dict(name="Idle", samplers=[dict(input=time, output=rot)],
                channels=[dict(sampler=0, target=dict(node=chest, path="rotation"))])
    doc = dict(asset=dict(version="2.0"), scene=0, scenes=[dict(nodes=[0, 15])],
               nodes=nodes, meshes=[dict(primitives=[prim])], skins=[skin], animations=[clip],
               materials=[dict(doubleSided=True, pbrMetallicRoughness=dict(metallicFactor=0))],
               buffers=[dict(byteLength=len(buf))], bufferViews=views, accessors=access)
    js = json.dumps(doc).encode()
    js += b" " * (-len(js) % 4)
    payload = struct.pack("<4sIII4s", b"glTF", 2, 28+len(js)+len(buf), len(js), b"JSON")
    payload += js + struct.pack("<II", len(buf), 0x004e4942) + buf
    (out / (name+".glb")).write_bytes(payload)
    print(name, n, faces, "joints in use", int((w.sum(axis=0) > 0).sum()))


for i, actor in enumerate(["Vale", "Rook", "Sable", "Kit", "Penny"]):
    build(i, actor)
