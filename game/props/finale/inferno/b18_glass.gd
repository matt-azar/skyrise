class_name B18Glass
extends Prop
## A place on the ice with snow on it, and somebody's hands just below. Three strokes rub it clear.

@export var which := 0 # Of the four that the ice knows.
@export var figure := "b18_under"
@export var deep := 2.15 # How far below the ice they stand or lie.

const STROKES := 3
const WIDE := 0.85

var strokes := 0

var _handle: Interactable
var _shown := 0.0


func _ready() -> void:
	remember()
	var under := B18Lake.paint("sunk")
	FinaleFigures.carve(under)
	under.set_shader_parameter(&"ice", global_position.y - position.y)
	var one := FinaleFigures.one(figure, under)
	one.position.y = -deep
	add_child(one)
	_handle = handle("Wipe the snow away", Vector3(1.5, 0.3, 1.5), Vector3(0, 0.1, 0), _wipe)
	FloorManager.when_complete(func() -> void: _show(_shown))


func capture() -> Dictionary:
	return {"strokes": strokes}


func restore(state: Dictionary) -> void:
	strokes = int(state.get("strokes", 0))
	_shown = float(strokes) / STROKES
	_handle.enabled = strokes < STROKES


func _wipe(_player: Player) -> void:
	if strokes >= STROKES:
		return
	strokes += 1
	_handle.enabled = strokes < STROKES
	sound("b18_wipe", Vector3.ZERO, -5.0, randf_range(0.9, 1.1))
	create_tween().tween_method(_show, _shown, float(strokes) / STROKES, 0.55).set_trans(Tween.TRANS_SINE)


func _show(clean: float) -> void:
	_shown = clean
	B18Lake.of(self).wipe(which, position, WIDE * (0.55 + 0.45 * clean), clean)
