"""Convert downloaded Rocketbox profession rigs to textured GLBs for offline review."""
from pathlib import Path
import json
import shutil
import bpy

root = Path(__file__).resolve().parents[1] / "build/rocketbox-professions"
out = root / "Studio"
out.mkdir(exist_ok=True)
shutil.copyfile(root / "LICENSE.md", out / "LICENSE.md")


def convert(path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=str(path), use_image_search=False, use_anim=False)
    textures = {p.name.lower(): p for p in path.parents[1].glob("Textures/*.tga")}
    for mat in bpy.data.materials:
        tree = mat.node_tree
        sources = [Path(n.image.filepath.replace(chr(92), "/")).name.lower()
                   for n in tree.nodes if n.type == "TEX_IMAGE" and n.image]
        color = next((textures[s] for s in sources if s in textures), None)
        if not color:
            raise ValueError((mat.name, sources, list(textures)))
        tree.nodes.clear()
        shader = tree.nodes.new("ShaderNodeBsdfPrincipled")
        shader.inputs["Roughness"].default_value = 0.8
        tex = tree.nodes.new("ShaderNodeTexImage")
        tex.image = bpy.data.images.load(str(color), check_existing=True)
        tex.image.name = color.stem
        w, h = tex.image.size
        if max(w, h) > 1024:
            tex.image.scale(round(w * 1024 / max(w, h)), round(h * 1024 / max(w, h)))
        tree.links.new(tex.outputs["Color"], shader.inputs["Base Color"])
        if "opacity" in color.stem:
            tree.links.new(tex.outputs["Alpha"], shader.inputs["Alpha"])
        tree.links.new(shader.outputs[0], tree.nodes.new("ShaderNodeOutputMaterial").inputs[0])
    target = out / (path.stem + ".glb")
    bpy.ops.export_scene.gltf(filepath=str(target), export_format="GLB", export_image_format="AUTO",
                              export_animations=False, export_yup=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(target), disable_bone_shape=True)
    rig, = [o for o in bpy.context.scene.objects if o.type == "ARMATURE"]
    parts = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    assert parts and all(o.find_armature() == rig for o in parts)
    for hand in ("Bip01 L Hand", "Bip01 R Hand"):
        assert hand in rig.data.bones
        assert any(g.weight > 0.01 for o in parts for v in o.data.vertices for g in v.groups
                   if o.vertex_groups[g.group].name == hand)
    assert all(any(n.type == "TEX_IMAGE" and n.image and n.image.size[0] > 0
                   for n in m.node_tree.nodes) for m in bpy.data.materials)
    return dict(model=path.stem, bones=len(rig.data.bones), materials=len(bpy.data.materials),
                triangles=sum(len(o.data.loop_triangles) for o in parts))


results = []
for model in sorted(root.glob("*/Export/*.fbx")):
    try:
        results.append(convert(model))
    except Exception as exc:
        print("FAILED", model.name, repr(exc))
(out / "checks.json").write_text(json.dumps(results, indent=2))
print("Checked", len(results), "profession rigs")
assert len(results) == 12
