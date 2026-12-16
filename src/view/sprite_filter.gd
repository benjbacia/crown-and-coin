class_name SpriteFilter
extends CanvasLayer
## The sprite filter: draws the 3D world as if it were pre-rendered pixel art, in chunky
## pixels and a limited palette with a dither pattern, the way late-90s isometric games
## looked. It sits under the overlay and the HUD, so markers, text and panels stay crisp.
## Switched by the "display/sprite_filter" setting.

const SHADER := """
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen : hint_screen_texture, filter_nearest, repeat_disable;
uniform float block = 2.0;    // screen pixels per art pixel
uniform float levels = 6.0;   // shades per colour channel

// 4x4 ordered dither, 0..1.
float bayer(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int i = x + y * 4;
	const float m[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[i] + 0.5) / 16.0;
}

void fragment() {
	vec2 px = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 cell = floor(SCREEN_UV * px / block);
	vec2 uv = (cell + 0.5) * block / px;
	vec3 c = texture(screen, uv).rgb;
	float n = levels - 1.0;
	c = floor(c * n + bayer(cell)) / n;
	COLOR = vec4(c, 1.0);
}
"""

var rect: ColorRect
var mat: ShaderMaterial

func _init() -> void:
	layer = 0
	rect = ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SHADER
	mat = ShaderMaterial.new()
	mat.shader = sh
	rect.material = mat
	add_child(rect)

func _ready() -> void:
	apply()
	get_viewport().size_changed.connect(apply)

## Reads the setting and sizes the art pixels to the window: 2 screen pixels at 1080p.
func apply() -> void:
	visible = Settings.get_bool("display/sprite_filter")
	var h := float(get_viewport().get_visible_rect().size.y) if is_inside_tree() else 1080.0
	mat.set_shader_parameter("block", maxf(2.0, roundf(h / 540.0)))
