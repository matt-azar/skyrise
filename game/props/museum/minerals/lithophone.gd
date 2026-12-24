extends Prop
## Eight slabs of dark stone that ring like bells when struck.

const RATIOS: Array[float] = [1.0, 1.125, 1.25, 1.3333, 1.5, 1.6667, 1.875, 2.0]
const NAMES: Array[String] = ["C", "D", "E", "F", "G", "A", "B", "C"]
const MIDDLE_Y := 0.965

var struck := 0

var _slabs: Array[Node3D] = []
var _mallet: Node3D
var _at := 0
var _tween: Tween


func _ready() -> void:
	for i: int in 8:
		var long := 0.52 / sqrt(RATIOS[i])
		var slab := pivot(Vector3((i - 3.5) * 0.15, MIDDLE_Y, 0))
		var stone := MuseumCrystals.new(60 + i)
		stone.rock(Transform3D.IDENTITY, Vector3(0.15, 0.06, long * 1.1), 0.12, 0.0, 8, false)
		part(stone.mesh(MuseumCrystals.material("rock", {"tone": "#2d3236", "fleck": "#4a5156", "grain": 30.0, "rough": 0.5})), Vector3.ZERO, slab)
		var letter := words(NAMES[i], 0.045, Vector3((i - 3.5) * 0.15, 0.845, 0.306), Color("d9b468"), "serif_bold")
		letter.name = "Name%d" % i
		_slabs.append(slab)
	_mallet = pivot(Vector3(0, 1.09, 0.16))
	tube([Vector3(0, 0, 0), Vector3(0, 0.1, 0.34)], 0.008, "museum_walnut", _mallet)
	ball(0.026, Vector3.ZERO, "#6a2420 r0.9", _mallet)
	_point(0)
	lamp(Vector3(0, 1.9, 0.5), Color("ffe8c8"), 0.9, 1.8)
	var playing := station("Play the stones", "[1]-[8]  Strike a stone      [A] [D] [E]  One at a time      [Esc]  Step back",
			Vector3(1.24, 0.35, 0.6), Vector3(0, 0.96, 0), Vector3(0, 1.62, 0.72), Vector3(0, 0.95, 0.04))
	playing.pressed.connect(_on_pressed)


func strike(which: int) -> void:
	_point(which)
	struck += 1
	sound("museum_stone", Vector3((which - 3.5) * 0.15, 1.0, 0), -4.0, RATIOS[which])
	if struck == 1:
		fact("museum/lithophone")
	if _tween != null:
		_tween.kill()
	for i: int in _slabs.size():
		_slabs[i].position.y = MIDDLE_Y
	_tween = create_tween()
	_mallet.position.y = 1.02
	_tween.tween_property(_mallet, "position:y", 1.09, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_slabs[which], "position:y", MIDDLE_Y, 0.25).from(MIDDLE_Y - 0.007).set_trans(Tween.TRANS_ELASTIC)


func _point(which: int) -> void:
	_at = clampi(which, 0, 7)
	_mallet.position.x = (_at - 3.5) * 0.15


func _on_pressed(event: InputEvent) -> void:
	var which := Captions.picked(event)
	if which >= 0 and which < 8:
		strike(which)
	elif event.is_action_pressed(&"left"):
		_point(_at - 1)
	elif event.is_action_pressed(&"right"):
		_point(_at + 1)
	elif event.is_action_pressed(&"interact") or event.is_action_pressed(&"fire"):
		strike(_at)
