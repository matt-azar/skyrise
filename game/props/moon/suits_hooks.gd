class_name MoonSuitsHooks
extends MoonSuitsProp
## The board that says who is in and who is out. The seventh row keeps itself.

const NAMES := MoonSuitsRack.NAMES
const IN := 0.17
const OUT := 0.30

var out: Array[bool] = [true, true, true, true, true, true, false]

var _tiles: Array[Node3D] = []
var _seen := 0.0


func _ready() -> void:
	sign_words("WHO IS WHERE", 0.05, Vector3(-0.12, 1.9075, 0.038), PALE)
	sign_words("IN      OUT", 0.032, Vector3(0.235, 1.9075, 0.038), PALE)
	for i: int in 7:
		var y := 1.775 - i * 0.084
		sign_words(NAMES[i], 0.038, Vector3(-0.17, y, 0.037), INK)
		var tile := pivot(Vector3(OUT, y, 0.040))
		rounded(Vector3(0.10, 0.052, 0.014), 0.005, Vector3.ZERO, ORANGE, tile)
		_tiles.append(tile)
		handle("Slide " + (NAMES[i].capitalize()), Vector3(0.3, 0.07, 0.07), Vector3(0.235, y, 0.05), func(_player: Player) -> void: _slide(i, not out[i]))
	remember()
	for i: int in 7:
		_slide(i, out[i], true)
	FloorManager.when_complete(_listen)


func _listen() -> void:
	var base := MoonBase.of(self) if is_inside_tree() else null
	if base != null:
		base.suited_changed.connect(func(on: bool) -> void: _slide(6, on, true))
		_slide(6, base.suited, true)


func _slide(row: int, now: bool, instant := false) -> void:
	out[row] = now
	if instant:
		_tiles[row].position.x = OUT if now else IN
		return
	sound("moon_suits_wood", _tiles[row].position, -14.0, 1.5)
	turn_to(_tiles[row], "position:x", OUT if now else IN, 0.18)


## Whoever is moved in goes out again while nobody looks. They are up the hill.
func _process(delta: float) -> void:
	_seen += delta
	if _seen < 1.0:
		return
	_seen = 0.0
	if not is_near(12.0) or get_viewport().get_camera_3d().is_position_behind(to_global(Vector3(0, 1.6, 0))):
		for i: int in 6:
			if not out[i]:
				_slide(i, true, true)


func capture() -> Array:
	return out


func restore(state: Array) -> void:
	for i: int in mini(state.size(), 7):
		_slide(i, bool(state[i]), true)
