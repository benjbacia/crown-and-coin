class_name HeroMoves
## Each class's signature attack, as a short list of key poses that HeroRig plays through.
##
## A key is a moment p (0..1 through the move) and whatever changes there:
##   r, l      where the right / left hand goes, from its own shoulder, in body heights
##             (x out to that hand's side, y up, z forward). An arm is about 0.26 long.
##   dir       which way the main weapon points (x right, y up, z forward). Its edge is
##             turned to lead the swing automatically. dir_l: the off-hand weapon.
##   grip      the off hand holds the haft this far along it from the main hand.
##   torso, head   lean (x, forward), twist (y, to the right) and tilt, in degrees.
##   lunge, drop   slide the body forward / down. step: 0..1 of a stride into the blow.
##   hit       this key is an impact: speed up into it rather than easing.
##   pull, nock, arrow, fly   the bow: draw, off hand on the string, arrow shown / loosed.
##   spin      turn the whole body (degrees). wings: a mount's wings flare (1) or drop (-1).
## Whatever a key leaves out carries on from the key before. The pose before the first key
## and after the last blends with the hero's idle stance.

## How each class stands when it has nothing to do, in the terms of a key (see above; all
## optional). HeroRig keeps the arms and the lean of it on the walk, and every attack starts
## from it and returns to it. foot_l, foot_r: where each foot stands from the sculpt's rest
## (x out to its own side, z forward), toe_l, toe_r: degrees turned out, sway: the weight
## carried sideways. Riders keep the seat their sculpt was given, and take a bearing.
static func stance(cls: String) -> Dictionary:
	match cls:
		"fighter":
			# A soldier's ready: feet planted wide and square, knees unlocked, the axe across
			# the body in both hands, head up at the shoulder.
			return {"r": Vector3(-0.03, -0.08, 0.175), "dir": Vector3(0.85, 0.45, 0.15), "edge": Vector3(0.2, -0.3, 0.9), "grip": -0.15, "torso": Vector3(3, -8, 0),
				"foot_l": Vector3(0.05, 0, 0.05), "foot_r": Vector3(0.05, 0, -0.04), "toe_l": 8.0, "toe_r": 22.0, "drop": -0.014}
		"brigand":
			# A bully's slouch: legs straddled, weight sunk, the great axe slung low across the
			# hips, shoulders rolled forward and the head thrust out.
			return {"r": Vector3(-0.02, -0.14, 0.19), "dir": Vector3(0.9, 0.36, 0.2), "edge": Vector3(0.1, -0.4, 0.9), "grip": -0.16, "torso": Vector3(11, -6, 0), "head": Vector3(-7, 0, 0),
				"foot_l": Vector3(0.085, 0, 0.02), "foot_r": Vector3(0.085, 0, -0.02), "toe_l": 28.0, "toe_r": 28.0, "drop": -0.03}
		"knight":
			# The wall: shield side leading, the rear foot braced and turned out, lance grounded
			# upright, chin level.
			return {"l": Vector3(-0.1, -0.1, 0.15), "pole_l": Vector3(1, -0.5, -0.1), "r": Vector3(0.07, -0.16, 0.1), "dir": Vector3(0, 1, 0.05), "torso": Vector3(0, 12, 0), "head": Vector3(0, -10, 0),
				"foot_l": Vector3(0.02, 0, 0.09), "foot_r": Vector3(0.045, 0, -0.07), "toe_r": 38.0, "drop": -0.012}
		"myrmidon":
			# A duellist's guard: sword side leading on a long stance, rear foot turned out,
			# point up at the enemy's eyes, knees soft and never still.
			return {"r": Vector3(-0.02, -0.11, 0.2), "dir": Vector3(-0.12, 0.62, 0.78), "l": Vector3(0.03, -0.195, -0.04), "pole_l": Vector3(0.3, -0.1, -1), "torso": Vector3(5, 24, 0), "head": Vector3(0, -20, 0), "drop": -0.034, "bounce": 0.6,
				"foot_r": Vector3(0.0, 0, 0.14), "foot_l": Vector3(0.03, 0, -0.1), "toe_l": 62.0, "toe_r": -4.0}
		"thief":
			# Low and ready to bolt: a deep crouch on staggered feet, weight on the toes,
			# dagger held back by the hip, free hand out.
			return {"r": Vector3(0.03, -0.15, 0.12), "dir": Vector3(-0.2, 0.3, 0.93), "l": Vector3(0.05, -0.13, 0.15), "torso": Vector3(16, -10, 0), "head": Vector3(-12, 8, 0), "drop": -0.055, "bounce": 0.25,
				"foot_l": Vector3(0.04, 0, 0.1), "foot_r": Vector3(0.05, 0, -0.09), "toe_l": 10.0, "toe_r": 30.0}
		"pirate":
			# A deck swagger: legs wide, the weight thrown on one hip, an axe in each fist held
			# out from the sides, chest out and chin up.
			return {"r": Vector3(0.085, -0.14, 0.12), "dir": Vector3(0.15, 0.7, 0.7), "l": Vector3(0.085, -0.14, 0.12), "dir_l": Vector3(-0.15, 0.7, 0.7), "torso": Vector3(-5, 6, 4), "head": Vector3(-5, -6, -4),
				"foot_l": Vector3(0.07, 0, 0.03), "foot_r": Vector3(0.06, 0, -0.01), "toe_l": 32.0, "toe_r": 20.0, "sway": 0.03, "drop": -0.012}
		"archer":
			# Side-on to the mark: feet in line across the shot, back straight, bow held low and
			# upright before the hip, eyes down the range.
			return {"l": Vector3(0.0, -0.14, 0.17), "dir": Vector3(0, 1, 0.08), "torso": Vector3(-2, 22, 0), "head": Vector3(0, -20, 0),
				"foot_l": Vector3(0.01, 0, 0.1), "foot_r": Vector3(0.03, 0, -0.08), "toe_r": 55.0, "toe_l": -6.0, "drop": -0.008}
		"dancer":
			# Poised mid-step: the weight on one hip, the shoulders tilted against it, chin lifted.
			return {"torso": Vector3(-4, 10, 6), "head": Vector3(-6, -12, -6)}
		"cleric":
			# Staff planted, the free hand raised in blessing, the head a little bowed.
			return {"l": Vector3(-0.04, -0.03, 0.15), "torso": Vector3(3, 0, 0), "head": Vector3(8, 0, 0)}
		"mage":
			# Reading as he stands: the book high before the chest, a finger raised, a
			# scholar's stoop.
			return {"r": Vector3(-0.03, -0.1, 0.17), "l": Vector3(0.01, -0.03, 0.15), "torso": Vector3(8, 0, 0), "head": Vector3(12, 8, 0)}
		"monk":
			# Upright and still as a pillar, the book held to the chest, palm out, eyes lifted.
			return {"r": Vector3(-0.04, -0.08, 0.14), "l": Vector3(0.0, -0.1, 0.16), "torso": Vector3(-4, 0, 0), "head": Vector3(-6, 0, 0)}
		"shaman":
			# Hunched over the book, head cocked like a crow, the free hand clawed out to the side.
			return {"r": Vector3(-0.02, -0.14, 0.17), "l": Vector3(0.1, -0.1, 0.12), "torso": Vector3(20, 8, -4), "head": Vector3(-10, -12, 8)}
		"cavalier":
			# Tall in the saddle, lance upright at the stirrup, on parade; its butt is tipped out to
			# stand clear of the horse's flank.
			return {"dir": Vector3(-0.15, 1, 0.1), "l": Vector3(0.045, -0.135, 0.075), "torso": Vector3(0, 0, 0), "head": Vector3(-4, 0, 0)}
		"pegasus_knight":
			# Light in the seat and leaning into the wind, lance levelled past the pegasus's neck.
			return {"dir": Vector3(0.05, 0.16, 1), "torso": Vector3(10, 0, 0), "head": Vector3(-8, 10, 0)}
		"wyvern_rider":
			# Slouched back at ease on a monster, the lance dipped low past the wyvern's shoulder
			# at whoever is below, head turned to look down on them. (Carried upright or over
			# the shoulder it sweeps through the wyvern on its way to the plunge.)
			return {"r": Vector3(0.1, -0.14, 0.13), "dir": Vector3(0.12, -0.3, 1), "torso": Vector3(-9, -10, 0), "head": Vector3(10, 16, 0)}
		"troubadour":
			# Side-saddle and graceful: the staff held upright like a sceptre, the head inclined.
			return {"dir": Vector3(-0.14, 1, -0.08), "torso": Vector3(-2, 8, 0), "head": Vector3(4, -10, 5)}
	return {}

