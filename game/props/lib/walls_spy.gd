class_name LibWallsSpy
extends Prop
## A spy hole with a sliding cover. The eye goes to the far side of the wall, or of
## whatever stands against it.
##
## Its origin is on the floor at the wall, and +Z is the side the player stands on.

const EYE := 1.62
const TURN := 34.0
const NOD := 20.0

@export var room := "the hall"
## How far above a standing eye it is. There is a step below a high one.
@export var rise := 0.0

var _station: PropStation
var _cover: Node3D
var _mask: CanvasLayer
var _dark: ShaderMaterial
var _look := Vector2.ZERO
var _out := 0.3
var _spent := 0.0


func _ready() -> void:
	_cover = pivot(hole() + Vector3(0, 0, 0.016))
	cylinder(0.034, 0.007, Vector3.ZERO, "lib_brass_loose", _cover).rotation.x = PI / 2.0
	cylinder(0.006, 0.02, Vector3(0.0, -0.018, 0.008), "lib_brass_loose", _cover).rotation.x = PI / 2.0
	cylinder(0.024, 0.004, hole() + Vector3(0, 0, 0.0135), "#050506 r1").rotation.x = PI / 2.0
	var label := words(room.trim_prefix("the ").to_upper(), 0.0135, hole() + Vector3(0, -0.17, 0.0168), Color("1c1a18"), "serif_bold")
	label.pixel_size = minf(label.pixel_size, 0.21 / label.font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x)
	label.visibility_range_end = 6.0
	_station = station("Look into " + room, "[Move]  Look about      [Esc]  Step back", Vector3(0.26, 0.34, 0.12), hole() + Vector3(0, -0.04, 0.06), hole() + Vector3(0, 0, -0.35), hole() + Vector3(0, 0, -2))
	_station.field_of_view = 62.0
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_station.pressed.connect(_on_pressed)
	set_process(false)


func hole() -> Vector3:
	return Vector3(0, EYE + rise, 0)


func _begin() -> void:
	_look = Vector2.ZERO
	_spent = 0.0
	_out = _reach()
	_aim()
	sound("lib_walls_cover", hole(), -8.0)
	create_tween().tween_property(_cover, ^"position:x", 0.052, 0.25).set_trans(Tween.TRANS_SINE)
	_mask = CanvasLayer.new()
	_mask.layer = 0
	var sheet := ColorRect.new()
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark = ShaderMaterial.new()
	_dark.shader = load("res://game/props/lib/walls_mask.gdshader") as Shader
	_dark.set_shader_parameter(&"open", 0.0)
	sheet.material = _dark
	_mask.add_child(sheet)
	add_child(_mask)
	var opening := create_tween()
	opening.tween_interval(Player.STATION_SECONDS)
	opening.tween_method(func(now: float) -> void: _dark.set_shader_parameter(&"open", now), 0.0, 1.0, 0.6).set_trans(Tween.TRANS_SINE)
	fact("lib_walls_spy")
	set_process(true)


func _end() -> void:
	set_process(false)
	_mask.queue_free()
	_mask = null
	_cover_up.call_deferred() # Not at once, as the floor may be going away.


func _cover_up() -> void:
	if not is_inside_tree():
		return
	create_tween().tween_property(_cover, ^"position:x", 0.0, 0.3).set_trans(Tween.TRANS_SINE)
	sound("lib_walls_cover", hole(), -12.0, 0.9)


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_look += (event as InputEventMouseMotion).screen_relative * Vector2(-1, -1) * 0.06
	elif event.is_action_pressed(&"interact") and _spent > 0.4:
		_station.leave()


func _process(delta: float) -> void:
	_spent += delta
	var stick := _station.stick()
	_look += Vector2(-stick.x, -stick.y) * 40.0 * delta
	_look = _look.clamp(Vector2(-TURN, -NOD), Vector2(TURN, NOD))
	_aim()
	var room_size := get_viewport().get_visible_rect().size
	_dark.set_shader_parameter(&"aspect", room_size.x / room_size.y)


func _aim() -> void:
	# The eye leans across the hole a little as it looks to one side.
	var lean := Vector3(-sin(deg_to_rad(_look.x)) * 0.05, 0, 0)
	var turn := Basis.from_euler(Vector3(deg_to_rad(_look.y), deg_to_rad(_look.x), 0))
	_station.aim(global_transform * Transform3D(turn, hole() + lean + Vector3(0, 0, -_out)))


## How far the hole goes: through the wall, and the back of any case standing against it.
func _reach() -> float:
	var space := get_world_3d().direct_space_state
	for far: float in [1.1, 0.75, 0.5]:
		var from := to_global(hole() + Vector3(0, 0, -far))
		var query := PhysicsRayQueryParameters3D.create(from, to_global(hole()), 1)
		query.hit_from_inside = true
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			return 0.3
		var gone := from.distance_to(hit.position)
		if gone > 0.02:
			return far - gone + 0.04
	return 0.3
