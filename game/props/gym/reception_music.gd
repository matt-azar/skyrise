extends Prop
## The set that plays in the lounge. The large knob turns it up, round to off
## again, and the small one changes the tune.

const TUNES: Array[String] = ["loop_gym_reception_tune_1", "loop_gym_reception_tune_2"]
const NAMES: Array[String] = ["1  LENGTHS", "2  THE SHALLOW END"]
const STEPS := 6

var volume := 2
var tune := 0

var _speaker: AudioStreamPlayer3D
var _knob: Node3D
var _picker: Node3D
var _lamp: MeshInstance3D
var _shown: Label3D
var _handle: Interactable


func _ready() -> void:
	remember()
	var made := BowlingAssembly.new()
	made.text("VOLUME", 0.013, Vector3(0.065, 0.058, 0.1335), GymClub.WHITE, "bold")
	made.text("TUNE", 0.013, Vector3(0.15, 0.058, 0.1335), GymClub.WHITE, "bold")
	for i: int in STEPS:
		var turn := _angle(i)
		made.box(Vector3(0.0025, 0.008, 0.001), Vector3(0.065, 0.1, 0.1335) + Vector3(-sin(turn), cos(turn), 0) * 0.036, GymClub.YELLOW if i > 0 else GymClub.WHITE, Vector3(0, 0, rad_to_deg(turn)))
	part(made.build(), Vector3.ZERO)
	_knob = _make_knob(Vector3(0.065, 0.1, 0.142), 0.024)
	_picker = _make_knob(Vector3(0.15, 0.1, 0.142), 0.015)
	_lamp = ball(0.006, Vector3(0.175, 0.16, 0.134), "#3a2020 r0.3")
	_shown = words("", 0.0135, Vector3(0.09, 0.16, 0.1345), Color("f2b632"), "bold")
	_speaker = loop(TUNES[0], Vector3(0, 0.1, 0.15), 0.0, 20.0)
	_handle = handle("", Vector3(0.085, 0.09, 0.05), Vector3(0.065, 0.1, 0.15), func(_player: Player) -> void:
		sound("click", Vector3(0.065, 0.1, 0.15), -14.0, 0.8)
		_apply(posmod(volume + 1, STEPS), tune))
	handle("Change the tune", Vector3(0.07, 0.09, 0.05), Vector3(0.155, 0.1, 0.15), func(_player: Player) -> void:
		sound("click", Vector3(0.15, 0.1, 0.15), -12.0, 1.1)
		_apply(maxi(volume, 1), posmod(tune + 1, TUNES.size())))
	_apply(volume, tune)


func capture() -> Variant:
	return [volume, tune]


func restore(state: Variant) -> void:
	_apply(int(state[0]), int(state[1]))


func _angle(step: int) -> float:
	return deg_to_rad(130.0 - step * 52.0)


func _make_knob(at: Vector3, radius: float) -> Node3D:
	var knob := pivot(at)
	var made := BowlingAssembly.new()
	made.cylinder(radius, 0.02, Vector3.ZERO, GymReception.CHROME, Vector3(90, 0, 0), 28)
	made.box(Vector3(0.003, radius * 0.8, 0.001), Vector3(0, radius * 0.5, 0.0105), GymClub.ORANGE)
	part(made.build(), Vector3.ZERO, knob)
	return knob


func _apply(new_volume: int, new_tune: int) -> void:
	volume = new_volume
	_handle.prompt = "Turn it up" if volume < STEPS - 1 else "Turn it off"
	if volume == 0:
		_handle.prompt = "Turn on the music"
	if tune != new_tune or not _speaker.playing:
		tune = new_tune
		_speaker.stream = Sounds.stream(TUNES[tune])
		if volume > 0 and is_inside_tree():
			_speaker.play()
	if volume == 0:
		_speaker.stop()
	_speaker.volume_db = -34.0 + volume * 5.5
	_knob.rotation.z = _angle(volume)
	_picker.rotation.z = 0.6 - tune * 1.2
	_lamp.material_override = Blocks.paint("#ff8a40 r0.3 g2") if volume > 0 else null
	_shown.text = NAMES[tune] if volume > 0 else "OFF"
