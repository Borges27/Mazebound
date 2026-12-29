"""Light version of the creature for when it is seen from far away: same rig, UVs and textures, no hair.
Run from Art/Creature: blender -b Creature.blend --python src/far.py [-- preview]"""
import bpy, os, sys, math
TARGET = {"Body": 2600, "LegsR": 2600, "LegsL": 2600, "Tail": 1900}
def tris(o):
    o.data.calc_loop_triangles(); return len(o.data.loop_triangles)
rig = bpy.data.objects["Rig"]
near = [bpy.data.objects[n] for n in TARGET]
far = []
for o in near:
    c = o.copy(); c.data = o.data.copy(); c.name = "Far" + o.name; c.data.name = c.name
    bpy.context.scene.collection.objects.link(c)
    bpy.context.view_layer.objects.active = c
    d = c.modifiers.new("Decimate", "DECIMATE"); d.ratio = TARGET[o.name] / tris(o); d.use_collapse_triangulate = True
    c.modifiers.move(len(c.modifiers) - 1, 0) # before the armature
    with bpy.context.temp_override(object=c, active_object=c, selected_objects=[c]):
        bpy.ops.object.modifier_apply(modifier="Decimate")
        bpy.ops.object.vertex_group_limit_total(group_select_mode="ALL", limit=4)
        bpy.ops.object.vertex_group_normalize_all(group_select_mode="ALL", lock_active=False)
    loose = sum(1 for v in c.data.vertices if not v.groups)
    print("FAR", c.name, tris(o), "->", tris(c), "unweighted", loose); far.append(c)
if "preview" in sys.argv:
    sc = bpy.context.scene; sc.render.engine = "BLENDER_EEVEE_NEXT"; sc.render.resolution_x, sc.render.resolution_y = 900, 600
    lo = [min((o.matrix_world @ v.co)[i] for o in near for v in o.data.vertices) for i in range(3)]
    hi = [max((o.matrix_world @ v.co)[i] for o in near for v in o.data.vertices) for i in range(3)]
    mid = [(a + b) / 2 for a, b in zip(lo, hi)]; size = max(b - a for a, b in zip(lo, hi))
    from mathutils import Vector
    cam = bpy.data.objects.new("LodCam", bpy.data.cameras.new("LodCam")); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.clip_end = size * 100
    sun = bpy.data.objects.new("LodSun", bpy.data.lights.new("LodSun", "SUN")); sun.data.energy = 3; sun.rotation_euler = (0.8, 0.3, 0.5); sc.collection.objects.link(sun)
    cam.location = Vector(mid) + Vector((1.1, -1.5, 0.5)) * size; cam.rotation_euler = (Vector(mid) - cam.location).to_track_quat("-Z", "Y").to_euler()
    hair = bpy.data.objects["Hair"]
    for label, show, hide in (("near", near + [hair], far), ("far", far, near + [hair])):
        for o in show: o.hide_render = False
        for o in hide: o.hide_render = True
        sc.render.filepath = os.path.abspath(f"out/lod_{label}.png"); bpy.ops.render.render(write_still=True)
for o in bpy.data.objects: o.select_set(o in far or o == rig)
bpy.ops.export_scene.fbx(filepath=os.path.abspath("export/Creature_Far.fbx"), use_selection=True, object_types={"ARMATURE", "MESH"}, apply_scale_options="FBX_SCALE_UNITS", add_leaf_bones=False, bake_anim=False, path_mode="STRIP", embed_textures=False)
