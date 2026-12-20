class_name Orb
extends Control
## A glass globe in a cast bronze socket, filled with as much liquid as `fill` says: the life
## and morale globes at the ends of the selection card. The socket is lit once like the rest of
## the interface (UITheme.Surface); the glass and the liquid are a small shader.

const GLASS := """
shader_type canvas_item;
uniform float fill = 1.0;
uniform vec3 tint = vec3(0.7, 0.05, 0.04);
uniform float still = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float z = sqrt(max(1.0 - r * r, 0.0));
	vec3 n = vec3(p.x, -p.y, z);
	vec3 lamp = normalize(vec3(-0.48, 0.62, 0.62));
	float lit = max(dot(n, lamp), 0.0);
	// The surface of the liquid: level across the globe, with a slow swell.
	float t = TIME * (1.0 - still);
	float swell = (0.022 * sin(p.x * 7.0 + t * 1.3) + 0.014 * sin(p.x * 13.0 - t * 1.9)) * step(0.001, fill) * step(fill, 0.999);
	float level = 1.0 - 2.0 * fill + swell;
	float wet = smoothstep(level - 0.02, level + 0.02, p.y);
	float depth = clamp((p.y - level) * 0.6, 0.0, 1.0);
	vec3 liquid = tint * (0.5 + 0.9 * lit) * mix(1.0, 0.45, depth);
	liquid += tint * 0.9 * (1.0 - smoothstep(0.0, 0.07, abs(p.y - level))) * wet;
	vec3 empty = vec3(0.07, 0.06, 0.055) * (0.5 + 0.8 * lit);
	vec3 col = mix(empty, liquid, wet);
	col *= mix(0.3, 1.0, smoothstep(0.0, 0.55, z));          // the glass darkens toward its edge
	float gleam = pow(max(dot(n, normalize(lamp + vec3(0.0, 0.0, 1.0))), 0.0), 42.0);
	col += vec3(1.0, 0.96, 0.88) * gleam * 0.85;
	col += vec3(0.5, 0.48, 0.44) * pow(1.0 - z, 5.0) * max(dot(n, -lamp), 0.0) * 0.6;   // light through the far rim
	COLOR = vec4(col, 1.0 - smoothstep(0.97, 1.0, r));
}
"""

static var _shader: Shader
static var _sockets: Dictionary = {}

var fill := 1.0
var tint := Color("b3140c")
var _glass: ColorRect
var _px := 0

func _init(p_tint: Color, p_size := 104) -> void:
	tint = p_tint
	_px = p_size
	custom_minimum_size = Vector2(p_size, p_size)
	size = custom_minimum_size
	if _shader == null:
		_shader = Shader.new()
		_shader.code = GLASS
	_glass = ColorRect.new()
	var m := ShaderMaterial.new()
	m.shader = _shader
	_glass.material = m
	_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glass.show_behind_parent = true
	var inset := p_size * 0.13
	_glass.position = Vector2(inset, inset)
	_glass.size = Vector2(p_size - inset * 2.0, p_size - inset * 2.0)
	add_child(_glass)
	set_level(1.0, p_tint)

## How full the globe is (0..1) and the colour of what's in it.
func set_level(p_fill: float, p_tint: Color) -> void:
	fill = clampf(p_fill, 0.0, 1.0)
	tint = p_tint
	var m := _glass.material as ShaderMaterial
	m.set_shader_parameter("fill", fill)
	m.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b))

func _draw() -> void:
	draw_texture_rect(socket(_px), Rect2(Vector2.ZERO, size), false)

## Whether a point is on the globe or its socket (the corners of the square are not).
func _has_point(point: Vector2) -> bool:
	return point.distance_to(size * 0.5) <= size.x * 0.5

## The bronze socket: a heavy ring with four claws gripping the glass and a stud between each.
static func socket(px: int) -> Texture2D:
	if not _sockets.has(px):
		var s := UITheme.Surface.new(px, px)
		var c := Vector2(px - 1, px - 1) * 0.5
		var outer := px * 0.5 - 1.0
		var inner := px * 0.5 - px * 0.13
		var mid := (outer + inner) * 0.5
		var half := (outer - inner) * 0.5
		for y in px:
			for x in px:
				var q := Vector2(x, y) - c
				var r := q.length()
				var a := atan2(q.y, q.x)
				s.put(x, y, 0.0, Color(0, 0, 0, 0), 0.0)
				# Claws at the diagonals reach in over the glass.
				var claw := absf(wrapf(a - PI * 0.25, -PI * 0.25, PI * 0.25))
				var reach := inner - px * 0.075 * clampf(1.0 - claw / 0.2, 0.0, 1.0)
				if r > outer:
					continue
				if r >= outer - 1.0:
					s.put(x, y, 0.0, Color.BLACK, 0.0)
				elif r >= inner:
					var d := (r - mid) / half
					s.put(x, y, 2.0 + sqrt(maxf(1.0 - d * d, 0.0)) * half * 0.9, UITheme.BRONZE.lightened(0.12), 0.85)
				elif r >= reach:
					s.put(x, y, 2.0 + (r - reach) * 0.5, UITheme.BRONZE.lightened(0.2), 0.9)
		# Studs between the claws.
		for k in 4:
			var at := c + Vector2(cos(k * PI * 0.5), sin(k * PI * 0.5)) * mid
			var rad := half * 0.62
			for y in range(int(at.y - rad), int(at.y + rad) + 1):
				for x in range(int(at.x - rad), int(at.x + rad) + 1):
					var d := Vector2(x, y).distance_to(at)
					if d <= rad and x >= 0 and y >= 0 and x < px and y < px:
						s.put(x, y, s.z(x, y) + sqrt(rad * rad - d * d) * 0.9, UITheme.ACCENT.lightened(0.15), 1.0)
		_sockets[px] = ImageTexture.create_from_image(UITheme._render(s, false))
	return _sockets[px]
