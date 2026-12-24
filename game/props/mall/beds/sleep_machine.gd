extends Prop
## A machine that makes the sound of somewhere else.

const SOUNDS: Array[Array] = [["OFF", ""], ["RAIN", "loop_mall_beds_rain"], ["SURF", "loop_mall_beds_surf"], ["FAN", "loop_mall_beds_fan"], ["NIGHT TRAIN", "loop_mall_beds_train"], ["FIRESIDE", "loop_mall_beds_fire"], ["NEXT DOOR", "loop_mall_beds_next_door"]]
const LOUD: Array[float] = [-18.0, -10.0, -3.0]

var which := 0
var volume := 1

var _speaker: AudioStreamPlayer3D
var _dial: Node3D
var _screen: Label3D
var _level: Node3D
var _warned := false


func _ready() -> void:
	remember()
	_dial = pivot(Vector3(-0.1, 1.07, 0.155))
	cylinder(0.07, 0.03, Vector3.ZERO, "#eaa888 r0.4", _dial).rotation.x = PI / 2.0
	box(Vector3(0.012, 0.05, 0.012), Vector3(0, 0.035, 0.016), "#4a2246 r0.5", _dial)
	for i: int in SOUNDS.size():
		var a := deg_to_rad(-120.0 + i * 40.0)
		var label := words(SOUNDS[i][0], 0.021, Vector3(-0.1 + sin(a) * 0.13, 1.07 + cos(a) * 0.1, 0.153), Color("4a2246"), "sign")
		label.visibility_range_end = 5.0
	_level = pivot(Vector3(0.17, 1.03, 0.16))
	rounded(Vector3(0.05, 0.025, 0.025), 0.006, Vector3.ZERO, "#d86c9c r0.4", _level)
	_screen = words("", 0.05, Vector3(0, 1.42, 0.153), Color("58e0d8"), "terminal")
	handle("Turn the dial", Vector3(0.28, 0.26, 0.1), Vector3(-0.1, 1.07, 0.18), func(_player: Player) -> void: tune((which + 1) % SOUNDS.size()))
	handle("Volume", Vector3(0.12, 0.2, 0.1), Vector3(0.17, 1.07, 0.18), func(_player: Player) -> void:
		volume = (volume + 1) % 3
		sound("mall_beds_counter", _level.position, -12.0)
		_apply())
	_apply()


func capture() -> Variant:
	return {"which": which, "volume": volume}


func restore(state: Variant) -> void:
	volume = int(state.volume)
	tune(int(state.which), false)


func tune(to: int, heard := true) -> void:
	which = to
	if heard:
		sound("switch", _dial.position, -8.0)
	if _speaker != null:
		_speaker.queue_free()
		_speaker = null
	if which > 0:
		_speaker = loop(SOUNDS[which][1], Vector3(0, 1.3, 0.1), LOUD[volume], 24.0)
		_speaker.unit_size = 6.0
		_speaker.play()
	if which == 6 and not _warned and heard:
		_warned = true
		Captions.say(self, "People, through a wall. They stop when you listen for the words.")
	_apply()


func _apply() -> void:
	_dial.rotation.z = -deg_to_rad(-120.0 + which * 40.0)
	_level.position.y = 1.01 + volume * 0.055
	_screen.text = SOUNDS[which][0] if which > 0 else "SOMNIAC II"
	if _speaker != null:
		_speaker.volume_db = LOUD[volume]
