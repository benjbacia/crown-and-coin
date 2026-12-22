"""Shared helpers for the scripted Blender figures (Knight, Pirate...): primitives that melt
together under a voxel remesh, extruded slabs, distance-based bone weights and a turnaround render.

Shapes are written in millimetres (the 3D Builds designs, ~180 mm tall, facing -Y, Z up) and scaled
to game units (0.8 tall) by to_game_units().
"""
import math, os
import bpy
import bmesh
from mathutils import Vector

S = 0.8 / 180.0          # mm -> game units


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(name, rgb, metal=0.0, rough=0.5):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*rgb, 1)
    b.inputs["Metallic"].default_value = metal
    b.inputs["Roughness"].default_value = rough
    return m


M = {"steel": mat("steel", (0.38, 0.41, 0.46), 0.85, 0.42), "cloth": mat("cloth", (0.07, 0.15, 0.45), 0, 0.8),
     "gold": mat("gold", (0.72, 0.56, 0.18), 1.0, 0.4), "mail": mat("mail", (0.23, 0.25, 0.29), 0.8, 0.6),
     "leather": mat("leather", (0.35, 0.22, 0.11), 0, 0.7), "plume": mat("plume", (0.7, 0.07, 0.07), 0, 0.7)}


def ball(c, d):
    bpy.ops.mesh.primitive_uv_sphere_add(location=c, segments=24, ring_count=14)
    o = bpy.context.object
    o.scale = (d[0] / 2, d[1] / 2, d[2] / 2)
    bpy.ops.object.transform_apply(scale=True)
    return o


def limb(points, sizes, step=1.5):
    """Chain of ellipsoids along a polyline; sizes are one diameter per point."""
    out = []
    for i in range(len(points) - 1):
        a, b = Vector(points[i]), Vector(points[i + 1])
        n = max(1, int((b - a).length / step))
        for k in range(n + 1):
            t = k / n
            d = sizes[i] + (sizes[i + 1] - sizes[i]) * t
            out.append(ball(a + (b - a) * t, (d, d, d)))
    return out


def finish(objs, name, material, voxel=1.0, tris=7000):
    """Join, voxel remesh so shapes blend, smooth, decimate, scale to game units."""
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    o = bpy.context.object
    o.name = name
    o.data.remesh_voxel_size = voxel
    bpy.ops.object.voxel_remesh()
    sm = o.modifiers.new("s", "SMOOTH"); sm.iterations = 8; sm.factor = 0.6
    bpy.ops.object.modifier_apply(modifier="s")
    dec = o.modifiers.new("d", "DECIMATE"); dec.ratio = min(1.0, tris / max(1, len(o.data.polygons) * 2))
    bpy.ops.object.modifier_apply(modifier="d")
    bpy.ops.object.shade_smooth()
    o.data.materials.append(material)
    return o


def slab(poly, thick, c, bevel=1.0):
    """Extruded polygon in the XZ plane (u=x, v=z), thin along Y."""
    me = bpy.data.meshes.new("slab"); o = bpy.data.objects.new("slab", me)
    bpy.context.collection.objects.link(o)
    bm = bmesh.new()
    vs = [bm.verts.new((u, -thick / 2, v)) for u, v in poly]
    f = bm.faces.new(vs)
    r = bmesh.ops.extrude_face_region(bm, geom=[f])
    bmesh.ops.translate(bm, vec=(0, thick, 0), verts=[v for v in r["geom"] if isinstance(v, bmesh.types.BMVert)])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free()
    o.location = c
    bpy.context.view_layer.objects.active = o
    bev = o.modifiers.new("b", "BEVEL"); bev.width = bevel; bev.segments = 2
    bpy.ops.object.modifier_apply(modifier="b")
    bpy.ops.object.shade_smooth()
    return o



def to_game_units(objs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
    bpy.ops.object.transform_apply(location=False)
    for o in objs:
        o.scale = (S, S, S); o.location = o.location * S
    bpy.context.view_layer.update()
    for o in objs:
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)


