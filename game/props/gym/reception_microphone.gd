class_name GymMicrophone
extends Prop
## Otis's microphone and his six recorded announcements. Now and then one goes
## out by itself, and a new name on the board gets one too.

const TAPES: Array[Array] = [["GOOD EVENING", "welcome"], ["NO RUNNING", "running"], ["TOWELS", "towels"], ["BROWN SHOES", "shoes"], ["LENGTHS", "lengths"], ["CLOSING", "closing"]]
const COLORS: Array[String] = [GymClub.WHITE, GymClub.YELLOW, GymClub.SKY, GymClub.ORANGE, GymClub.COBALT, GymClub.INK]
const PAUSE := Vector2(260, 520) # Seconds between announcements.

var _station: PropStation
var _keys: Array[MeshInstance3D] = []
var _on_air: MeshInstance3D
var _next := 0
var _until := 0
var _timer: Timer


func _ready() -> void:
	add_to_group(GymClub.LISTENERS)
	var plate := BowlingAssembly.new()
	var face := pivot(Vector3(0, 0.067, 0.018))
	face.rotation.x = 0.322
	for i: int in TAPES.size():
		plate.text(TAPES[i][0], 0.0095, _key_at(i) + Vector3(0, 0.0004, 0.02), GymClub.INK, "bold", Vector3(-90, 0, 0))
		plate.text(str(i + 1), 0.0095, _key_at(i) + Vector3(-0.036, 0.0004, 0), GymClub.INK, "bold", Vector3(-90, 0, 0))
		_keys.append(rounded(Vector3(0.05, 0.012, 0.02), 0.004, _key_at(i) + Vector3(0, 0.003, 0), COLORS[i], face))
	part(plate.build(), Vector3.ZERO, face)
	_on_air = ball(0.008, Vector3(0.15, 0.094, -0.06), "#4a1512 r0.3")
	var mic := BowlingAssembly.new()
	mic.tube([Vector3(0, 0.08, -0.07), Vector3(0, 0.16, -0.08), Vector3(0, 0.24, -0.06), Vector3(0, 0.29, 0.0)], 0.006, GymReception.CHROME)
	mic.lathe([Vector2(0, -0.03), Vector2(0.013, -0.03), Vector2(0.018, -0.01), Vector2(0.018, 0.004)], Vector3(0, 0.3, 0.02), GymClub.INK, Vector3(65, 0, 0))
	mic.ball(Vector3.ONE * 0.044, Vector3(0, 0.308, 0.034), GymReception.CHROME)
	part(mic.build(), Vector3.ZERO)
	_station = station("Use the microphone", "[1] to [6]  Play an announcement      [Space]  Tap the microphone      [Esc]  Step back", Vector3(0.36, 0.3, 0.2), Vector3(0, 0.16, 0.01), Vector3(0, 0.5, 0.36), Vector3(0, 0.1, 0.0))
	_station.field_of_view = 52.0
	_station.pressed.connect(func(event: InputEvent) -> void:
		var which := Captions.picked(event)
		if which >= 0 and which < TAPES.size():
			play_tape(which)
		elif event.is_action_pressed(&"fire") and _station.is_held():
			_glow(1.0)
			GymSpeaker.play(self, "gym_reception_mic"))
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.timeout.connect(func() -> void:
		if not _station.in_use():
			GymSpeaker.announce(self, TAPES[_next % TAPES.size()][1])
			_glow(8.0)
			_next += 1
		_timer.start(randf_range(PAUSE.x, PAUSE.y)))
	add_child(_timer)
	_timer.start(randf_range(PAUSE.x, PAUSE.y))


func heard(what: StringName, details: Dictionary) -> void:
	if what == &"record" and details.get("beats_board", false) and is_inside_tree():
		await get_tree().create_timer(6.0, false).timeout
		play_line("record")


func play_tape(which: int) -> void:
	sound("button", _keys[which].position, -8.0, 0.9)
	var press := create_tween()
	press.tween_property(_keys[which], "position:y", _key_at(which).y - 0.002, 0.05)
	press.tween_property(_keys[which], "position:y", _key_at(which).y + 0.003, 0.15)
	play_line(TAPES[which][1])


## One at a time: a line already going out is not talked over.
func play_line(line: String) -> void:
	if Time.get_ticks_msec() < _until:
		return
	_until = Time.get_ticks_msec() + 6000
	_glow(8.0)
	GymSpeaker.announce(self, line)
	fact("gym_microphone")


func _key_at(i: int) -> Vector3:
	return Vector3(-0.115 + (i % 3) * 0.115, 0.002, -0.028 + (i / 3) * 0.05)


func _glow(seconds: float) -> void:
	_on_air.material_override = Blocks.paint("#ff4a30 r0.3 g2")
	await get_tree().create_timer(seconds, false).timeout
	_on_air.material_override = null
