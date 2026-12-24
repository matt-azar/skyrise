class_name PromenadeViewer
extends Prop
## Opera glasses on a post. They zoom, turn with the player's eyes, and shut
## when their time is up. Whoever uses them stands at +z.

const PIVOT := Vector3(0, 1.36, 0)
const TIME := 80.0 # Seconds for a coin. The coins were left in it.
const WIDEST := 26.0
const NARROWEST := 7.0
const REACH := Vector2(0.95, 0.55) # How far they turn, in radians.

## Where they point before anyone touches them, in degrees below level.
@export var droop := 8.0

var left := 0.0
var zoom := 18.0
var aim := Vector2.ZERO # Yaw and pitch.

var _station: PropStation
var _head: Node3D
var _mask: CanvasLayer
var _shade: ShaderMaterial
var _shut := 1.0
var _shown_zoom := 18.0
var _last_step := 0


func _ready() -> void:
	aim.y = -deg_to_rad(droop)
	_head = pivot(PIVOT)
	const IRON := "#33090c r0.4 m0.4"
	for side: float in [-1.0, 1.0]:
		lathe([Vector2(0.0, -0.1), Vector2(0.026, -0.1), Vector2(0.03, -0.094), Vector2(0.027, -0.07), Vector2(0.036, -0.06), Vector2(0.038, 0.02), Vector2(0.05, 0.05), Vector2(0.054, 0.11), Vector2(0.058, 0.115), Vector2(0.058, 0.13), Vector2(0.05, 0.13), Vector2(0.046, 0.118)],
				Vector3(side * 0.062, 0, 0), "brass", _head).rotation.x = -PI / 2.0
		cylinder(0.047, 0.002, Vector3(side * 0.062, 0, -0.117), "#10181c r0.04 m0.3", _head).rotation.x = PI / 2.0
		cylinder(0.024, 0.002, Vector3(side * 0.062, 0, 0.1005), "#10181c r0.04 m0.3", _head).rotation.x = PI / 2.0
		cylinder(0.0385, 0.05, Vector3(side * 0.062, 0, 0.02), IRON, _head).rotation.x = PI / 2.0
	rounded(Vector3(0.12, 0.045, 0.1), 0.012, Vector3(0, 0, 0.0), IRON, _head)
	cylinder(0.014, 0.05, Vector3(0, 0.032, 0.0), "brass", _head).rotation.z = PI / 2.0
	rounded(Vector3(0.09, 0.12, 0.1), 0.012, Vector3(0, -0.105, 0.0), IRON, _head)
	box(Vector3(0.05, 0.06, 0.004), Vector3(0, -0.1, 0.051), "brass", _head)
	box(Vector3(0.004, 0.026, 0.002), Vector3(0, -0.1, 0.0536), "plastic_black", _head)
	ManagerParts.merge(_head)
	for side: float in [-1.0, 1.0]: # The fork that holds them.
		tube([Vector3(0, 1.08, 0), Vector3(side * 0.09, 1.12, 0), Vector3(side * 0.128, 1.2, 0), Vector3(side * 0.128, 1.36, 0)], 0.011, "brass")
		cylinder(0.02, 0.024, Vector3(side * 0.128, 1.36, 0), "brass").rotation.z = PI / 2.0
	_station = station("Look through the opera glasses", "Mouse or [A] [D]  Look around      [W] [S]  Zoom", Vector3(0.34, 0.36, 0.34), PIVOT, PIVOT, PIVOT + Vector3.FORWARD)
	_station.field_of_view = zoom
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_begin)
	_station.finished.connect(func() -> void:
		_mask.hide()
		_head.show())
	_shade = ShaderMaterial.new()
	_shade.shader = load("res://game/theater/promenade_viewer.gdshader") as Shader
	_mask = CanvasLayer.new()
	_mask.layer = 0
	var cover := ColorRect.new()
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.material = _shade
	_mask.add_child(cover)
	_mask.hide()
	add_child(_mask)
	_turn()
	set_process(false)
	Blocks.light_from_probes(self)


func _begin() -> void:
	set_process(true)
	_shut = 1.0
	left = 0.0
	drop_coin()
	await get_tree().create_timer(Player.STATION_SECONDS * 0.6).timeout
	if _station.in_use():
		_head.hide()
		_mask.show()


func drop_coin() -> void:
	left = TIME
	sound("button", PIVOT, -10.0, 1.4)
	sound("foley_ratchet", PIVOT, -18.0, 1.4)
	_station.say_hint(_station.hint)


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		look(-(event as InputEventMouseMotion).screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity * _shown_zoom / 60.0)
	elif event is InputEventMouseButton and event.is_pressed():
		match (event as InputEventMouseButton).button_index:
			MOUSE_BUTTON_WHEEL_UP:
				set_zoom(zoom * 0.88)
			MOUSE_BUTTON_WHEEL_DOWN:
				set_zoom(zoom / 0.88)
	if event.is_action_pressed(&"interact") and left <= 0.0:
		drop_coin()


func look(by: Vector2) -> void:
	aim.x = clampf(aim.x + by.x, -REACH.x, REACH.x)
	aim.y = clampf(aim.y + by.y, -REACH.y, REACH.y * 0.6)
	_turn()


func set_zoom(to: float) -> void:
	zoom = clampf(to, NARROWEST, WIDEST)
	if roundi(zoom) != _last_step:
		_last_step = roundi(zoom)
		sound("click", PIVOT, -26.0, 1.8)


func _turn() -> void:
	_head.rotation = Vector3(aim.y, aim.x, 0)
	_station.aim(global_transform * Transform3D(Basis.from_euler(Vector3(aim.y, aim.x, 0)), PIVOT + Basis.from_euler(Vector3(aim.y, aim.x, 0)) * Vector3(0, 0, -0.13)))


func _process(delta: float) -> void:
	if not _station.in_use():
		set_process(false)
		return
	var push := _station.stick()
	var gaze := Input.get_vector(&"look_right", &"look_left", &"look_down", &"look_up")
	look(Vector2(-push.x + gaze.x, gaze.y) * deg_to_rad(_shown_zoom) * 0.7 * delta)
	if absf(push.y) > 0.1:
		set_zoom(zoom * exp(push.y * 1.1 * delta))
	_shown_zoom = lerpf(_shown_zoom, zoom, 1.0 - exp(-9.0 * delta))
	_station.field_of_view = _shown_zoom
	var was := left
	left = maxf(left - delta, 0.0)
	if was > 0.0 and left == 0.0:
		sound("breaker", PIVOT, -10.0, 1.6)
		_station.player.hint_changed.emit("[E]  Another coin")
	_shut = move_toward(_shut, 0.0 if left > 0.0 else 1.0, delta * 3.5)
	_shade.set_shader_parameter(&"shut", _shut)
	var window := get_viewport().get_visible_rect().size
	_shade.set_shader_parameter(&"aspect", window.x / window.y)
