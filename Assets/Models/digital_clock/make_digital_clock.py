import bpy
import math
import os

OUT_DIR = os.path.dirname(os.path.abspath(__file__))
GLB_PATH = os.path.join(OUT_DIR, "digital_clock.glb")
BLEND_PATH = os.path.join(OUT_DIR, "digital_clock.blend")

TILT_DEGREES = -12.0
BODY_LOCATION = (0.0, 0.015, 0.0895)


def clear_scene():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for block in (bpy.data.meshes, bpy.data.materials, bpy.data.cameras, bpy.data.lights):
        for item in list(block):
            if item.users == 0:
                block.remove(item)


def make_material(name, color, metallic=0.0, roughness=0.5, emission=None, emission_strength=0.0):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Metallic"].default_value = metallic
    bsdf.inputs["Roughness"].default_value = roughness
    if emission is not None:
        bsdf.inputs["Emission Color"].default_value = (*emission, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def add_box(name, size, location, material):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=location)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(material)
    return obj


def add_cylinder(name, radius, depth, location, rotation, material, vertices=32):
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=vertices, radius=radius, depth=depth, location=location, rotation=rotation
    )
    obj = bpy.context.active_object
    obj.name = name
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    obj.data.materials.append(material)
    return obj


def union(parts, name):
    base = parts[0]
    base.name = name
    bpy.context.view_layer.objects.active = base
    for other in parts[1:]:
        mod = base.modifiers.new(name="Union", type="BOOLEAN")
        mod.operation = "UNION"
        mod.solver = "EXACT"
        mod.object = other
        bpy.ops.object.modifier_apply(modifier=mod.name)
        bpy.data.objects.remove(other, do_unlink=True)
    return base


def bevel(obj, width=0.003, segments=3):
    bpy.context.view_layer.objects.active = obj
    mod = obj.modifiers.new(name="Bevel", type="BEVEL")
    mod.width = width
    mod.segments = segments
    mod.limit_method = "ANGLE"
    mod.angle_limit = math.radians(40.0)
    bpy.ops.object.modifier_apply(modifier=mod.name)


def set_origin_to_world(obj):
    bpy.context.scene.cursor.location = (0.0, 0.0, 0.0)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")


def place_body_part(obj, location=BODY_LOCATION, tilt=TILT_DEGREES):
    set_origin_to_world(obj)
    obj.rotation_euler = (math.radians(tilt), 0.0, 0.0)
    obj.location = location
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)


def main():
    clear_scene()

    shell = make_material("ClockShell", (0.012, 0.014, 0.017), metallic=0.35, roughness=0.32)
    bezel = make_material("ClockBezel", (0.04, 0.045, 0.052), metallic=0.55, roughness=0.24)
    base_mat = make_material("ClockBase", (0.008, 0.009, 0.011), metallic=0.2, roughness=0.45)
    button = make_material("ClockButton", (0.02, 0.022, 0.026), metallic=0.45, roughness=0.3)
    led = make_material(
        "ClockLed",
        (0.35, 0.01, 0.005),
        metallic=0.0,
        roughness=0.2,
        emission=(1.0, 0.03, 0.01),
        emission_strength=4.0,
    )

    body = add_box("BodyCore", (0.28, 0.15, 0.17), (0.0, 0.0, 0.0), shell)
    top_bar = add_box("TopBar", (0.28, 0.012, 0.014), (0.0, -0.078, 0.067), bezel)
    bottom_bar = add_box("BottomBar", (0.28, 0.012, 0.014), (0.0, -0.078, -0.067), bezel)
    left_bar = add_box("LeftBar", (0.014, 0.012, 0.14), (-0.127, -0.078, 0.0), bezel)
    right_bar = add_box("RightBar", (0.014, 0.012, 0.14), (0.127, -0.078, 0.0), bezel)

    body = union([body, top_bar, bottom_bar, left_bar, right_bar], "ClockBody")
    bevel(body, width=0.003, segments=3)
    place_body_part(body)

    cut = add_box("FootCut", (0.5, 0.5, 0.2), (0.0, 0.0, 0.0215 - 0.1), shell)
    mod = body.modifiers.new(name="FootCut", type="BOOLEAN")
    mod.operation = "DIFFERENCE"
    mod.solver = "EXACT"
    mod.object = cut
    bpy.ops.object.select_all(action="DESELECT")
    body.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.data.objects.remove(cut, do_unlink=True)

    base = add_box("ClockBase", (0.30, 0.19, 0.022), (0.0, 0.0, 0.011), base_mat)
    bevel(base, width=0.004, segments=3)
    set_origin_to_world(base)

    for index, x in enumerate((-0.08, 0.08)):
        cap = add_cylinder(
            "Button%d" % (index + 1),
            0.009,
            0.009,
            (x, 0.0, 0.089),
            (0.0, 0.0, 0.0),
            button,
            vertices=32,
        )
        bevel(cap, width=0.0015, segments=2)
        place_body_part(cap)

    led_obj = add_cylinder(
        "StatusLed",
        0.004,
        0.003,
        (0.115, -0.0855, -0.067),
        (math.radians(90.0), 0.0, 0.0),
        led,
        vertices=24,
    )
    place_body_part(led_obj)

    try:
        bpy.ops.object.select_all(action="DESELECT")
        body.select_set(True)
        bpy.context.view_layer.objects.active = body
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(30.0))
    except Exception as exc:
        print("smooth shading unavailable:", exc)

    bpy.ops.object.select_all(action="SELECT")
    bpy.context.view_layer.objects.active = body

    bpy.ops.export_scene.gltf(
        filepath=GLB_PATH,
        export_format="GLB",
        use_selection=True,
        export_apply=True,
    )
    bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)

    tilt = math.radians(TILT_DEGREES)
    local_screen = (0.0, -0.0765, 0.0)
    rotated_y = local_screen[1] * math.cos(tilt) - local_screen[2] * math.sin(tilt)
    rotated_z = local_screen[1] * math.sin(tilt) + local_screen[2] * math.cos(tilt)
    world_y = BODY_LOCATION[1] + rotated_y
    world_z = BODY_LOCATION[2] + rotated_z
    print("GLB:", GLB_PATH)
    print("BLEND:", BLEND_PATH)
    print("screen blender world:", (0.0, round(world_y, 6), round(world_z, 6)))
    print("screen godot local:", (0.0, round(world_z, 6), round(-world_y, 6)))
    for obj in bpy.context.scene.objects:
        if obj.type == "MESH":
            print("object", obj.name, "dims", tuple(round(v, 4) for v in obj.dimensions))


main()
