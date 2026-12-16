"""Blender 5.3 -b --factory-startup --disable-autoexec --python-exit-code 1 -P scripts/retarget-farmer.py
Quaternius CC0 models from docs/field-cast.json and docs/npc-sources.json.
Only the original farmer meshes are exported. Motion comes from Worker_Male.
"""
import math
import json
from pathlib import Path
import bpy
from mathutils import Vector, Quaternion

BUILD = Path(__file__).resolve().parents[1] / "build"
OUT = BUILD / "farmer-motion"
OUT.mkdir(exist_ok=True)
FILE = OUT / "Farmer.glb"
CLIPS = ("Idle", "Walk")
bpy.ops.wm.read_factory_settings(use_empty=True)


def load(path):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(path))
    objs = set(bpy.data.objects) - before
    return next(o for o in objs if o.type == 'ARMATURE'), [
        o for o in objs if o.type == 'MESH' and o.name.startswith('Farmer_')]


def points(meshes):
    graph = bpy.context.evaluated_depsgraph_get()
    return [m.matrix_world @ v.co for obj in meshes for m in [obj.evaluated_get(graph)]
            for v in m.data.vertices]


def play(rig, action):
    ad = rig.animation_data_create()
    ad.use_nla = False
    ad.action = action
    ad.action_slot = action.slots[0]


def rest(rig, bone):
    return rig.matrix_world @ rig.data.bones[bone].matrix_local


def plant(rig, side, phase):
    # The donor's shorter shins left the swinging foot on the floor.
    # Solve the farmer's two leg segments in world space, with level boots
    # and a forward knee pole. Keep donor hip, spine, arm and head motion.
    a, b, c = [rest(rig, part + side).translation for part in ('UpperLeg', 'LowerLeg', 'Foot')]
    t = phase * 2
    swing = max(0, t - 1)
    along = min(1, t) - swing * swing * (3 - 2 * swing)
    target = c + Vector((0, .60 * (along - .5), .14 * math.sin(math.pi * swing) ** 2))
    hip = a + Vector((0, 0, -.072 + .035 * math.sin(math.pi * t) ** 2))
    line = target - hip
    d = line.length
    axis = line.normalized()
    pole = Vector((0, -1, 0))
    pole = (pole - axis * pole.dot(axis)).normalized()
    u, v = (b-a).length, (c-b).length
    assert abs(u-v) < d < u+v
    reach = (u*u - v*v + d*d)/(2*d)
    knee = hip + axis*reach + pole*math.sqrt(u*u - reach*reach)
    return {'UpperLeg'+side: (b-a).rotation_difference(knee-hip),
            'LowerLeg'+side: (c-b).rotation_difference(target-knee),
            'Foot'+side: Quaternion()}


def transfer(src, dst, meshes):
    scene = bpy.context.scene
    # A world-space change from rest preserves the target's local bone axes
    # even on differently rolled wrists and independently animated feet.
    for name in CLIPS:
        action = bpy.data.actions[name]
        play(src, action)
        dst.animation_data_create().action = None
        previous = {}
        for frame in range(round(action.frame_range[0]), round(action.frame_range[1])+1):
            scene.frame_set(frame)
            rotations = {}
            legs = {}
            if name == 'Walk':
                start, end = action.frame_range
                phase = (frame - start)/(end - start)
                legs.update(plant(dst, '.R', phase % 1))
                legs.update(plant(dst, '.L', (phase + .5) % 1))
            for b in dst.pose.bones:
                key = b.name.replace("Hand.", "Fist.")
                if key not in src.pose.bones:
                    change = rotations[b.parent.name] if b.parent else Quaternion()
                else:
                    pose = src.matrix_world @ src.pose.bones[key].matrix
                    change = pose.to_quaternion() @ rest(src, key).to_quaternion().inverted()
                if b.name in legs:
                    change = legs[b.name]
                rotations[b.name] = change
                parent = rotations[b.parent.name] if b.parent else Quaternion()
                local = rest(dst, b.name).to_quaternion()
                q = local.inverted() @ parent.inverted() @ change @ local
                if b.name in previous and q.dot(previous[b.name]) < 0:
                    q.negate()
                previous[b.name] = q
                b.rotation_mode = 'QUATERNION'
                b.rotation_quaternion = q
                b.keyframe_insert("rotation_quaternion", frame=frame)
            root = dst.pose.bones['Root']
            root.location = (0, 0, 0)
            bpy.context.view_layer.update()
            floor = min(p.z for p in points(meshes))
            root.location = rest(dst, 'Root').to_3x3().inverted() @ Vector((0,0,-floor))
            root.keyframe_insert("location", frame=frame)
        action.name = "Donor_" + name
        take = dst.animation_data.action
        take.name = name
        take.use_fake_user = True