## c: half the shoulder width, so -c in x is the body's midline.
static func style(cls: String, kind: String, c: float) -> Array:
	var up := Vector3(0, 1, 0)
	match cls:
		"knight":
			# Shield up, lance levelled at the hip, then a short hard thrust behind the shield.
			return [
				{"p": 0.14, "r": Vector3(0.08, -0.13, 0.04), "dir": Vector3(0.04, 0.55, 1), "l": Vector3(-0.1, -0.08, 0.16), "pole_l": Vector3(1, -0.5, -0.1), "torso": Vector3(0, 8, 0)},
				{"p": 0.3, "r": Vector3(0.09, -0.14, -0.1), "dir": Vector3(0.03, 0.04, 1), "l": Vector3(-0.1, -0.05, 0.18), "torso": Vector3(4, 18, 0), "drop": -0.015},
				{"p": 0.44, "r": Vector3(0.05, -0.1, 0.24), "dir": Vector3(0, 0.0, 1), "l": Vector3(-0.1, -0.07, 0.17), "torso": Vector3(8, -10, 0), "lunge": 0.07, "step": 1.0, "hit": true},
				{"p": 0.62, "r": Vector3(0.06, -0.11, 0.2), "dir": Vector3(0, 0.0, 1), "l": Vector3(-0.1, -0.07, 0.17)},
			]
		"cavalier":
			# A couched charge: lance tucked under the arm, leaning in, kicked up on impact.
			return [
				{"p": 0.3, "r": Vector3(0.03, -0.15, -0.07), "dir": Vector3(0, 0.06, 1), "torso": Vector3(14, 12, 0)},
				{"p": 0.46, "r": Vector3(0.0, -0.12, 0.2), "dir": Vector3(0, -0.06, 1), "torso": Vector3(24, -10, 0), "lunge": 0.04, "hit": true},
				{"p": 0.64, "r": Vector3(0.02, -0.08, 0.12), "dir": Vector3(0.1, 0.4, 1), "torso": Vector3(8, 4, 0), "lunge": 0.0},
				# The hand swings wide as the lance comes upright, so its butt drops outside the flank.
				{"p": 0.82, "r": Vector3(0.1, -0.1, 0.13), "dir": Vector3(-0.1, 1, 0.3), "torso": Vector3(2, 0, 0)},
			]
		"pegasus_knight":
			# An overhand stab down from the saddle, wings flaring.
			return [
				{"p": 0.3, "r": Vector3(0.07, 0.2, -0.08), "dir": Vector3(0, -0.2, 1), "torso": Vector3(-8, 18, 0), "wings": 1.0},
				{"p": 0.45, "r": Vector3(0.02, 0.0, 0.24), "dir": Vector3(0, -0.6, 1), "torso": Vector3(18, -14, 0), "wings": -0.6, "hit": true},
				{"p": 0.64, "r": Vector3(0.03, -0.03, 0.2), "dir": Vector3(0, -0.5, 1), "wings": 0.0},
			]
		"wyvern_rider":
			# One hand raises the lance point-down and plunges it past the wyvern's flank.
			return [
				# The hand lifts before the point drops, so the lance turns over above the wyvern's neck.
				{"p": 0.2, "r": Vector3(0.09, 0.12, 0.12), "dir": Vector3(0.15, -0.4, 1)},
				{"p": 0.34, "r": Vector3(0.05, 0.21, 0.08), "dir": Vector3(0.25, -1, 0.3), "torso": Vector3(-10, 14, 0), "wings": 1.0},
				{"p": 0.5, "r": Vector3(0.07, -0.08, 0.2), "dir": Vector3(0.4, -1, 0.5), "torso": Vector3(24, 28, 0), "wings": -0.8, "hit": true},
				{"p": 0.68, "r": Vector3(0.08, -0.02, 0.2), "dir": Vector3(0.15, -1, 0.2), "wings": 0.0},
			]
		"myrmidon":
			# All speed: a coiled crouch, a dash in low with the blade trailing, a leap and a
			# falling cut, a rising backhand on landing, then a hop back out of reach.
			var trail := Vector3(0.3, 0.25, -0.9)
			return [
				{"p": 0.1, "r": Vector3(0.1, -0.13, -0.02), "dir": trail, "torso": Vector3(16, 22, 0), "head": Vector3(-10, -20, 0), "drop": -0.04, "lunge": -0.03},
				{"p": 0.22, "r": Vector3(0.1, -0.12, -0.04), "dir": trail, "torso": Vector3(20, 14, 0), "head": Vector3(-14, -12, 0), "drop": -0.025, "lunge": 0.15, "step": 1.0},
				{"p": 0.3, "r": Vector3(0.1, 0.17, 0.0), "dir": Vector3(0.25, 0.9, -0.4), "torso": Vector3(-6, 26, 0), "head": Vector3(6, -22, 0), "drop": 0.07, "lunge": 0.21, "step": 0.0},
				{"p": 0.38, "r": Vector3(-c * 1.2, -0.1, 0.18), "dir": Vector3(-0.7, -0.35, 0.6), "torso": Vector3(14, -28, 0), "head": Vector3(-6, 20, 0), "drop": -0.035, "lunge": 0.24, "hit": true},
				{"p": 0.46, "r": Vector3(-c * 1.5, -0.04, 0.1), "dir": Vector3(-0.95, 0.1, 0.0), "torso": Vector3(10, -32, 0), "drop": -0.03, "lunge": 0.24},
				{"p": 0.56, "r": Vector3(0.15, 0.04, 0.16), "dir": Vector3(0.8, 0.35, 0.45), "torso": Vector3(4, 24, 0), "head": Vector3(0, -18, 0), "drop": -0.01, "lunge": 0.23, "hit": true},
				{"p": 0.7, "r": Vector3(0.08, -0.08, 0.15), "dir": Vector3(0.0, 0.7, 0.7), "torso": Vector3(-4, 16, 0), "drop": 0.05, "lunge": 0.1},
				{"p": 0.84, "r": Vector3(-0.02, -0.11, 0.2), "dir": Vector3(-0.12, 0.62, 0.78), "torso": Vector3(5, 24, 0), "head": Vector3(0, -20, 0), "drop": -0.03, "lunge": 0.0},
			]
		"thief":
			# A darting stab from a crouch: in, out, in again higher, then a hop back.
			return [
				{"p": 0.22, "r": Vector3(0.04, -0.07, -0.1), "dir": Vector3(0, 0.1, 1), "torso": Vector3(10, 26, 0), "drop": -0.04},
				{"p": 0.34, "r": Vector3(-0.02, -0.05, 0.25), "dir": Vector3(0, 0, 1), "torso": Vector3(18, -22, 0), "lunge": 0.14, "drop": -0.03, "hit": true},
				{"p": 0.48, "r": Vector3(0.05, -0.06, -0.02), "dir": Vector3(0.15, 0.25, 1), "torso": Vector3(12, 14, 0)},
				{"p": 0.58, "r": Vector3(-0.03, 0.03, 0.25), "dir": Vector3(0, -0.12, 1), "torso": Vector3(18, -24, 0), "lunge": 0.17, "hit": true},
				{"p": 0.72, "r": Vector3(0.03, -0.05, 0.1), "dir": Vector3(0.2, 0.4, 1), "torso": Vector3(8, 6, 0), "lunge": -0.03, "drop": 0.03},
				{"p": 0.84, "lunge": 0.0, "drop": 0.0},
			]
		"fighter":
			# Both hands lift the axe overhead and bring it straight down.
			return [
				{"p": 0.16, "r": Vector3(-c * 0.3, 0.04, 0.27), "dir": Vector3(0.2, 1, 0.25), "grip": -0.15, "torso": Vector3(-4, 0, 0)},
				{"p": 0.34, "r": Vector3(-c * 0.35, 0.19, 0.15), "dir": Vector3(0, 0.75, -0.65), "grip": -0.15, "torso": Vector3(-14, 0, 0), "head": Vector3(-8, 0, 0)},
				{"p": 0.42, "r": Vector3(-c * 1.0, 0.19, 0.21), "dir": Vector3(0, 0.9, 0.45), "pole_r": Vector3(1, -0.25, 0), "pole_l": Vector3(1, -0.25, 0), "torso": Vector3(2, 0, 0)},
				# The hands come down first with the head still high, so the butt swings under the arms
				# and not through them.
				{"p": 0.46, "r": Vector3(-c * 1.0, -0.02, 0.28), "dir": Vector3(0, 0.7, 0.7), "torso": Vector3(10, 0, 0)},
				# The blow lands a little across the body, so the butt of the haft passes the left hip
				# and the left elbow stays outside the chest.
				{"p": 0.5, "r": Vector3(-c * 1.5, -0.2, 0.22), "dir": Vector3(0.35, -0.28, 1), "grip": -0.11, "torso": Vector3(20, 0, 0), "head": Vector3(-10, 0, 0), "drop": -0.03, "lunge": 0.03, "step": 0.7, "hit": true},
				{"p": 0.68, "r": Vector3(-c * 1.5, -0.21, 0.22), "dir": Vector3(0.35, -0.36, 1), "grip": -0.11},
			]
		"brigand":
			# A great sideways cleave, the whole body turning behind it.
			return [
				# The hands close up for the swing and stay in front of the chest as it turns.
				{"p": 0.36, "r": Vector3(0.05, -0.04, 0.18), "dir": Vector3(0.8, 0.5, -0.35), "grip": -0.09, "pole_r": Vector3(0.77, -0.5, -0.64), "pole_l": Vector3(0.77, -0.5, 0.64), "torso": Vector3(-2, 40, 0)},
				{"p": 0.46, "r": Vector3(-0.07, -0.06, 0.2), "dir": Vector3(0.25, 0.05, 1), "grip": -0.09, "pole_r": Vector3(1, -0.5, 0), "pole_l": Vector3(1, -0.5, 0), "torso": Vector3(6, 0, 0), "lunge": 0.04, "step": 0.6},
				{"p": 0.54, "r": Vector3(-0.18, -0.07, 0.07), "dir": Vector3(-0.75, 0.28, 0.65), "grip": -0.09, "pole_r": Vector3(0.74, -0.5, 0.67), "pole_l": Vector3(0.74, -0.5, -0.67), "torso": Vector3(10, -42, 0), "hit": true},
				{"p": 0.7, "r": Vector3(-0.18, -0.05, 0.02), "dir": Vector3(-0.95, 0.5, -0.2), "grip": -0.09, "pole_r": Vector3(0.57, -0.5, 0.82), "pole_l": Vector3(0.57, -0.5, -0.82), "torso": Vector3(8, -55, 0)},
				{"p": 0.84, "r": Vector3(-0.07, -0.09, 0.2), "dir": Vector3(0.5, 0.6, 0.6), "grip": -0.12, "pole_r": Vector3(1, -0.5, 0), "pole_l": Vector3(1, -0.5, 0), "torso": Vector3(4, -8, 0)},
			]
		"pirate":
			# One, two, then both: alternating chops and a double finisher.
			var hi := Vector3(0.11, 0.2, -0.04)
			var lo := Vector3(-0.02, -0.1, 0.2)
			var back := Vector3(0, 0.75, -0.65)
			var down := Vector3(0, -0.35, 1)
			return [
				{"p": 0.18, "r": hi, "dir": back, "l": Vector3(0.07, -0.12, 0.2), "dir_l": Vector3(0, 0.75, 0.66), "torso": Vector3(-6, 22, 0)},
				{"p": 0.3, "r": lo, "dir": down, "l": hi, "dir_l": back, "torso": Vector3(14, -24, 0), "lunge": 0.04, "hit": true},
				{"p": 0.44, "r": Vector3(0.06, -0.12, 0.06), "dir": Vector3(0.1, 0.3, 1), "l": lo, "dir_l": down, "torso": Vector3(14, 24, 0), "lunge": 0.06, "hit": true},
				{"p": 0.58, "r": hi, "dir": back, "l": hi, "dir_l": back, "torso": Vector3(-14, 0, 0), "head": Vector3(-8, 0, 0), "lunge": 0.04},
				{"p": 0.7, "r": lo, "dir": down, "l": lo, "dir_l": down, "torso": Vector3(26, 0, 0), "head": Vector3(-12, 0, 0), "lunge": 0.09, "drop": -0.03, "step": 0.8, "hit": true},
				{"p": 0.84, "r": lo + Vector3(0, -0.02, 0), "l": lo + Vector3(0, -0.02, 0)},
			]
		"archer":
			# Turns side-on, reaches for an arrow, nocks, draws to the chin, holds, looses.
			# The line of the shot runs just in front of the chest, clear of body and hood.
			var th := deg_to_rad(80.0)
			var bx := c * cos(th)
			var bz := c * sin(th)
			var line_x := maxf(0.1, c * 1.08)
			# Hand positions from the middle of the shoulders, turned into each arm's own terms.
			var L := func(v: Vector3) -> Vector3: return Vector3(-(v.x + bx), v.y, v.z - bz)
			var R := func(v: Vector3) -> Vector3: return Vector3(v.x - bx, v.y, v.z + bz)
			var bow_at: Vector3 = L.call(Vector3(line_x, 0.04, 0.305))
			return [
				{"p": 0.18, "turn": 80.0, "torso": Vector3.ZERO, "head": Vector3(0, -76, 0), "l": bow_at, "dir": up, "edge": Vector3(0, 0.0, 1),
					"r": R.call(Vector3(-0.05, 0.11, -0.09)), "pole_r": Vector3(0.6, 0.2, -1), "pole_l": Vector3(-0.2, -1, -0.2)},
				# Up and over the shoulder with the arrow, not through the mantle.
				{"p": 0.25, "r": R.call(Vector3(0.13, 0.1, 0.03))},
				{"p": 0.32, "nock": 1.0, "arrow": 1.0, "r": R.call(Vector3(line_x, 0.04, 0.2)), "pole_r": Vector3(0.2, 0.25, -1), "torso": Vector3(0, -36, 0)},
				{"p": 0.54, "pull": 1.0, "edge": Vector3(0, 0.03, 1)},
				{"p": 0.66, "pull": 1.0, "torso": Vector3.ZERO, "r": R.call(Vector3(line_x, 0.04, -0.02))},
				{"p": 0.69, "pull": 0.0, "nock": 0.0, "fly": 0.12},
				{"p": 0.84, "fly": 1.0, "r": R.call(Vector3(line_x + 0.01, 0.045, -0.09)), "edge": Vector3(0, -0.06, 1)},
				{"p": 0.88, "arrow": 0.0},
			]
		"mage_tome":
			# Reads from the open tome at his chest, draws the flame back beside the head
			# with the free hand, and hurls it past the book.
			var spine := Vector3(0, 0.5, 0.86)
			return [
				{"p": 0.2, "r": Vector3(-c * 0.5, -0.07, 0.17), "dir": Vector3(0, 0.8, -0.6), "edge": spine, "l": Vector3(0.04, -0.04, 0.16), "torso": Vector3(4, 0, 0), "head": Vector3(14, 6, 0)},
				{"p": 0.34, "l": Vector3(0.1, 0.15, -0.08), "torso": Vector3(-6, -28, 0), "head": Vector3(-4, 20, 0)},
				{"p": 0.47, "r": Vector3(0.05, -0.1, 0.14), "dir": Vector3(0.25, 0.9, -0.35), "l": Vector3(-0.03, 0.03, 0.26), "torso": Vector3(14, 22, 0), "head": Vector3(-6, -12, 0), "lunge": 0.03, "hit": true},
				{"p": 0.66, "l": Vector3(-0.02, -0.03, 0.23)},
			]
		"monk_tome":
			# Lifts the book to the light and reads, the free hand raised in blessing, then
			# lowers it to the chest and pushes the open palm out.
			var spine := Vector3(0, 0.5, 0.86)
			return [
				{"p": 0.3, "r": Vector3(-c * 0.35, 0.1, 0.17), "dir": Vector3(0, 0.45, -0.9), "edge": spine, "l": Vector3(0.1, 0.25, 0.08), "torso": Vector3(-8, 0, 0), "head": Vector3(-14, 0, 0)},
				{"p": 0.46, "r": Vector3(0.02, -0.09, 0.15), "dir": Vector3(0, 0.85, -0.5), "l": Vector3(-c * 0.2, 0.04, 0.3), "torso": Vector3(10, 0, 0), "head": Vector3(4, 0, 0), "lunge": 0.03, "hit": true},
				{"p": 0.66, "l": Vector3(-c * 0.2, 0.05, 0.29)},
			]
		"shaman_tome":
			# Holds the book low and open, claws the dark down out of the air overhead with
			# the free hand, and casts it at the ground ahead.
			var spine := Vector3(0, 0.5, 0.86)
			return [
				{"p": 0.36, "r": Vector3(-c * 0.3, -0.08, 0.16), "dir": Vector3(0, 0.8, -0.6), "edge": spine, "l": Vector3(0.09, 0.26, 0.07), "torso": Vector3(-14, 0, 0), "head": Vector3(-18, 0, 0)},
				{"p": 0.5, "r": Vector3(0.03, -0.1, 0.14), "dir": Vector3(0.15, 0.95, -0.25), "l": Vector3(-c * 0.5, -0.12, 0.22), "torso": Vector3(28, 0, 0), "head": Vector3(-6, 0, 0), "hit": true},
				{"p": 0.72, "l": Vector3(-c * 0.5, -0.13, 0.21)},
			]
		"mage":
			# Draws the flame back beside the head and hurls it.
			return [
				{"p": 0.3, "r": Vector3(0.11, 0.15, -0.1), "dir": up, "torso": Vector3(-6, 30, 0), "head": Vector3(-4, -20, 0)},
				{"p": 0.44, "r": Vector3(-0.03, 0.03, 0.25), "dir": Vector3(0, 0.6, 0.8), "torso": Vector3(14, -22, 0), "head": Vector3(-6, 14, 0), "lunge": 0.03, "hit": true},
				{"p": 0.64, "r": Vector3(-0.02, -0.04, 0.22), "dir": Vector3(0, 0.8, 0.6)},
			]
		"monk":
			# Hands drawn to the chest in prayer, then both palms pushed out.
			return [
				{"p": 0.32, "r": Vector3(-c * 0.8, -0.09, 0.08), "l": Vector3(-c * 0.8, -0.09, 0.08), "dir": up, "torso": Vector3(-3, 0, 0), "head": Vector3(12, 0, 0)},
				{"p": 0.46, "r": Vector3(-c * 0.55, -0.02, 0.25), "l": Vector3(-c * 0.55, -0.02, 0.25), "torso": Vector3(12, 0, 0), "head": Vector3(-8, 0, 0), "lunge": 0.03, "hit": true},
				{"p": 0.66, "r": Vector3(-c * 0.5, 0.0, 0.24), "l": Vector3(-c * 0.5, 0.0, 0.24)},
			]
		"shaman":
			# Lifts the orb overhead, arched back, and slams it down.
			return [
				{"p": 0.38, "r": Vector3(-c * 0.6, 0.22, 0.01), "l": Vector3(-c * 0.6, 0.22, 0.01), "dir": up, "torso": Vector3(-16, 0, 0), "head": Vector3(-18, 0, 0)},
				{"p": 0.52, "r": Vector3(-c * 0.6, -0.14, 0.19), "l": Vector3(-c * 0.6, -0.14, 0.19), "torso": Vector3(30, 0, 0), "head": Vector3(-6, 0, 0), "drop": -0.05, "hit": true},
				{"p": 0.72, "r": Vector3(-c * 0.6, -0.15, 0.18), "l": Vector3(-c * 0.6, -0.15, 0.18)},
			]
		"cleric":
			# Raises the staff high, eyes lifted, then plants it.
			return [
				{"p": 0.36, "r": Vector3(0.05, 0.13, 0.13), "dir": Vector3(0, 1, 0.08), "l": Vector3(-c * 0.9, -0.07, 0.09), "torso": Vector3(-6, 0, 0), "head": Vector3(-16, 0, 0)},
				{"p": 0.5, "r": Vector3(0.04, -0.1, 0.15), "dir": Vector3(0, 1, 0.14), "torso": Vector3(7, 0, 0), "head": Vector3(8, 0, 0), "hit": true},
				{"p": 0.68, "r": Vector3(0.04, -0.09, 0.15)},
			]
		"troubadour":
			# Lifts the staff from one side, high overhead, and tips it forward in blessing. The butt
			# stays outside her knee the whole way: a longer sweep carried it through her lap.
			return [
				{"p": 0.26, "r": Vector3(-c * 1.3, 0.1, 0.15), "dir": Vector3(-0.65, 0.75, 0.2), "torso": Vector3(0, -18, 0), "head": Vector3(-6, -10, 0)},
				{"p": 0.46, "r": Vector3(0.08, 0.28, 0.2), "dir": Vector3(0, 1, 0.3), "torso": Vector3(-4, 0, 0), "head": Vector3(-12, 0, 0)},
				{"p": 0.64, "r": Vector3(0.21, 0.17, 0.16), "dir": Vector3(-0.1, 0.8, 0.6), "torso": Vector3(0, 18, 0), "head": Vector3(-6, 10, 0)},
			]
		"dancer":
			# A full turn, arms unfurling so the scarves trail.
			return [
				{"p": 0.18, "r": Vector3(0.08, 0.21, 0.05), "l": Vector3(0.17, -0.06, 0.02), "spin": 0.0, "drop": -0.02},
				{"p": 0.42, "r": Vector3(0.23, 0.07, 0.0), "l": Vector3(0.23, 0.05, 0.0), "spin": 150.0, "drop": 0.0},
				{"p": 0.64, "r": Vector3(0.2, -0.04, 0.05), "l": Vector3(0.12, 0.2, 0.02), "spin": 290.0, "drop": 0.02},
				{"p": 0.84, "r": Vector3(0.06, 0.23, 0.04), "l": Vector3(0.2, 0.0, 0.05), "spin": 360.0, "drop": 0.0},
			]
		"monarch":
			# One unhurried diagonal cut.
			return [
				{"p": 0.32, "r": Vector3(0.1, 0.2, -0.04), "dir": Vector3(0.2, 0.9, -0.45), "torso": Vector3(-4, 18, 0)},
				{"p": 0.4, "r": Vector3(0.02, 0.08, 0.2), "dir": Vector3(-0.1, 0.55, 0.85), "torso": Vector3(2, 0, 0)},
				{"p": 0.48, "r": Vector3(-c, -0.1, 0.19), "dir": Vector3(-0.55, -0.35, 0.75), "torso": Vector3(8, -20, 0), "lunge": 0.04, "step": 0.6, "hit": true},
				{"p": 0.66, "r": Vector3(-c * 1.5, -0.12, 0.1), "dir": Vector3(-0.85, -0.3, 0.3)},
			]
	# Anyone else: a plain move for the weapon in hand.
	match kind:
		"thrust":
			return style("knight", kind, c)
		"slash":
			return style("monarch", kind, c)
		"chop":
			return style("fighter", kind, c)
		"draw":
			return style("archer", kind, c)
	return style("mage", kind, c)