def make_rig(name, bones):
    """bones: list of (name, head_mm, tail_mm, parent). Returns the armature object."""
    bpy.ops.object.armature_add(location=(0, 0, 0))
    rig = bpy.context.object; rig.name = name
    bpy.ops.object.mode_set(mode="EDIT")
    eb = rig.data.edit_bones
    for b in list(eb):
        eb.remove(b)
    for n, a, b, parent in bones:
        e = eb.new(n); e.head, e.tail = Vector(a) * S, Vector(b) * S
        if parent:
            e.parent = eb[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    return rig


def _seg_dist(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / max(ab.length_squared, 1e-12)))
    return (p - (a + ab * t)).length


def weight_by_distance(obj, rig, power=3.0, keep=3):
    """Smooth skin weights: each vertex follows its nearest bones, weighted by 1/distance^power.
    (Blender's heat weighting fails on dense, remeshed figures, so this is the dependable route.)"""
    segs = [(b.name, b.head_local.copy(), b.tail_local.copy()) for b in rig.data.bones
            if not b.name.startswith("weapon")]
    groups = {n: obj.vertex_groups.new(name=n) for n, _, _ in segs}
    for v in obj.data.vertices:
        d = sorted(((_seg_dist(v.co, a, b), n) for n, a, b in segs))[:keep]
        w = [1.0 / (max(dist, 1e-4) ** power) for dist, _ in d]
        tot = sum(w)
        for (dist, n), wi in zip(d, w):
            groups[n].add([v.index], wi / tot, "REPLACE")
    obj.parent = rig
    m = obj.modifiers.new("Armature", "ARMATURE"); m.object = rig


def rigid(o, rig, bonename):
    vg = o.vertex_groups.new(name=bonename)
    vg.add(list(range(len(o.data.vertices))), 1.0, "REPLACE")
    o.parent = rig
    m = o.modifiers.new("Armature", "ARMATURE"); m.object = rig


def render_set(out, name, poses, rig, mid_z=0.4):
    """Renders front (turned 25 deg), side, back, and a posed view. poses: {bone: (rx_deg,)}."""
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"; sc.cycles.device = "CPU"; sc.cycles.samples = 40; sc.cycles.use_denoising = False
    sc.view_settings.view_transform = "Standard"
    sc.render.resolution_x, sc.render.resolution_y = 600, 800
    world = bpy.data.worlds.new("w"); world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (0.2, 0.21, 0.24, 1)
    sc.world = world
    for ln, loc, e in (("key", (1.2, -1.5, 1.6), 60), ("fill", (-1.5, -1.0, 0.8), 25), ("rim", (0, 1.8, 1.2), 40)):
        l = bpy.data.lights.new(ln, "AREA"); l.energy = e; l.size = 1.5
        o = bpy.data.objects.new(ln, l); sc.collection.objects.link(o); o.location = loc
        o.rotation_euler = (Vector((0, 0, mid_z)) - Vector(loc)).to_track_quat("-Z", "Y").to_euler()
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.type = "ORTHO"; cam.data.ortho_scale = 1.0

    def shoot(fname, ang):
        a = math.radians(ang)
        cam.location = (math.sin(a) * 3, -math.cos(a) * 3, mid_z)
        cam.rotation_euler = (math.pi / 2, 0, a)
        sc.render.filepath = os.path.join(out, fname)
        bpy.ops.render.render(write_still=True)

    for view, ang in (("front", 25), ("side", 90), ("back", 180)):
        shoot(f"{name}_{view}.png", ang)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="POSE")
    for n, deg in poses.items():
        pb = rig.pose.bones[n]; pb.rotation_mode = "XYZ"; pb.rotation_euler[0] = math.radians(deg)
    bpy.ops.object.mode_set(mode="OBJECT")
    shoot(f"{name}_posed.png", 60)