source, _ = load(BUILD / 'npc-scout-1216/Worker_Male.glb')
target, parts = load(BUILD / 'field-cast/modular_men-Farmer.glb')
assert len(parts) == 4
transfer(source, target, parts)
for action in list(bpy.data.actions):
    if action.name not in CLIPS:
        bpy.data.actions.remove(action)
bpy.ops.object.select_all(action='DESELECT')
for obj in [target, *parts]:
    obj.select_set(True)
bpy.context.view_layer.objects.active = target
bpy.ops.export_scene.gltf(filepath=str(FILE), use_selection=True, export_animation_mode='ACTIONS',
                          export_current_frame=False, export_force_sampling=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
rig, parts = load(FILE)
scene = bpy.context.scene
print("ACTIONS", [a.name for a in bpy.data.actions])
assert len(parts) == 4 and set(bpy.data.actions.keys()) == set(CLIPS)
stats = {}
for name in CLIPS:
    action = bpy.data.actions[name]
    play(rig, action)
    start, end = map(round, action.frame_range)
    samples = []
    for f in range(start, end+1):
        scene.frame_set(f)
        pts = points(parts)
        assert abs(min(p.z for p in pts)) < .002
        samples.append(pts)
    motion = max((a-b).length for sample in samples for a,b in zip(sample, samples[0]))
    assert motion > .001
    print('SEAM',name,max((a-b).length for a,b in zip(samples[0],samples[-1])))
    stats[name] = dict(frames=len(samples), movement=round(motion, 5))
    print('CHECK', name, stats[name])

(OUT/'checks.json').write_text(json.dumps(stats, indent=2))

# Render independent frames from the imported GLB to inspect hand orientation and feet.
scene.render.engine='CYCLES'
scene.cycles.samples=4
scene.cycles.use_denoising=True
scene.world=bpy.data.worlds.new('sky')
scene.world.color=(.18,.23,.29)
scene.render.resolution_x=384
scene.render.resolution_y=512
scene.render.resolution_percentage=100
bpy.ops.object.camera_add(location=(0,-5,1),rotation=(math.pi/2,0,0))
scene.camera=bpy.context.object
scene.camera.data.type='ORTHO'
scene.camera.data.ortho_scale=2.35
for xyz,power in [((-3,-4,4),450),((3,-3,2),250),((0,3,5),600)]:
    bpy.ops.object.light_add(type='AREA',location=xyz)
    lamp=bpy.context.object
    lamp.rotation_euler=(Vector((0,0,1))-lamp.location).to_track_quat('-Z','Y').to_euler()
    lamp.data.energy=power
    lamp.data.size=4
for name, angle in zip(CLIPS,(.16,1.05)):
    play(rig,bpy.data.actions[name])
    scene.frame_set(round(bpy.data.actions[name].frame_range[0]))
    scene.camera.location=(5*math.sin(angle),-5*math.cos(angle),1)
    scene.camera.rotation_euler.z=angle
    scene.render.filepath=str(OUT/(name+'.png'))
    bpy.ops.render.render(write_still=True)
