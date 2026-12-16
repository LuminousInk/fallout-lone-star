"""Blender 5.3, headless. First run lune run tests/ironhide-kit <temp>/ironhide-poses.json.
Then run blender -b -P scripts/ironhide-review.py -- <temp>/ironhide-poses.json <preview>.jpg.
No mesh downloads. Ellipsoids visualize posed MeshPart dimensions, not art assets.
"""
import json
import math
import sys
from pathlib import Path
import bpy
from mathutils import Matrix

source, destination = sys.argv[sys.argv.index("--") + 1:]
poses = json.loads(Path(source).read_text())
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.engine = "CYCLES"
sc.cycles.samples = 8
sc.cycles.use_denoising = True
sc.render.resolution_x, sc.render.resolution_y = 1280, 720
sc.render.resolution_percentage = 100
sc.render.image_settings.file_format = "JPEG"
sc.render.image_settings.quality = 94
sc.render.filepath = destination
sc.world = bpy.data.worlds.new("Stage")
sc.world.color = (.04,.065,.085)
sc.view_settings.view_transform = "AgX"
sc.view_settings.look = "AgX - Medium High Contrast"

def material(name, color, metal=0, luminous=False):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    shader = m.node_tree.nodes.get("Principled BSDF")
    rgba = (*color, 1)
    shader.inputs["Base Color"].default_value = rgba
    shader.inputs["Roughness"].default_value = .45
    shader.inputs["Metallic"].default_value = metal
    if luminous:
        shader.inputs["Emission Color"].default_value = rgba
        shader.inputs["Emission Strength"].default_value = 1.2
    return m

clay = material("Ceramic", (.43,.47,.49),.2)
core = material("Chassis", (.11,.18,.24),.35)
rust = material("Plates", (.65,.175,.036),.45)
ink = material("Ink", (.78,.82,.85), luminous=True)
gold = material("Legend", (1,.45,.10), luminous=True)
paper = material("Matte", (.009,.017,.027))
face = (math.pi/2,0,0)
bpy.ops.object.camera_add(location=(0,-50,7.4), rotation=face)
cam = sc.camera = bpy.context.object
cam.data.type = "ORTHO"
cam.data.ortho_scale = 35
bpy.ops.mesh.primitive_plane_add(size=80,location=(0,15,7),rotation=face)
bpy.context.object.data.materials.append(paper)
for pos,target,power,color,width in [
    ((-10,-9,16),(0,0,5),4500,(1,.83,.65),10),
    ((12,-11,13),(9,0,4),3100,(.68,.83,1),9),
    ((-2,0.6,16),(0,0,2),5700,(.67,.81,1),12),
]:
    bpy.ops.object.light_add(type="AREA", location=pos)
    lamp = bpy.context.object
    lamp.rotation_euler = (Matrix.Translation(target).translation - lamp.location).to_track_quat("-Z","Y").to_euler()
    lamp.data.energy, lamp.data.color, lamp.data.size = power, color, width

font = bpy.data.fonts.load("C:/Windows/Fonts/consola.ttf")
def text(body,x,z,size,mat=ink,align="LEFT"):
    bpy.ops.object.text_add(location=(x,-6,z),rotation=face)
    obj=bpy.context.object
    obj.data.font=font
    obj.data.body, obj.data.size, obj.data.align_x = body, size, align
    obj.data.materials.append(mat)

text("LONE STAR   /   IRONHIDE GAITS", -16.25, 15.35, 1.05)
text("OFFLINE RIG STUDY   /   60 Hz", 16.15, 15.38, .58, gold, "RIGHT")
text("One second into an 8-stud walk   /   Joint transforms with proxy volumes   /   Orange marks salvage armor", -16.25,-1.63,.52)
bpy.ops.mesh.primitive_cube_add(location=(0,-5,14.77), scale=(16.2,.01,.018))
bpy.context.object.data.materials.append(rust)
axes = Matrix.Rotation(math.pi/2,4,"X")
for i,role in enumerate(["Runner","Scrapper","Wrecker","Brute","Colossus","Bullhorn"]):
    x = (-14.5, -10.15, -5.50, -0.45, 5.55, 12.45)[i]
    text(role.upper(),x,-.56,.64,gold,"CENTER")
    for piece in poses[role]:
        n = piece["name"]
        v = piece["cf"]
        tr = Matrix.Translation(v[:3]) @ Matrix((v[3:6],v[6:9],v[9:12])).to_4x4()
        armor=n.startswith("Salvage")
        if armor:
            bpy.ops.mesh.primitive_cube_add(size=1)
            edge=bpy.context.object.modifiers.new("Rounded edges","BEVEL")
            edge.width,edge.segments=.105,3
            mat=rust
        else:
            bpy.ops.mesh.primitive_uv_sphere_add(segments=28,ring_count=18,radius=.5)
            bpy.ops.object.shade_smooth()
            mat=core if "Lower" in n or "Foot" in n or "Hand" in n else clay
        obj=bpy.context.object
        obj.name=role+" "+n
        obj.data.materials.append(mat)
        obj.matrix_world=Matrix.Translation((x,0,.25)) @ Matrix.Rotation(1.04,4,"Z") @ axes @ tr
        obj.scale=piece["size"]
bpy.ops.render.render(write_still=True)
