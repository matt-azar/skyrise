class_name LibBinderySewing
extends LibBinderyBench
## The sewing frame at the right of the long bench. Each tap of the needle takes the
## thread in and out round a tape, and a new section is laid on at the end of a row.

const DECK := Vector3(0.66, 0.935, 0.0)
const SECTIONS := 5
const HOLES := 4

var _root: Node3D
var _sections: Array[MeshInstance3D] = []
var _threads: Array[MeshInstance3D] = []
var _needle: Node3D


func _ready() -> void:
	stage = "sew"
	_needle = pivot(DECK)
	part(Ironwork.rod(Vector3.ZERO, Vector3(0, 0.012, 0.06), 0.001, "#c9ccd0 r0.2 m0.9", 6), Vector3.ZERO, _needle)
	bench("Sew the sheets", Vector3(0.7, 0.5, 0.5), Vector3(0.66, 1.14, 0.02), DECK + Vector3(0.02, 0.36, 0.62), DECK + Vector3(0, 0.03, 0.04), 48.0)
	steps = [{"say": "Hold [E], or tap it: sew round the tapes", "seconds": 5.0, "beats": SECTIONS * HOLES, "sound": "needle", "move": _sew}]


func idle_name() -> String:
	return "the sewing frame"


## The sections lie with their folds toward the binder, against the tapes.
func _rest(standing: int) -> void:
	if _root != null:
		_root.queue_free()
	_root = pivot(DECK)
	_sections.clear()
	_threads.clear()
	_needle.visible = standing == 0
	if standing != 0:
		return
	var each := LibBinderyBook.thickness(job()) / SECTIONS
	for i: int in SECTIONS:
		_sections.append(part(Ironwork.box(Vector3(LibBinderyBook.PAGE.y, each * 0.92, LibBinderyBook.PAGE.x), each * 0.3, LibBinderyBook.PAPER), Vector3(0, each * (i + 0.5), 0.055), _root))
		for k: int in HOLES:
			_threads.append(part(Ironwork.box(Vector3(0.03, 0.0014, 0.0016), 0.0006, "#7a2a22 r0.8"), Vector3(-0.076 + k * 0.051, each * (i + 0.5), 0.1222), _root))


func _sew(t: float) -> void:
	var stitches := t * SECTIONS * HOLES
	var each := LibBinderyBook.thickness(job()) / SECTIONS
	for i: int in _sections.size():
		var laid := clampf(stitches / HOLES - i + 0.25, 0.0, 0.25) * 4.0 if i > 0 else 1.0
		_sections[i].visible = laid > 0.0
		_sections[i].position = Vector3(0.0, each * (i + 0.5) + (1.0 - laid) * 0.12, 0.055 + (1.0 - laid) * 0.1)
	for i: int in _threads.size():
		_threads[i].visible = stitches >= i + 1
	var now := mini(int(stitches), _threads.size() - 1)
	if now >= 0 and not _threads.is_empty():
		var there := _threads[now].position
		var poke := absf(sin(fposmod(stitches, 1.0) * PI))
		_needle.position = DECK + there + Vector3(0.0, 0.0, 0.012 + 0.05 * poke)


func _on_pressed(event: InputEvent) -> void:
	super(event)
	if not _over and _mine and event.is_action_pressed(&"fire") and not event.is_echo() and _fresh:
		work(0.4 / (SECTIONS * HOLES))
