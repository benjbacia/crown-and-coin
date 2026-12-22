"""Scripted Blender build of the Knight: the veteran figure designed in 3D Builds, as a rigged game model.

Each colour group is a union of ellipsoids and limbs, voxel-remeshed so the joins melt together, then
smoothed and decimated. Body pieces get distance-based bone weights; shield, plume, belt and tabard follow one
bone. The armature uses HeroRig's bone names. Everything is scaled to game units (0.8 tall).

Usage:  python3 tools/blender/build_knight.py [out_dir]     (needs `pip install bpy`)
Writes: <out_dir>/knight_bpy.glb, knight_front/side/back/posed.png
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from figure_lib import *

OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/knight_bpy"
os.makedirs(OUT, exist_ok=True)
reset()
M = {"steel": mat("steel", (0.30, 0.33, 0.38), 0.85, 0.45), "cloth": mat("cloth", (0.05, 0.11, 0.40), 0, 0.8),
     "gold": mat("gold", (0.60, 0.45, 0.12), 1.0, 0.4), "mail": mat("mail", (0.14, 0.15, 0.18), 0.8, 0.6),
     "leather": mat("leather", (0.25, 0.14, 0.07), 0, 0.7), "plume": mat("plume", (0.5, 0.04, 0.04), 0, 0.7)}

# ---------------- armour (steel): the veteran design from 3D Builds ----------------
arm_parts = []
for s in (1, -1):
    arm_parts.append(ball((11 * s, -5, 6), (18, 30, 14)))                              # sabatons
    arm_parts += limb([(11 * s, 0, 10), (12.5 * s, -1, 46)], [16, 21])                 # greaves
    arm_parts.append(ball((13 * s, -4, 51), (23, 20, 22)))                             # poleyns
    arm_parts.append(ball((14 * s, -9, 50), (19, 6, 13)))                              # knee fans
    arm_parts += limb([(13 * s, 0, 54), (12 * s, 1, 90)], [24, 30])                    # cuisses
    arm_parts.append(ball((35 * s, 0, 135), (30, 28, 20)))                             # pauldrons, two layers
    arm_parts.append(ball((36 * s, -1, 130), (35, 31, 8)))
arm_parts += [ball((0, 2, 95), (52, 36, 22)),
              ball((0, -3, 100), (52, 38, 6)), ball((0, -3, 94), (54, 40, 6)), ball((0, -3, 88), (56, 42, 6)),   # fauld
              ball((0, -1, 118), (58, 38, 46)), ball((0, -6, 122), (50, 32, 34)),                                  # chest
              ball((0, -10, 122), (4, 6, 40)), ball((0, 7, 128), (46, 28, 28)),                                    # ridge, hunch
              ball((0, -7, 154), (32, 34, 36)), ball((0, -9, 146), (30, 30, 20)),                                  # helm, bevor
              ball((0, -19, 157), (26, 6, 5)), ball((0, -6, 172), (4, 30, 8)),                                     # brow and crown ridges
              ball((-13, -20, 120), (12, 5, 10))]                                                                  # repair plate
arm_parts += limb([(0, -2, 134), (0, -4, 143)], [26, 24])                              # gorget
arm_parts += limb([(37, 0, 130), (43, -1, 112), (35, -17, 108)], [18, 15, 13])         # shield arm (+X)
arm_parts += [ball((44, 1, 112), (19, 18, 19)), ball((35, -19, 108), (14, 13, 13))]
arm_parts += [ball((x, -25.2, 109), (5, 5, 5)) for x in (31, 35, 39)]                  # knuckles
arm_parts += limb([(-37, 0, 130), (-43, 1, 110), (-41, -5, 96)], [18, 15, 13])         # empty arm
arm_parts += [ball((-44, 2, 110), (19, 18, 19)), ball((-41, -6, 91), (14, 14, 14))]
arm_parts += [ball((x, -12, 92), (4.5, 4.5, 4.5)) for x in (-44, -41, -38, -35)]
for p in ((27, -9, 133), (31, -12, 132), (36, -12.5, 131), (41, -10, 131), (44, -5, 131)):  # pauldron rivets
    for s in (1, -1):
        arm_parts.append(ball((p[0] * s, p[1], p[2]), (2.4, 2.4, 2.4)))
for p in ((-8, -19.5, 128), (8, -19.5, 128), (-15, -18, 112), (15, -18, 112),
          (-17, -22, 123), (-9, -22, 123), (-17, -22, 117), (-9, -22, 117)):             # breastplate rivets
    arm_parts.append(ball(p, (2.0, 2.0, 2.0)))
armour = finish(arm_parts, "armour", M["steel"], voxel=0.8, tris=16000)
for cx in (-6, -2, 2, 6):                                                              # breathing holes
    c = ball((cx, -23, 147), (2, 8, 2))
    mod = armour.modifiers.new("h", "BOOLEAN"); mod.object = c; mod.operation = "DIFFERENCE"
    bpy.context.view_layer.objects.active = armour
    bpy.ops.object.modifier_apply(modifier="h"); bpy.data.objects.remove(c)
cutter = ball((0, -24, 154), (22, 5, 3))                                               # visor slit
mod = armour.modifiers.new("slit", "BOOLEAN"); mod.object = cutter; mod.operation = "DIFFERENCE"
bpy.context.view_layer.objects.active = armour
bpy.ops.object.modifier_apply(modifier="slit"); bpy.data.objects.remove(cutter)

# ---------------- mail skirt and collar (auto weights with the armour) ----------------
skirt = finish([ball((0, 1, 78), (58, 44, 34))] + limb([(0, 1, 80), (0, -1, 134)], [24, 24]) +
               limb([(0, -2, 133), (0, -3, 139)], [36, 32]), "mail", M["mail"], voxel=1.0, tris=4000)
# ---------------- rigid pieces ----------------
tabard = slab([(-12, 24), (12, 24), (12, -14), (6, -15.5), (0, -14), (-6, -16), (-12, -14.5)], 3, (0, -23, 100), bevel=0.8)
tabard.data.materials.append(M["cloth"])
stripe = slab([(-1.5, 17), (1.5, 17), (1.5, -17), (-1.5, -17)], 3.6, (0, -24.5, 98), bevel=0.4)
buckle = slab([(-4.5, 3.5), (4.5, 3.5), (4.5, -3.5), (-4.5, -3.5)], 5, (0, -20.5, 102), bevel=0.8)
belt = finish([ball((0, -1, 102), (55, 39, 6))] + [ball((-22, -14, 95), (12, 9, 13))], "belt", M["leather"], voxel=0.7, tris=2500)
shield_poly = [(-17, 28), (17, 28), (17, 6), (0, -32), (-17, 6)]
shield = slab(shield_poly, 5, (36, -24.5, 106), bevel=1.4)
shield.data.materials.append(M["cloth"])
rim = slab([(-18.5, 29.5), (18.5, 29.5), (18.5, 5), (0, -35), (-18.5, 5)], 6.5, (36, -24.5, 106), bevel=1.0)
rim_cut = slab([(-15, 26), (15, 26), (15, 7), (0, -29), (-15, 7)], 9, (36, -24.5, 106), bevel=0.2)
bm2 = rim.modifiers.new("hole", "BOOLEAN"); bm2.object = rim_cut; bm2.operation = "DIFFERENCE"
bpy.context.view_layer.objects.active = rim
bpy.ops.object.modifier_apply(modifier="hole"); bpy.data.objects.remove(rim_cut)
rim.data.materials.append(M["steel"])
cross_v = slab([(-2, 19), (2, 19), (2, -19), (-2, -19)], 6, (36, -26.5, 104), bevel=0.5)
cross_h = slab([(-13, 2), (13, 2), (13, -2), (-13, -2)], 6, (36, -26.5, 112), bevel=0.5)
boss = finish([ball((36, -28, 106), (16, 9, 16))], "boss", M["gold"], voxel=0.7, tris=800)
for o in (stripe, buckle, cross_v, cross_h):
    o.data.materials.append(M["gold"])
plume = finish(limb([(0, -3, 174), (0, 6, 173), (0, 16, 163), (0, 22, 148)], [8, 11, 8, 4]), "plume", M["plume"], voxel=0.7, tris=1800)

allobjs = [armour, skirt, tabard, stripe, buckle, belt, shield, rim, cross_v, cross_h, boss, plume]
to_game_units(allobjs)

rig = make_rig("Knight", [
    ("hips", (0, 0, 92), (0, 0, 104), None), ("torso", (0, 0, 104), (0, -2, 134), "hips"),
    ("head", (0, -2, 134), (0, -7, 160), "torso"),
    ("uarm_l", (37, 0, 130), (43, -1, 112), "torso"), ("farm_l", (43, -1, 112), (35, -17, 108), "uarm_l"),
    ("weapon_l", (35, -17, 108), (35, -17, 98), "farm_l"),
    ("uarm_r", (-37, 0, 130), (-43, 1, 110), "torso"), ("farm_r", (-43, 1, 110), (-41, -5, 96), "uarm_r"),
    ("weapon", (-41, -5, 96), (-41, -5, 86), "farm_r"),
    ("thigh_l", (12, 1, 90), (13, -4, 52), "hips"), ("shin_l", (13, -4, 52), (11, 0, 8), "thigh_l"),
    ("thigh_r", (-12, 1, 90), (-13, -4, 52), "hips"), ("shin_r", (-13, -4, 52), (-11, 0, 8), "thigh_r")])

bpy.ops.object.select_all(action="DESELECT")
armour.select_set(True); skirt.select_set(True)
bpy.context.view_layer.objects.active = armour
bpy.ops.object.join()
body = bpy.context.object; body.name = "KnightBody"
weight_by_distance(body, rig)
for o, b in ((tabard, "torso"), (stripe, "torso"), (buckle, "torso"), (belt, "torso"), (shield, "weapon_l"), (rim, "weapon_l"),
             (cross_v, "weapon_l"), (cross_h, "weapon_l"), (boss, "weapon_l"), (plume, "head")):
    rigid(o, rig, b)
print("triangles:", sum(len(p.vertices) - 2 for o in [body, tabard, stripe, buckle, belt, shield, rim, cross_v, cross_h, boss, plume] for p in o.data.polygons))
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "knight_bpy.glb"), export_format="GLB", export_yup=True)
render_set(OUT, "knight", {"thigh_l": -28, "shin_l": 30, "thigh_r": 22, "uarm_r": 30, "farm_r": -35}, rig)
