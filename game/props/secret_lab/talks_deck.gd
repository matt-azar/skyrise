class_name LabTalksDeck
extends Prop
## The reel-to-reel on the interview table. It has the staff's questions on one reel
## and room for the answers on the other. Stopping it is not what anyone expected.

signal stopped_by_hand
signal started_by_hand

const GROUP := &"lab_talks_deck"
const TOP := 0.152

var running := false

var _reels: Array[Node3D] = []
var _needles: Array[Node3D] = []
var _hum: AudioStreamPlayer3D
var _lamp: MeshInstance3D
var _key: Interactable
var _bar: Node3D
var _level := 0.0


func _ready() -> void:
	add_to_group(GROUP)
	for side: float in [-1.0, 1.0]:
		var spindle := pivot(Vector3(side * 0.118, TOP + 0.004, -0.06))
		part(LabTalksKit.reel(0.75 if side < 0 else 0.45), Vector3.ZERO, spindle)
		_reels.append(spindle)
	part(LabTalksKit.join([
		[LabTalksKit.tube([Vector3(-0.19, TOP + 0.011, -0.09), Vector3(-0.1, TOP + 0.011, 0.075), Vector3(-0.045, TOP + 0.011, 0.088), Vector3(0.045, TOP + 0.011, 0.088), Vector3(0.1, TOP + 0.011, 0.075), Vector3(0.166, TOP + 0.011, -0.03)], 0.0016, "#4a2c1c r0.35", 5), Transform3D.IDENTITY],
		[LabTalksKit.printed("deck", 0.03), Vector3(-0.11, 0.118, 0.2105)],
		[LabTalksKit.printed("vu", 0.052), Vector3(0.075, 0.07, 0.2105)], [LabTalksKit.printed("vu", 0.052), Vector3(0.165, 0.07, 0.2105)]]), Vector3.ZERO).visibility_range_end = 10.0
	for x: float in [0.075, 0.165]:
		var needle := pivot(Vector3(x, 0.047, 0.2115))
		part(LabTalksKit.box(Vector3(0.0012, 0.036, 0.0008), "#a03028 r0.5"), Vector3(0, 0.018, 0), needle)
		_needles.append(needle)
	_lamp = part(LabTalksKit.ball(Vector3.ONE * 0.012, "#ff4a3a g2", 8), Vector3(0.02, 0.118, 0.212))
	_bar = pivot(Vector3(-0.11, 0.06, 0.212))
	part(LabTalksKit.join([[LabTalksKit.soft(Vector3(0.12, 0.026, 0.018), 0.005, LabTalksKit.IVORY), Vector3(0, 0, 0.006)], [LabTalksKit.box(Vector3(0.05, 0.003, 0.001), "#a03028 r0.5"), Vector3(0, 0, 0.0155)]]), Vector3.ZERO, _bar)
	_key = handle("", Vector3(0.46, 0.14, 0.3), Vector3(0, TOP + 0.02, 0.07), func(_player: Player) -> void:
		sound("lab_talks_deck_key", _bar.position, -8.0)
		run(not running)
		if running:
			started_by_hand.emit()
		else:
			stopped_by_hand.emit())
	_hum = loop("loop_lab_talks_reels", Vector3(0, TOP, 0), -18.0, 7.0)
	run(false)


func run(now: bool) -> void:
	running = now
	set_process(now)
	_lamp.visible = now
	_key.prompt = "Stop the tape" if now else "Start the tape"
	_bar.rotation.x = 0.22 if now else 0.0
	if now:
		_hum.play()
	else:
		_hum.stop()
		_level = 0.0
		_show_level()


## How loud the voice is, for the needles.
func hear(level: float) -> void:
	_level = maxf(_level, level)


func _process(delta: float) -> void:
	if LabTalksKit.distance(self) > 12.0:
		run(false)
		return
	_reels[0].rotation.y -= delta * 1.6
	_reels[1].rotation.y -= delta * 2.2
	_level = move_toward(_level, 0.05, delta * 2.2)
	_show_level()


func _show_level() -> void:
	for needle: Node3D in _needles:
		needle.rotation.z = lerpf(0.75, -0.6, clampf(_level + randf() * 0.05, 0.0, 1.0))
