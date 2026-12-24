class_name MobyTownDoor
extends Prop
## A door that stays shut, with company behind it. The wall is at -Z.

## "sword_fish", the inn that is too jolly, or "scold", Mrs. Hussey's back kitchen.
@export var what := "sword_fish"

const SCOLDS: Array[String] = ["scold_1", "scold_2", "scold_3", "scold_4"]
const JOLLY_SECONDS := 4.0

var heard := 0

var _voice: Voice
var _noise: AudioStreamPlayer3D
var _panes: MeshInstance3D


func _ready() -> void:
	var made := BowlingAssembly.new()
	var wide := 0.92
	var wood := "#4a1f1a r0.7" if what == "sword_fish" else "moby_beam_loose"
	made.box(Vector3(wide, 2.05, 0.05), Vector3(0, 1.025, 0.11), wood)
	for side: float in [-1.0, 1.0]:
		made.box(Vector3(0.13, 2.18, 0.1), Vector3(side * (wide / 2.0 + 0.065), 1.09, 0.13), "#24292b r0.75")
	made.box(Vector3(wide + 0.3, 0.15, 0.12), Vector3(0, 2.13, 0.14), "#24292b r0.75")
	made.box(Vector3(wide + 0.36, 0.035, 0.2), Vector3(0, 2.22, 0.16), "#24292b r0.75")
	made.box(Vector3(wide, 0.03, 0.22), Vector3(0, 0.015, 0.18), "#5c6062 r0.9")
	made.rounded(Vector3(0.03, 0.12, 0.04), 0.012, Vector3(wide / 2.0 - 0.08, 1.0, 0.16), "#26282a r0.6 m0.6")
	if what == "sword_fish":
		made.rounded(Vector3(wide + 0.34, 0.06, 0.18), 0.028, Vector3(0, 2.26, 0.16), "moby_snow_loose")
		for y: float in [0.25, 0.68]:
			made.box(Vector3(0.62, 0.3, 0.012), Vector3(0, y + 0.1, 0.14), "#3d1814 r0.7")
		for x: int in 4:
			made.box(Vector3(0.022, 0.66, 0.02), Vector3((x - 1.5) * 0.213, 1.5, 0.142), wood)
		for y: int in 3:
			made.box(Vector3(0.66, 0.022, 0.02), Vector3(0, 1.18 + y * 0.32, 0.142), wood)
		_panes = box(Vector3(0.64, 0.64, 0.006), Vector3(0, 1.5, 0.137), "#c8321e g0.9")
		_noise = loop("loop_moby_town_jolly", Vector3(0, 1.4, 0.1), -10.0, 12.0)
	else:
		for x: int in 4:
			made.box(Vector3(0.008, 2.0, 0.006), Vector3((x - 1.5) * 0.23, 1.03, 0.137), "#15110d r1")
		for y: float in [0.4, 1.65]:
			made.box(Vector3(0.6, 0.05, 0.012), Vector3(-0.14, y, 0.14), "#26282a r0.6 m0.6")
	part(made.build(), Vector3.ZERO)
	_voice = Voice.add_to(self, Vector3(0, 1.5, 0.1), -3.0)
	handle("Knock" if what == "sword_fish" else "Listen at the door", Vector3(wide, 2.0, 0.1), Vector3(0, 1.05, 0.14), _use)
	Blocks.light_from_probes(self)


func _use(_player: Player) -> void:
	if what == "scold":
		if not _voice.is_speaking():
			_voice.speak("moby_town/" + SCOLDS[heard % SCOLDS.size()])
			heard += 1
		return
	heard += 1
	sound("moby_town_knock", Vector3(0, 1.2, 0.15), -6.0)
	if _noise.playing:
		return
	Captions.say(self, ["Too expensive and jolly, again thought I.", "They have stopped to listen. Now they have started again."][mini(heard - 1, 1)])
	_noise.play()
	create_tween().tween_interval(JOLLY_SECONDS).finished.connect(_noise.stop)


## A snowball on the door.
func struck(at: Vector3, _speed: Vector3) -> void:
	sound("moby_town_knock", to_local(at), -8.0, 0.8)
	if what == "sword_fish" and not _noise.playing:
		_noise.play()
		create_tween().tween_interval(JOLLY_SECONDS).finished.connect(_noise.stop)
