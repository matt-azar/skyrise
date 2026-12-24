class_name MobyDeepAdrift
extends Prop
## The stem of a boat with a loop of rope to hold. Let go, and you go up as Pip
## did, to a blue day with nobody in it, until the sea takes you down again.

const START := Vector3(0, 1.5, 0.75)
const TOP := 4.95
const RISE := 9.0
const DAY_AT := 7.0
const SINK_AT := 33.0
const DONE := 42.0
const LINES: Dictionary[float, String] = {
	9.5: "“It was a beautiful, bounteous, blue day; the spangled sea calm and cool, and flatly stretching away, all round, to the horizon…”",
	18.0: "“Now, in calm weather, to swim in the open ocean is as easy to the practised swimmer as to ride in a spring-carriage ashore.”",
	26.0: "“But the awful lonesomeness is intolerable.”",
	35.0: "“Not drowned entirely, though. Rather carried down alive to wondrous depths…”",
}

var times := 0

var _station: PropStation
var _dome: MeshInstance3D
var _day: ShaderMaterial
var _air: AudioStreamPlayer3D
var _age := 0.0
var _yaw := 0.0
var _pitch := 0.0
var _said := 0


func _ready() -> void:
	MobyDeep.add(self, "post")
	_station = station("Let go of the boat", "Look around     [Esc]  Take hold again", Vector3(0.4, 1.1, 0.4), Vector3(0, 0.6, 0), START, START + Vector3(0, 0.1, 1.0))
	_station.pressed.connect(_look)
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_day = ShaderMaterial.new()
	_day.shader = load("res://game/props/moby/deep_horizon.gdshader")
	_day.render_priority = 100
	_day.set_shader_parameter(&"grain", load(MobyDeep.GRAIN))
	_dome = MobyDeep.show_mesh(self, Shapes.sphere(Vector3.ONE * 0.6, null, 16), _day)
	_dome.top_level = true
	_dome.visible = false
	_air = loop("loop_moby_deep_day", Vector3(0, TOP, 0), 0.0, 20.0)
	remember()


func is_adrift() -> bool:
	return _station.in_use()


func _begin() -> void:
	_age = 0.0
	_said = 0
	_yaw = global_rotation.y + PI
	_pitch = 0.0
	times += 1
	sound("moby_deep_let_go", START)
	_air.volume_linear = 0.0
	_air.play()


func _end() -> void:
	_dome.visible = false
	_air.stop()
	_hear(0.0)
	Captions.hush(self)
	_station.aim(global_transform * Transform3D(Basis(Vector3.UP, PI), START))


func _look(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		var by := motion.screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity
		_yaw = wrapf(_yaw - by.x, -PI, PI)
		_pitch = clampf(_pitch - by.y, -1.3, 1.3)


func _process(delta: float) -> void:
	if not _station.in_use():
		return
	_age += delta
	var stick := Input.get_vector(&"look_right", &"look_left", &"look_down", &"look_up")
	_yaw = wrapf(_yaw + stick.x * delta * 2.0, -PI, PI)
	_pitch = clampf(_pitch + stick.y * delta * 2.0, -1.3, 1.3)
	var up := smoothstep(0.0, RISE, _age) * (1.0 - smoothstep(SINK_AT, DONE, _age))
	var at := START + Vector3(sin(_age * 0.4) * 0.12, 0, cos(_age * 0.33) * 0.1) * up
	at.y = lerpf(START.y, TOP, up) + sin(_age * 0.9) * 0.05 * up
	var roll := sin(_age * 0.5) * 0.03 * up
	_station.aim(Transform3D(Basis.from_euler(Vector3(_pitch, _yaw, roll)), to_global(at)))
	var day := smoothstep(DAY_AT, DAY_AT + 2.5, _age) * (1.0 - smoothstep(SINK_AT + 1.0, SINK_AT + 3.5, _age))
	_dome.visible = day > 0.0
	if _dome.visible:
		_dome.global_position = get_viewport().get_camera_3d().global_position
		_day.set_shader_parameter(&"day", day)
		_day.set_shader_parameter(&"ring", smoothstep(DAY_AT + 2.0, SINK_AT - 4.0, _age))
		_day.set_shader_parameter(&"gone", clampf((_age - DAY_AT) / 20.0, 0.0, 1.0))
		_day.set_shader_parameter(&"under", smoothstep(SINK_AT - 0.4, SINK_AT + 1.2, _age))
	_air.volume_linear = day
	_hear(day)
	var moments := LINES.keys()
	if _said < moments.size() and _age >= float(moments[_said]):
		Captions.say(self, LINES[moments[_said]], 7.0)
		_said += 1
	if _age >= DONE:
		_station.leave()


func _hear(above: float) -> void:
	var sea := get_tree().get_first_node_in_group(MobyDeepSea.GROUP) as MobyDeepSea if is_inside_tree() else null
	if sea != null:
		sea.above = above


func capture() -> Dictionary:
	return {"times": times}


func restore(state: Dictionary) -> void:
	times = int(state.get("times", 0))
