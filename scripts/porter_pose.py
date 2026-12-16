"""Two-bone reach on the Rocketbox walk. Coordinates in Blender metres."""
import math
import bpy
from mathutils import Matrix, Vector


def pose(rig, role, phase):
    world = rig.matrix_world
    inv = world.inverted()
    bones = rig.pose.bones
    root_y = 1.213 * (1-phase) if role == "carry" else 0
    for side, sign in (("Left", 1), ("Right", -1)):
        arm, fore, hand = [bones["mixamorig:"+side+k] for k in ("Arm", "ForeArm", "Hand")]
        a, b, c = [world @ bone.head for bone in (arm, fore, hand)]
        hand_rest = world @ hand.matrix
        # Palms face one another. The thumbs turn up with the load.
        roll = Matrix.Rotation(-math.pi / 2, 4, "X")
        wrist = Vector((sign*.286, root_y-.31, 1.14))
        if role == "sort":
            swing = sign * math.sin(phase * 2 * math.pi)
            wrist += Vector((-sign*.125, -.02-.060*swing, .06*swing))
        axis = (wrist-a).normalized()
        pole = Vector((sign*.46, .8, -1))
        pole = (pole - axis*pole.dot(axis)).normalized()
        u, v, d = (b-a).length, (c-b).length, (wrist-a).length
        assert abs(u-v) < d < u+v, (side, d, u+v)
        reach = (u*u - v*v + d*d) / (2*d)
        elbow = a + axis*reach + pole*math.sqrt(u*u-reach*reach)
        for bone, child, target in ((arm, fore, elbow), (fore, hand, wrist)):
            start = world @ bone.head
            change = (world @ child.head-start).rotation_difference(target-start)
            mat = change.to_matrix().to_4x4() @ world @ bone.matrix
            mat.translation = start
            bone.matrix = inv @ mat
            bpy.context.view_layer.update()
        aim = roll @ hand_rest
        aim.translation = wrist
        assert (world @ hand.head-wrist).length < .002
        hand.matrix = inv @ aim
        bpy.context.view_layer.update()
