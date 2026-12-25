class_name CathedralOrganMetronome
extends Prop
## Quill's metronome. Each use sets it faster, and after the fastest it stops.

const TEMPOS: Array[int] = [60, 76, 100]

var tempo := -1 # The number of its tempo, or -1 for stopped.

var _arm: Node3D
var _weight: Node3D
var _handle: Interactable
var _time := 0.0
var _left := false


func _ready() -> void:
	remember()
	box(Vector3(0.05, 0.16, 0.002), Vector3(0, 0.115, 0.0265), "#d8c9a0 r0.7").rotation.x = 0.0
	for i: int in 9:
		box(Vector3(0.018 + 0.006 * (i % 2), 0.0012, 0.0008), Vector3(0, 0.055 + 0.016 * i, 0.0279), "#2a1c12 r0.8")
	_arm = pivot(Vector3(0, 0.03, 0.031))
	box(Vector3(0.003, 0.175, 0.0015), Vector3(0, 0.0875, 0), "#c9ccd0 r0.3 m0.9", _arm)
	_weight = pivot(Vector3(0, 0.12, 0), _arm)
	rounded(Vector3(0.018, 0.014, 0.007), 0.002, Vector3.ZERO, "#a8843f r0.32 m0.9", _weight)
	_handle = handle("", Vector3(0.14, 0.24, 0.13), Vector3(0, 0.12, 0), func(_by: Player) -> void: set_tempo(tempo + 1))
	set_tempo(-1)


func set_tempo(to: int) -> void:
	tempo = to if to < TEMPOS.size() else -1
	_time = 0.0
	_handle.prompt = "Start the metronome" if tempo < 0 else "Set the metronome faster" if tempo < TEMPOS.size() - 1 else "Stop the metronome"
	_weight.position.y = 0.12 if tempo < 0 else 0.15 - 0.035 * tempo
	_arm.rotation.z = 0.0
	set_process(tempo >= 0)


func _process(delta: float) -> void:
	_time += delta * TEMPOS[tempo] / 60.0 * PI
	_arm.rotation.z = sin(_time) * 0.42
	var left := sin(_time + 0.35) < 0.0 # The click comes a little before the end of the swing.
	if left != _left:
		_left = left
		sound("cathedral_organ_tick", Vector3(0, 0.1, 0), -9.0, 1.0 if left else 1.06)


func capture() -> Variant:
	return tempo


func restore(state: Variant) -> void:
	set_tempo(int(state))
