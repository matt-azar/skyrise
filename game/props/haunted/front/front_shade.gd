class_name HauntedFrontShade
extends Prop
## A blind behind an upstairs window that lights now and then with somebody's
## shadow crossing it. It can only be seen from the yard. A knock at the front
## door makes the shadow stop and turn. Once the house is at peace it stays lit.
##
## The origin is the middle of the sill on the outside, facing the yard.

const GROUP := &"haunted_front_shades"
const PLACES: Array[String] = ["yard", "scaffold"]

## 0 a woman, 1 a man, 2 a child.
@export_range(0, 2) var who := 0
@export var size := Vector2(1.06, 2.02)

var showing := false

var _blind: MeshInstance3D
var _wait := 0.0
var _tween: Tween


func _ready() -> void:
	add_to_group(GROUP)
	var quad := QuadMesh.new()
	quad.size = size
	_blind = part(quad, Vector3(0, size.y / 2.0, 0))
	_blind.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var paint := ShaderMaterial.new()
	paint.shader = load("res://game/props/haunted/front/front_shade.gdshader") as Shader
	_blind.material_override = paint
	_blind.set_instance_shader_parameter(&"who", float(who))
	_blind.hide()
	_wait = randf_range(4.0, 22.0)
	var house := HauntedHouse.of(self)
	if house == null:
		return
	house.news.connect(func(what: StringName, _about: Dictionary) -> void:
		if what == &"knock":
			_heed())
	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.autostart = true
	timer.timeout.connect(_tick)
	add_child(timer)


## Lights up while somebody crosses.
func pass_by() -> void:
	if showing:
		return
	var way := 1.0 if randf() < 0.5 else -1.0
	showing = true
	_blind.show()
	_set_turned(0.0)
	_set_walk(-way * 0.75)
	_start()
	_tween.tween_method(_set_glow, 0.0, 1.0, 1.4)
	if randf() < 0.45: # Stops to look out.
		_tween.tween_method(_set_walk, -way * 0.75, 0.0, 3.4)
		_tween.tween_method(_set_turned, 0.0, 1.0, 0.8)
		_tween.tween_interval(2.6)
		_tween.tween_method(_set_turned, 1.0, 0.0, 0.8)
		_tween.tween_method(_set_walk, 0.0, way * 0.75, 3.0)
	else:
		_tween.tween_method(_set_walk, -way * 0.75, way * 0.75, 6.0)
	_go_dark()


func _heed() -> void:
	if who != 0 and not showing: # The lady of the house hears it, wherever she is.
		return
	showing = true
	_blind.show()
	_start()
	_tween.tween_method(_set_glow, 0.2, 1.0, 0.5)
	_tween.tween_method(_set_walk, -0.35, 0.0, 1.0)
	_tween.tween_method(_set_turned, 0.0, 1.0, 0.5)
	_tween.tween_interval(4.0)
	_go_dark()


func _go_dark() -> void:
	_tween.tween_method(_set_glow, 1.0, 0.0, 0.9)
	_tween.tween_callback(func() -> void:
		showing = false
		_blind.hide()
		_wait = randf_range(14.0, 45.0))


func _tick() -> void:
	var house := HauntedHouse.of(self)
	if house == null or not house.player_place() in PLACES:
		return
	if house.is_at_peace():
		if not showing:
			showing = true
			_blind.show()
			_set_walk(-3.0)
			_start()
			_tween.tween_method(_set_glow, 0.0, 0.9, 2.0)
		return
	_wait -= 1.0
	if _wait <= 0.0 and get_tree().get_nodes_in_group(GROUP).all(func(other: Node) -> bool: return not (other as HauntedFrontShade).showing):
		pass_by()


func _start() -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()


func _set_glow(now: float) -> void:
	_blind.set_instance_shader_parameter(&"glow", now)


func _set_walk(now: float) -> void:
	_blind.set_instance_shader_parameter(&"walk", now)


func _set_turned(now: float) -> void:
	_blind.set_instance_shader_parameter(&"turned", now)
