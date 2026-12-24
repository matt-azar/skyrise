class_name TvMirror
extends MeshInstance3D
## A looking glass. It shows the room, but never whoever is looking into it.
## The origin is the middle of the glass, facing +Z.
##
## TvMirrors draws a true reflection for the one the player looks into from close
## by. The rest use the room's reflection probe, which costs nothing. Lipstick
## can be drawn on it, and `strokes` keeps the marks.

const LAYER := 4 # Render layer 3, which mirrors never draw.
const INK_DOTS := 420.0 # Per metre of glass.
const MOST_POINTS := 5000
const SHADES: Array[Color] = [Color("#b3202c"), Color("#d06a28"), Color("#c23c6c"), Color("#5c1a34"), Color("#d9a08c")]

const SHADER := "shader_type spatial;
uniform sampler2D view : filter_linear, repeat_disable;
uniform sampler2D ink : source_color, filter_linear, repeat_disable;
uniform float live = 0.0;
uniform float arch = 0.0;
uniform vec2 size = vec2(1.0);
void fragment() {
	vec2 at = (UV - 0.5) * size;
	float round_top = min(size.x, size.y) * 0.5;
	vec2 corner = vec2(at.x, min(at.y + size.y * 0.5 - round_top, 0.0));
	if (arch > 0.5 && length(corner) > round_top) discard;
	vec3 seen = texture(view, vec2(1.0 - UV.x, UV.y)).rgb;
	vec4 mark = texture(ink, UV);
	ALBEDO = mix(vec3(0.82, 0.85, 0.85) * (1.0 - live), mark.rgb, mark.a);
	METALLIC = 1.0 - mark.a;
	ROUGHNESS = mix(0.03, 0.4, mark.a);
	EMISSION = mix(seen * live * vec3(0.92, 0.94, 0.94), mark.rgb * 0.08, mark.a);
}"

static var _shader: Shader

@export var size := Vector2(1.0, 0.9)
@export var arch := false

## Lines of lipstick: [shade, x, y, x, y, ...] in dots from the top left.
var strokes: Array = []
## 0 for the probe's rough reflection, 1 for the true one.
var live := 0.0:
	set(value):
		live = value
		_glass.set_shader_parameter(&"live", smoothstep(0.0, 1.0, value))

var _glass := ShaderMaterial.new()
var _ink: Image
var _ink_texture: ImageTexture
var _mirrors: TvMirrors


static func make(new_size: Vector2, new_arch := false) -> TvMirror:
	var mirror := TvMirror.new()
	mirror.size = new_size
	mirror.arch = new_arch
	return mirror


func _ready() -> void:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = SHADER
	_glass.shader = _shader
	_glass.set_shader_parameter(&"size", size)
	_glass.set_shader_parameter(&"arch", 1.0 if arch else 0.0)
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = _glass
	mesh = quad
	layers = LAYER
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ink = Image.create_empty(roundi(size.x * INK_DOTS), roundi(size.y * INK_DOTS), false, Image.FORMAT_RGBA8)
	_ink_texture = ImageTexture.create_from_image(_ink)
	_glass.set_shader_parameter(&"ink", _ink_texture)
	_mirrors = TvMirrors.of(self)
	_mirrors.add(self)


func _exit_tree() -> void:
	if is_instance_valid(_mirrors):
		_mirrors.drop(self)


## The picture TvMirrors draws for this glass.
func show_view(view: Texture2D) -> void:
	_glass.set_shader_parameter(&"view", view)


## Where a camera's pixel falls on the glass, in dots. Outside the glass it is
## still a place, so a line can run off the edge.
func dot_under(camera: Camera3D, pixel: Vector2) -> Vector2:
	var glass := Plane(global_basis.z.normalized(), global_position)
	var hit: Variant = glass.intersects_ray(camera.project_ray_origin(pixel), camera.project_ray_normal(pixel))
	return to_dot(to_local(hit)) if hit != null else Vector2.INF


func to_dot(at: Vector3) -> Vector2:
	return Vector2(at.x + size.x / 2.0, size.y / 2.0 - at.y) * INK_DOTS


func from_dot(at: Vector2) -> Vector3:
	return Vector3(at.x / INK_DOTS - size.x / 2.0, size.y / 2.0 - at.y / INK_DOTS, 0.0)


func start_stroke(shade: int, at: Vector2) -> void:
	strokes.append([shade, roundi(at.x), roundi(at.y)])
	_mark(shade, at, at)
	_ink_texture.update(_ink)


func add_to_stroke(at: Vector2) -> void:
	var stroke: Array = strokes.back()
	var from := Vector2(stroke[-2], stroke[-1])
	if from.distance_to(at) < 3.0:
		return
	stroke.append_array([roundi(at.x), roundi(at.y)])
	_mark(stroke[0], from, at)
	_ink_texture.update(_ink)
	var points := 0
	for each: Array in strokes:
		points += each.size() / 2
	if points > MOST_POINTS and strokes.size() > 1: # The oldest line wears off.
		strokes.pop_front()
		redraw()


func wipe() -> void:
	strokes.clear()
	redraw()


func redraw() -> void:
	_ink.fill(Color.TRANSPARENT)
	for stroke: Array in strokes:
		var from := Vector2(stroke[1], stroke[2])
		_mark(int(stroke[0]), from, from)
		for i: int in range(3, stroke.size() - 1, 2):
			var to := Vector2(stroke[i], stroke[i + 1])
			_mark(int(stroke[0]), from, to)
			from = to
	_ink_texture.update(_ink)


func _mark(shade: int, from: Vector2, to: Vector2) -> void:
	var brush := _brush(shade)
	var area := Rect2i(Vector2i.ZERO, brush.get_size())
	var steps := maxi(ceili(from.distance_to(to) / 1.5), 1)
	for i: int in steps:
		_ink.blend_rect(brush, area, Vector2i(from.lerp(to, (i + 1.0) / steps)) - brush.get_size() / 2)


static var _brushes: Dictionary[int, Image] = {}


## A soft round dab with a waxy, broken edge.
static func _brush(shade: int) -> Image:
	if not _brushes.has(shade):
		var dab := Image.create_empty(9, 9, false, Image.FORMAT_RGBA8)
		for x: int in 9:
			for y: int in 9:
				var far := Vector2(x - 4, y - 4).length()
				var tint := SHADES[clampi(shade, 0, SHADES.size() - 1)]
				tint.a = clampf((4.2 - far) * 0.5, 0.0, 0.85)
				dab.set_pixel(x, y, tint)
		_brushes[shade] = dab
	return _brushes[shade]
