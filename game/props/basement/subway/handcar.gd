class_name SubwayHandcar
extends Prop
## A pump car on track 2, between the workshop and the end of the siding.

const LOW := -53.0
const HIGH := 60.0
const EASY := 0.42 ## Lost speed each second.
const FASTEST := 4.2

var speed := 0.0
var way := 1.0

var _rider: Player

var _station: PropStation
var _beam: Node3D
var _wheels: Array[Node3D] = []
var _stroke := 0.0
var _goal := 0.0
var _roll: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	_beam = pivot(Vector3(0, 1.45, 0))
	rounded(Vector3(1.7, 0.07, 0.09), 0.015, Vector3.ZERO, "subway_slats", _beam)
	for end: float in [-1.0, 1.0]:
		cylinder(0.019, 0.8, Vector3(end * 0.82, 0.02, 0), "#b9b4a8 r0.3 m0.8", _beam).rotation.x = PI / 2.0
		for z: float in [-0.72, 0.72]:
			var wheel := pivot(Vector3(end * 0.6, 0.5, z))
			cylinder(0.215, 0.06, Vector3.ZERO, "#57514b r0.4 m0.8", wheel).rotation.x = PI / 2.0
			for k: int in 3:
				var spoke := box(Vector3(0.4, 0.035, 0.066), Vector3.ZERO, "#8f2018 r0.5", wheel)
				spoke.rotation.z = PI * k / 3.0
			_wheels.append(wheel)
	_roll = loop("loop_subway_handcar", Vector3(0, 0.4, 0), -14.0, 30.0)
	_station = station("Ride the handcar", "", Vector3(1.8, 0.9, 1.1), Vector3(0, 1.15, 0.2), Vector3(-0.85, 2.35, 0), Vector3(6, 1.6, 0))
	_station.began.connect(_climb_on)
	_station.finished.connect(_get_off)
	_station.pressed.connect(_on_key)
	set_process(false)
	Blocks.light_from_probes(self)


func capture() -> Variant:
	return position.x


func restore(state: Variant) -> void:
	position.x = clampf(float(state), LOW, HIGH)


func _climb_on() -> void:
	_rider = _station.player
	set_process(true)
	_say()
	_turn_view()
	# Once the camera has left it, the body steps on too, so a save finds it there.
	await get_tree().create_timer(Player.STATION_SECONDS + 0.05).timeout
	if _station.in_use():
		_station.player.place(to_global(Vector3(-way * 0.85, 0.8, -0.2)))


func _say() -> void:
	_station.say_hint("[Space]  Pump     [S]  Brake     [A] [D]  Face %s     [Esc]  Get off" % ("west" if way > 0.0 else "east"))


func _turn_view() -> void:
	_station.view.transform = Transform3D(Basis.IDENTITY, Vector3(-way * 0.95, 1.2, -0.2)).looking_at(Vector3(way * 6.0, 0.3, -0.2))


## Onto the south platform, or onto the track bed where there is none.
func _get_off() -> void:
	var player := _rider
	if player == null or not is_inside_tree():
		return
	speed = 0.0
	var x := position.x
	var at := Vector3(x, SubwayLine.PLATFORM, 29.9)
	if x > -41.0 and x < 41.0:
		var column := roundf((x + 39.0) / 6.0) * 6.0 - 39.0
		if absf(x - column) < 0.8:
			at.x = column + 1.0
	else:
		at = Vector3(x, SubwayLine.BED, 29.45 if x > 0.0 else 26.2)
	var up := Building.elevation(FloorManager.containing(self).base)
	player.place(at + Vector3.UP * (up + 0.03))


func _on_key(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire") and _station.is_held():
		_goal = 1.0 if _goal <= 0.0 else -1.0
		speed += way * 0.62 * (1.0 - absf(speed) / FASTEST if speed * way > 0.0 else 1.0)
		sound("subway_pump_stroke", Vector3(0, 1.3, 0), -5.0, randf_range(0.94, 1.06))
		fact("subway_handcar")
	elif event.is_action_pressed(&"left") or event.is_action_pressed(&"right"):
		if absf(speed) < 0.6:
			way = -way
			speed = 0.0
			_say()
			_turn_view()


func _process(delta: float) -> void:
	var slowing := EASY + (2.6 if _station.stick().y > 0.4 else 0.0)
	speed = move_toward(speed, 0.0, slowing * delta)
	var old := position.x
	position.x = clampf(position.x + speed * delta, LOW, HIGH)
	if position.x == LOW or position.x == HIGH:
		if absf(speed) > 0.5:
			sound("subway_points", Vector3(0, 0.6, 0), -6.0)
		speed = 0.0
	var moved := position.x - old
	for wheel: Node3D in _wheels:
		wheel.rotation.z -= moved / 0.215
	if floori(old / 6.0) != floori(position.x / 6.0):
		sound("subway_joint", Vector3(0, 0.3, 0), -20.0, 1.4)
	_stroke = lerpf(_stroke, _goal, 1.0 - exp(-7.0 * delta))
	_beam.rotation.z = _stroke * 0.3
	var going := absf(speed) > 0.05
	if going != _roll.playing:
		_roll.playing = going
	_roll.pitch_scale = 0.6 + absf(speed) * 0.16
	if _station.in_use():
		_station.player.carry(Vector3(moved, 0, 0))
	elif not going:
		set_process(false)
