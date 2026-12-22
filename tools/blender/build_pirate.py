"""Scripted Blender build of the Pirate (seasoned deckhand), designed in 3D Builds and rebuilt as a rigged game model.

One skinned mesh with a material per colour; weights come from distance to the bones. The armature uses
HeroRig's bone names (the hip-resting hand is the +X arm, like the Knight's shield arm). No weapon.

Usage:  python3 tools/blender/build_pirate.py [out_dir]     (needs `pip install bpy`)
Writes: <out_dir>/pirate_bpy.glb, pirate_front/side/back/posed.png
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy
from figure_lib import *

OUT = sys.argv[1] if len(sys.argv) > 1 else "/tmp/pirate_bpy"
os.makedirs(OUT, exist_ok=True)
reset()
M = {"skin": mat("skin", (0.55, 0.33, 0.2), 0, 0.7), "shirt": mat("shirt", (0.55, 0.5, 0.38), 0, 0.9),
     "vest": mat("vest", (0.22, 0.05, 0.04), 0, 0.8), "trousers": mat("trousers", (0.05, 0.09, 0.22), 0, 0.9),
     "leather": mat("leather", (0.14, 0.07, 0.03), 0, 0.7), "bandana": mat("bandana", (0.38, 0.04, 0.04), 0, 0.85),
     "black": mat("black", (0.03, 0.025, 0.02), 0, 0.6), "brass": mat("brass", (0.55, 0.4, 0.1), 1.0, 0.4),
     "rope": mat("rope", (0.4, 0.31, 0.17), 0, 0.9)}
parts = []

def add(name, objs, material, voxel=0.9, tris=5000):
    parts.append(finish(objs, name, material, voxel=voxel, tris=tris))

# skin: head, nose, jaw, ears, neck, forearms and fists (+X arm rests on the hip)
skin = [ball((0, -5, 150), (24, 26, 29)), ball((0, -16.5, 148), (5, 6, 8)), ball((0, -12, 141), (18, 16, 11)),
        ball((13, -4, 150), (3, 5, 7)), ball((-13, -4, 150), (3, 5, 7)), ball((0, -14, 154), (20, 6, 4))]
skin += limb([(0, -2, 131), (0, -4, 142)], [16, 15])
skin += limb([(-41, -2, 108), (-38, -11, 97)], [11, 10]) + [ball((-38, -13, 94), (11, 11, 11))]
skin += limb([(46, 2, 112), (30, -2, 102), (22, -8, 100)], [11, 10, 10]) + [ball((20, -9, 99), (11, 11, 11))]
skin += limb([(-41, -2, 108), (-20, 0, 122), (0, -2, 130), (20, 0, 122), (46, 2, 112)], [4, 4, 4, 4, 4])
add("skin", skin, M["skin"], voxel=0.8, tris=6000)

shirt = [ball((0, -1, 118), (52, 36, 44)), ball((0, 6, 125), (42, 24, 24)), ball((0, 0, 100), (54, 38, 16))]
shirt += limb([(0, -3, 133), (0, -3, 138)], [26, 22]) + limb([(33, 0, 128), (46, 2, 112)], [18, 16])
shirt += limb([(-33, 0, 128), (-41, -1, 110)], [18, 16]) + [ball((46, 2, 111), (17, 16, 11)), ball((-41, -1, 109), (17, 16, 11))]
add("shirt", shirt, M["shirt"], voxel=1.0, tris=6000)
for o in [parts[-1]]:      # open throat
    c = ball((0, -17, 128), (8, 10, 20))
    m = o.modifiers.new("t", "BOOLEAN"); m.object = c; m.operation = "DIFFERENCE"
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.modifier_apply(modifier="t"); bpy.data.objects.remove(c)

add("vest", [ball((14, -9, 117), (22, 20, 38)), ball((-14, -9, 117), (22, 20, 38)), ball((0, 8, 122), (44, 22, 28))]
    + limb([(-15, -6, 138), (15, -6, 138)], [8, 8]), M["vest"], voxel=1.0, tris=3500)

trousers = [ball((0, 2, 95), (50, 34, 22)), ball((-13, -9, 70), (10, 3, 9)), ball((13, -9, 70), (10, 3, 9))]
for s in (1, -1):
    trousers += limb([(12 * s, 1, 92), (12 * s, 0, 56), (12 * s, -1, 46)], [24, 22, 18])
add("trousers", trousers, M["trousers"], voxel=1.0, tris=5000)

boots = []
for s in (1, -1):
    boots += limb([(12 * s, 0, 50), (11 * s, -1, 14)], [21, 19]) + [ball((12 * s, -1, 49), (26, 25, 10)),
             ball((11 * s, -6, 7), (19, 34, 15)), ball((11 * s, -2, 1), (21, 36, 4))]
add("boots", boots, M["leather"], voxel=0.9, tris=4000)

add("belt", [ball((0, -1, 101), (55, 39, 6)), ball((-23, -12, 92), (11, 9, 12))] + limb([(-23, -10, 101), (-23, -12, 95)], [3, 3]),
    M["leather"], voxel=0.7, tris=2500)
add("bracers", limb([(-40, -5, 104), (-38, -10, 99)], [14, 13]) + limb([(40, 0, 108), (32, -3, 103)], [14, 13]),
    M["leather"], voxel=0.7, tris=1500)
add("bandana", [ball((0, -5, 157), (27, 29, 17)), ball((0, -5, 153), (26, 28, 8))] +
    limb([(0, 8, 153), (4, 16, 144), (6, 20, 134)], [7, 5, 3]) + limb([(0, 8, 153), (-4, 15, 147)], [6, 3]),
    M["bandana"], voxel=0.7, tris=3000)
add("patch", [ball((-5, -16.5, 150), (9, 3.5, 8))] + limb([(-5, -16, 150), (-12, -12, 152), (-13, -4, 154), (-8, 5, 155), (0, 7, 155),
    (8, 5, 155), (13, -4, 154), (12, -12, 152), (5, -16, 151), (0, -17, 152)], [1.6] * 10), M["black"], voxel=0.5, tris=1500)
add("brass", [ball((0, -20, 101), (9, 3, 7)), ball((14, -4, 146), (2.4, 6, 8))], M["brass"], voxel=0.5, tris=600)
add("rope", [ball((27, -11, 100), (17, 17, 5)), ball((27, -11, 96), (18, 18, 5)), ball((27, -11, 92), (17, 17, 5))],
    M["rope"], voxel=0.6, tris=1200)

to_game_units(parts)
rig = make_rig("Pirate", [
    ("hips", (0, 0, 92), (0, 0, 104), None), ("torso", (0, 0, 104), (0, -2, 132), "hips"),
    ("head", (0, -2, 132), (0, -5, 160), "torso"),
    ("uarm_l", (33, 0, 128), (46, 2, 112), "torso"), ("farm_l", (46, 2, 112), (22, -8, 100), "uarm_l"),
    ("weapon_l", (22, -8, 100), (22, -8, 90), "farm_l"),
    ("uarm_r", (-33, 0, 128), (-41, -1, 110), "torso"), ("farm_r", (-41, -1, 110), (-38, -13, 94), "uarm_r"),
    ("weapon", (-38, -13, 94), (-38, -13, 84), "farm_r"),
    ("thigh_l", (12, 1, 92), (12, 0, 52), "hips"), ("shin_l", (12, 0, 52), (11, -1, 8), "thigh_l"),
    ("thigh_r", (-12, 1, 92), (-12, 0, 52), "hips"), ("shin_r", (-12, 0, 52), (-11, -1, 8), "thigh_r")])
bpy.ops.object.select_all(action="DESELECT")
for o in parts:
    o.select_set(True)
bpy.context.view_layer.objects.active = parts[0]
bpy.ops.object.join()
body = bpy.context.object; body.name = "PirateBody"
weight_by_distance(body, rig)
print("triangles:", sum(len(p.vertices) - 2 for p in body.data.polygons))
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "pirate_bpy.glb"), export_format="GLB", export_yup=True)
render_set(OUT, "pirate", {"thigh_l": -28, "shin_l": 30, "thigh_r": 22, "uarm_r": 35, "farm_r": -40}, rig)
