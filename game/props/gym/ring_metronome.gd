extends GymRingProp
## A white metronome. One handle sets it going and the other sets the time.

const TEMPOS: Array[int] = [48, 60, 72, 96, 120, 152]

var tempo := 1
var going := false

var _beat := 0.0
var _rod: Node3D
var _weight: Node3D
var _start: Interactable
var _slide: Interactable


func _ready() -> void:
	remember()
	_rod = pivot(Vector3(0, 0.05, 0.05))
	box(Vector3(0.004, 0.17, 0.002), Vector3(0, 0.085, 0), "chrome", _rod)
	_weight = pivot(Vector3.ZERO, _rod)
	rounded(Vector3(0.03, 0.022, 0.01), 0.004, Vector3.ZERO, "#e4572e r0.4", _weight)
	_start = handle("", Vector3(0.12, 0.09, 0.12), Vector3(0, 0.05, 0.02), func(_by: Player) -> void:
		going = not going
		_beat = 0.0
		_show())
	_slide = handle("", Vector3(0.1, 0.12, 0.1), Vector3(0, 0.17, 0.02), func(_by: Player) -> void:
		tempo = (tempo + 1) % TEMPOS.size()
		sound("click", Vector3(0, 0.15, 0.05), -14.0, 1.4)
		_show())
	_show()


func capture() -> Variant:
	return {"tempo": tempo, "going": going}


func restore(state: Variant) -> void:
	tempo = int(state.tempo)
	going = state.going
	_show()


func _process(delta: float) -> void:
	var before := int(_beat)
	_beat += delta * TEMPOS[tempo] / 60.0
	_rod.rotation.z = sin(_beat * PI) * 0.42
	if int(_beat) != before:
		sound(S + "tick", Vector3(0, 0.1, 0), -8.0, 1.0 if int(_beat) % 4 else 1.25)


func _show() -> void:
	set_process(going)
	_weight.position.y = remap(TEMPOS[tempo], 48, 152, 0.155, 0.05)
	_slide.prompt = "%d beats a minute" % TEMPOS[tempo]
	_start.prompt = "Stop the metronome" if going else "Start the metronome"
	if not going:
		_rod.rotation.z = -0.3
