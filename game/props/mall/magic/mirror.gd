extends Prop
## A funhouse mirror with a real reflection. The lever changes how it bends.
## You are never in it, which the sign puts down to the glass.

const Kit := preload("res://game/props/mall/magic/kit.gd")
const SIZE := Vector2(1.1, 2.0)
const MIDDLE := 1.15
const SPARE := 1.35 # The picture is wider than the glass, so it can bend.
const NEAR := 5.5
const SHOP := 21.0 # From the glass past the back wall, behind the little theater.
const BENDS: Array[String] = ["Flat", "Long", "Wide", "Wavy", "Upside down"]
const GLASS := "shader_type spatial;
render_mode unshaded;
uniform sampler2D picture : source_color, filter_linear;
uniform float spare = 1.35;
uniform vec3 bend; // Across, up, wave.
uniform float flip = 1.0;
void fragment() {
	vec2 at = UV - vec2(0.5);
	at.x = -at.x; // The camera stands behind the glass.
	at.y *= flip;
	float bulge = 1.0 - 4.0 * at.y * at.y;
	float middle = 1.0 - 4.0 * at.x * at.x;
	at.x *= 1.0 + bend.x * bulge;
	at.y *= 1.0 + bend.y * middle;
	at.x += bend.z * sin(at.y * 14.0) * 0.09;
	at.y += bend.z * sin(at.y * 9.0) * 0.04;
	vec2 look = clamp(at / spare, vec2(-0.5), vec2(0.5)) + vec2(0.5);
	vec3 seen = texture(picture, look).rgb;
	float rim = smoothstep(0.5, 0.46, abs(UV.x - 0.5)) * smoothstep(0.5, 0.48, abs(UV.y - 0.5));
	ALBEDO = seen * vec3(0.93, 0.98, 0.97) * mix(0.6, 1.0, rim) + vec3(0.012, 0.015, 0.018);
}"

var which := 1

var _picture: SubViewport
var _camera: Camera3D
var _material: ShaderMaterial
var _lever: Node3D
var _label: Label3D
var _next := 0.0
var _first := true


func _ready() -> void:
	remember()
	_picture = SubViewport.new()
	SecondView.mirror(_picture)
	_picture.size = Vector2i(330, 600)
	_picture.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_picture)
	_camera = Camera3D.new()
	_camera.cull_mask = 1 | (1 << (Theater.ONLY_ON_FILM - 1))
	_picture.add_child(_camera)
	_material = ShaderMaterial.new()
	_material.shader = Shader.new()
	_material.shader.code = GLASS
	_material.set_shader_parameter(&"picture", _picture.get_texture())
	_material.set_shader_parameter(&"spare", SPARE)
	var glass := QuadMesh.new()
	glass.size = SIZE
	glass.material = _material
	part(glass, Vector3(0, MIDDLE, 0.05)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lever = pivot(Vector3(0.72, 1.05, 0.08))
	cylinder(0.009, 0.2, Vector3(0, 0.1, 0), "chrome", _lever)
	ball(0.026, Vector3(0, 0.21, 0), "#d02c34 r0.3", _lever)
	_label = words("", 0.034, Vector3(0.72, 0.9, 0.07), Color("ffe0a0"), "script")
	handle("Bend the mirror", Vector3(0.26, 0.5, 0.24), Vector3(0.72, 1.08, 0.1), func(_player: Player) -> void:
		sound("switch", Vector3(0.7, 1.0, 0), -8.0)
		sound("mall_magic_sproing", Vector3(0, 1.0, 0), -18.0, 0.6)
		_bend((which + 1) % BENDS.size()))
	_bend(which, true)


func capture() -> Variant:
	return which


func restore(state: Variant) -> void:
	_bend(int(state), true)


func _bend(now: int, instant := false) -> void:
	which = now
	_label.text = BENDS[now]
	var goal: Vector3 = [Vector3.ZERO, Vector3(0.3, -0.42, 0), Vector3(-0.55, 0.28, 0), Vector3(0, 0, 1), Vector3(0.1, 0, 0.25)][now]
	_material.set_shader_parameter(&"flip", -1.0 if now == 4 else 1.0)
	var tilt := deg_to_rad(-44.0 + now * 22.0)
	if instant:
		_material.set_shader_parameter(&"bend", goal)
		_lever.rotation.x = tilt
		return
	var from: Vector3 = _material.get_shader_parameter(&"bend")
	create_tween().tween_method(func(at: Vector3) -> void: _material.set_shader_parameter(&"bend", at), from, goal, 0.8).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	create_tween().tween_property(_lever, "rotation:x", tilt, 0.25)


func _process(delta: float) -> void:
	_next -= delta
	if _next > 0.0:
		return
	_next = 0.05
	var seen_by := Kit.eyes(self)
	if seen_by == null:
		return
	var eye := to_local(seen_by.global_position)
	var away := eye.distance_to(Vector3(0, MIDDLE, 0))
	if not _first and (eye.z < 0.1 or away > NEAR or not SecondView.is_in_view(seen_by, self, SIZE, Vector3(0, MIDDLE, 0.05))):
		return
	if away > 40.0:
		return
	if away > 3.0:
		_next = 0.1
	_first = false
	# Behind the glass, as far as the player is in front of it, looking out.
	var deep := maxf(eye.z, 0.12) if away <= NEAR else 2.0
	var from := Vector3(eye.x, eye.y, -deep) if away <= NEAR else Vector3(0, 1.6, -2.0)
	_camera.global_transform = global_transform * Transform3D(Basis(Vector3.UP, PI), from + Vector3(0, 0, 0.05))
	_camera.set_frustum(SIZE.y * SPARE, Vector2(from.x, MIDDLE - from.y), deep, deep + SHOP)
	_picture.render_target_update_mode = SubViewport.UPDATE_ONCE
