class_name LabSignalsPlates
extends Prop
## A light box that shows two plates of the same stars in turn, so that whatever has
## moved between the two nights jumps.

const SECONDS := 9.0
const BLINK := 0.55
const SIZE := Vector2(0.56, 0.42)

var _plates: Array[MeshInstance3D] = []
var _left := 0.0
var _until := 0.0
var _which := 0
var _told := false


func _ready() -> void:
	remember()
	# On the slope of the box, which faces the reader.
	var glass := pivot(Vector3(-0.36, 0.917, 0.043))
	glass.rotation.x = -PI / 2.0 + atan2(0.17, 0.52)
	for i: int in 2:
		_plates.append(part(LabSignalsKit.quad(SIZE, LabSignalsKit.picture("plates", 0.12), Rect2(i * 0.5, 0, 0.5, 1)), Vector3.ZERO, glass))
	for x: float in [-1.0, 1.0]:
		box(Vector3(0.012, SIZE.y + 0.02, 0.01), Vector3(x * SIZE.x / 2.0, 0, 0), "#b9bcbd r0.3 m0.85", glass)
		box(Vector3(SIZE.x + 0.02, 0.012, 0.01), Vector3(0, x * SIZE.y / 2.0, 0), "#b9bcbd r0.3 m0.85", glass)
	var blink := handle("Compare the plates", Vector3(0.6, 0.3, 0.5), Vector3(-0.36, 0.95, 0.04), func(_player: Player) -> void: start())
	blink.name = "Blink"
	_light(0)
	set_process(false)


func start() -> void:
	_left = SECONDS
	_until = 0.0
	sound("lab_signals_switch", Vector3(-0.36, 0.9, 0.2), -6.0)
	set_process(true)


func _light(which: int) -> void:
	_which = which
	_plates[0].visible = which == 0
	_plates[1].visible = which == 1


func _process(delta: float) -> void:
	_left -= delta
	_until -= delta
	if _until <= 0.0:
		_until = BLINK
		_light(1 - _which)
		sound("lab_signals_detent", Vector3(-0.36, 0.9, 0.1), -12.0)
	if _left <= 0.0:
		_light(0)
		set_process(false)
		if not _told:
			Captions.say(self, "One star moved.", 3.0)
		_told = true


func capture() -> Variant:
	return _told


func restore(state: Variant) -> void:
	_told = bool(state)
