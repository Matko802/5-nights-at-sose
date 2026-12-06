import bpy
import math
import os

OUT_DIR = os.path.dirname(os.path.abspath(__file__))
GLB_PATH = os.path.join(OUT_DIR, "flashlight.glb")
BLEND_PATH = os.path.join(OUT_DIR, "flashlight.blend")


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


def add_cylinder(name, radius, depth, location, material, vertices=48):
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=vertices,
        radius=radius,
        depth=depth,
        location=location,
        rotation=(math.radians(90.0), 0.0, 0.0),
    )
    obj = bpy.context.active_object
    obj.name = name
    obj.data.materials.append(material)
    return obj


def add_cone(name, radius_front, radius_back, depth, location, material, vertices=48):
    bpy.ops.mesh.primitive_cone_add(
        vertices=vertices,
        radius1=radius_front,
        radius2=radius_back,
        depth=depth,
        location=location,
        rotation=(math.radians(90.0), 0.0, 0.0),
    )
    obj = bpy.context.active_object
    obj.name = name
    obj.data.materials.append(material)
    return obj


def add_torus(name, major_radius, minor_radius, location, material):
    bpy.ops.mesh.primitive_torus_add(
        major_radius=major_radius,
        minor_radius=minor_radius,
        major_segments=48,
        minor_segments=12,
        location=location,
        rotation=(math.radians(90.0), 0.0, 0.0),
    )
    obj = bpy.context.active_object
    obj.name = name
    obj.data.materials.append(material)
    return obj


def add_box(name, size, location, material):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=location)
    obj = bpy.context.active_object
    obj.name = name
    obj.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(material)
    bevel(obj, width=0.0015, segments=2)
    return obj


def bevel(obj, width=0.0015, segments=2):
    bpy.context.view_layer.objects.active = obj
    mod = obj.modifiers.new(name="Bevel", type="BEVEL")
    mod.width = width
    mod.segments = segments
    mod.limit_method = "ANGLE"
    mod.angle_limit = math.radians(40.0)
    bpy.ops.object.modifier_apply(modifier=mod.name)


def add_lens(material):
    bpy.ops.mesh.primitive_uv_sphere_add(
        segments=48,
        ring_count=24,
        radius=1.0,
        location=(0.0, 0.18, 0.0),
    )
    obj = bpy.context.active_object
    obj.name = "Lens"
    obj.scale = (0.028, 0.010, 0.028)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(material)
    return obj


def main():
    clear_scene()

    body_mat = make_material("FlashlightBody", (0.16, 0.17, 0.19), metallic=0.65, roughness=0.32)
    grip_mat = make_material("FlashlightGrip", (0.025, 0.027, 0.03), metallic=0.05, roughness=0.85)
    steel_mat = make_material("FlashlightSteel", (0.52, 0.54, 0.58), metallic=0.9, roughness=0.22)
    lens_mat = make_material(
        "FlashlightLens",
        (1.0, 0.72, 0.34),
        metallic=0.0,
        roughness=0.08,
        emission=(1.0, 0.56, 0.18),
        emission_strength=4.0,
    )
    switch_mat = make_material(
        "FlashlightSwitch",
        (0.42, 0.035, 0.025),
        metallic=0.15,
        roughness=0.45,
        emission=(0.7, 0.02, 0.01),
        emission_strength=0.5,
    )

    body = add_cylinder("Body", 0.019, 0.25, (0.0, -0.015, 0.0), body_mat)
    tail = add_cylinder("TailCap", 0.021, 0.022, (0.0, -0.149, 0.0), grip_mat)
    head = add_cone("Head", 0.034, 0.019, 0.075, (0.0, 0.14, 0.0), body_mat)
    bezel = add_torus("Bezel", 0.034, 0.003, (0.0, 0.178, 0.0), steel_mat)
    tail_ring = add_torus("TailRing", 0.021, 0.002, (0.0, -0.161, 0.0), steel_mat)
    lens = add_lens(lens_mat)

    rings = []
    for index, y in enumerate((-0.118, -0.089, -0.06, -0.031, -0.002)):
        rings.append(add_torus("GripRing%d" % (index + 1), 0.0205, 0.0022, (0.0, y, 0.0), grip_mat))

    switch = add_box("Switch", (0.012, 0.03, 0.008), (0.0, -0.03, 0.0215), switch_mat)
    clip = add_box("Clip", (0.006, 0.1, 0.003), (0.0, -0.058, -0.023), steel_mat)

    parts = [body, tail, head, bezel, tail_ring, lens, switch, clip] + rings
    bpy.ops.object.select_all(action="DESELECT")
    for obj in parts:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.join()
    model = bpy.context.active_object
    model.name = "FlashlightModel"
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    bpy.context.scene.cursor.location = (0.0, 0.0, 0.0)
    bpy.ops.object.origin_set(type="ORIGIN_CURSOR")

    try:
        bpy.ops.object.shade_smooth_by_angle(angle=math.radians(35.0))
    except Exception as exc:
        print("smooth shading unavailable:", exc)

    bpy.ops.object.select_all(action="DESELECT")
    model.select_set(True)
    bpy.context.view_layer.objects.active = model

    bpy.ops.export_scene.gltf(
        filepath=GLB_PATH,
        export_format="GLB",
        use_selection=True,
        export_apply=True,
    )
    bpy.ops.wm.save_as_mainfile(filepath=BLEND_PATH)

    print("GLB:", GLB_PATH)
    print("BLEND:", BLEND_PATH)
    print("dimensions:", tuple(round(v, 4) for v in model.dimensions))
    print("materials:", [mat.name for mat in model.data.materials])


main()
