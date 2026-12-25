class_name MobyCabinWhite
extends Prop
## A pale shape beyond the stern windows, faint and very rare. It starts while
## nobody is looking out, goes slowly south and stops the same way. Nothing
## announces it. The origin is at the windows, facing out.

const FAR := 46.0
const LONG := 17.0
const LASTS := 70.0 ## Seconds to cross.
const REST := 900.0 ## At least this long between two of them.
const CHANCE := 0.04
const EVERY := 6.0

var showing := false
var waited := 60.0

var _body: Node3D
var _shade: ShaderMaterial
var _along := 0.0
var _flukes: Node3D


func _ready() -> void:
	_shade = ShaderMaterial.new()
	_shade.shader = load("res://game/props/moby/cabin_white.gdshader")
	var timer := Timer.new()
	timer.wait_time = EVERY
	timer.autostart = true
	timer.timeout.connect(_consider)
	add_child(timer)
	set_process(false)


## True if the player could see out: they are in the cabin and face the stern.
func is_watched() -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	var local := to_local(camera.global_position)
	var inside := local.z < 0.5 and local.z > -8.5 and absf(local.x) < 6.5 and absf(local.y - 1.4) < 2.0
	return inside and (global_basis.inverse() * -camera.global_basis.z).z > -0.1


func _consider() -> void:
	waited += EVERY
	if showing or waited < REST or randf() > CHANCE:
		return
	var player := MobyCabinKit.player_near(self)
	if player != null and player.global_position.distance_to(global_position) < 16.0 and not is_watched():
		appear()


func appear() -> void:
	showing = true
	waited = 0.0
	_along = 0.3 # Already on its way, so that it does not fade in while seen.
	if _body == null:
		_make()
	_body.show()
	set_process(true)


func _make() -> void:
	_body = pivot(Vector3(0, -2.6, FAR))
	var outline := PackedVector2Array([Vector2(0, -0.5), Vector2(0.72, -0.5), Vector2(0.98, -0.47), Vector2(1.06, -0.36), Vector2(1.08, -0.2), Vector2(1.03, -0.02), Vector2(0.9, 0.12), Vector2(0.62, 0.26), Vector2(0.33, 0.39), Vector2(0.17, 0.47), Vector2(0.08, 0.5), Vector2(0, 0.5)])
	for i: int in outline.size():
		outline[i] = Vector2(outline[i].x * LONG * 0.125, outline[i].y * LONG)
	var back := MeshInstance3D.new() # Spun upright, then laid along his way.
	back.mesh = Shapes.lathe(outline, _shade, 28, Vector2(0.86, 1.12))
	back.rotation = Vector3(0, 0, PI / 2.0)
	_body.add_child(back)
	var hump := MeshInstance3D.new()
	hump.mesh = Shapes.sphere(Vector3(4.2, 1.9, 1.3), _shade, 16)
	hump.position = Vector3(-2.2, 1.85, 0)
	_body.add_child(hump)
	_flukes = Node3D.new()
	_flukes.position = Vector3(-LONG * 0.47, 0, 0)
	_body.add_child(_flukes)
	var tail := MeshInstance3D.new()
	tail.mesh = Shapes.prism(PackedVector2Array([Vector2(0, 0.5), Vector2(1.0, 0.1), Vector2(2.3, -1.0), Vector2(2.5, -1.7), Vector2(1.3, -1.4), Vector2(0, -1.0), Vector2(-1.3, -1.4), Vector2(-2.5, -1.7), Vector2(-2.3, -1.0), Vector2(-1.0, 0.1)]), 0.22, _shade)
	tail.rotation = Vector3(PI / 2.0, 0, PI / 2.0)
	_flukes.add_child(tail)
	for node: Node in _body.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	_along += delta / LASTS
	var time := _along * LASTS
	_body.position = Vector3(lerpf(-30.0, 34.0, _along), -2.8 + 0.7 * sin(time * 0.35), FAR + 4.0 * _along)
	_body.rotation.z = 0.05 * cos(time * 0.35)
	_flukes.rotation.z = 0.28 * sin(time * 0.7)
	_shade.set_shader_parameter(&"amount", 0.3 * smoothstep(0.0, 0.12, _along) * smoothstep(1.0, 0.85, _along))
	if _along >= 1.0 or (_along > 0.45 and not is_watched()):
		showing = false
		_body.hide()
		set_process(false)
