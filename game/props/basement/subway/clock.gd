class_name SubwayClock
extends Prop
## The station's clocks. All of them follow the regulator in the dispatcher's
## office, and stand still until somebody winds it.

const STOPPED := [0, 7]
const TURNS := 12

@export_enum("wall", "double", "regulator") var style := "wall"

static var wound := false

var turns := 0

var _hands: Array[Array] = []
var _pendulum: Node3D
var _key: Node3D
var _tick: AudioStreamPlayer3D
var _station: PropStation
var _swing := 0.0


func _ready() -> void:
	add_to_group(&"subway_clocks")
	match style:
		"wall":
			_face(Vector3(0, 0, 0.07), 0.27, 0.0)
		"double":
			_face(Vector3(0, 0, 0.09), 0.3, 0.0)
			_face(Vector3(0, 0, -0.09), 0.3, PI)
		"regulator":
			wound = false
			remember()
			_face(Vector3(0, 1.72, 0.13), 0.2, 0.0)
			_pendulum = pivot(Vector3(0, 1.5, 0.05))
			cylinder(0.006, 0.7, Vector3(0, -0.35, 0), "brass", _pendulum)
			var bob := cylinder(0.075, 0.02, Vector3(0, -0.72, 0), "brass", _pendulum)
			bob.rotation.x = PI / 2.0
			_key = pivot(Vector3(0.07, 1.66, 0.15))
			var stem := cylinder(0.008, 0.06, Vector3(0, 0, 0.02), "brass", _key)
			stem.rotation.x = PI / 2.0
			rounded(Vector3(0.075, 0.03, 0.008), 0.003, Vector3(0, 0, 0.055), "brass", _key)
			_tick = loop("loop_subway_clock", Vector3(0, 1.4, 0.1), -10.0, 11.0)
			_station = station("Wind the clock", "[Space]  Turn the key     [Esc]  Leave", Vector3(0.5, 0.9, 0.2), Vector3(0, 1.55, 0.18), Vector3(0, 1.66, 0.85), Vector3(0, 1.62, 0.1))
			_station.pressed.connect(_on_key)
	_set_hands()


func _exit_tree() -> void:
	if style == "regulator":
		wound = false


func capture() -> Variant:
	return wound


func restore(state: Variant) -> void:
	wound = bool(state)
	turns = TURNS if wound else 0


func _on_key(event: InputEvent) -> void:
	if not event.is_action_pressed(&"fire") or not _station.is_held():
		return
	if turns >= TURNS:
		Captions.say(self, "It is fully wound.")
		return
	turns += 1
	sound("subway_wind", Vector3(0, 1.66, 0.1), -4.0, 0.9 + turns * 0.015)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_key, ^"rotation:z", -PI * turns, 0.4)
	if turns == TURNS:
		wound = true
		Captions.say(self, "It begins to tick. Down the hall, others do too.")
		fact("subway_clock_wound")


func _physics_process(delta: float) -> void:
	if _pendulum != null:
		if wound:
			_swing += delta
			_pendulum.rotation.z = sin(_swing * PI) * 0.07
		if _tick.playing != wound:
			_tick.playing = wound
	if (Engine.get_physics_frames() + get_index()) % 30 == 0:
		_set_hands()


func _set_hands() -> void:
	var now := Time.get_time_dict_from_system()
	var hour: float = float(now.hour) + now.minute / 60.0 if wound else STOPPED[0] + STOPPED[1] / 60.0
	for pair: Array in _hands:
		(pair[0] as Node3D).rotation.z = -TAU * hour / 12.0
		(pair[1] as Node3D).rotation.z = -TAU * fmod(hour, 1.0)


func _face(at: Vector3, radius: float, turn: float) -> void:
	var dial := pivot(at)
	dial.rotation.y = turn
	var plate := cylinder(radius, 0.01, Vector3.ZERO, "#efe6cc r0.4 g0.35", dial)
	plate.rotation.x = PI / 2.0
	plate.visibility_range_end = 60.0
	for i: int in 12:
		var a := TAU * (i + 1) / 12.0
		var numeral := words(["I", "II", "III", "IIII", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII"][i], radius * 0.2, Vector3(sin(a), cos(a), 0) * radius * 0.8 + Vector3(0, 0, 0.007), Color("231d18"), "serif_bold", dial)
		numeral.rotation.z = -a
	var pair: Array[Node3D] = []
	for shape: Vector2 in [Vector2(0.035, 0.5), Vector2(0.022, 0.74)]:
		var hand := pivot(Vector3(0, 0, 0.012 + 0.004 * pair.size()), dial)
		box(Vector3(radius * shape.x * 2.0, radius * shape.y, 0.003), Vector3(0, radius * shape.y * 0.42, 0), "#1c1613 r0.5", hand).visibility_range_end = 40.0
		pair.append(hand)
	_hands.append(pair)
