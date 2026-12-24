class_name MoonSuitsHooks
extends MoonSuitsProp
## The board that says which of the crew is in and which is out.

const ROWS := 6 # The crew, in the order of their hooks.
const NAMES := MoonSuitsRack.NAMES
const IN := 0.17
const OUT := 0.30

var out: Array[bool] = [true, true, true, true, true, true]

var _tiles: Array[Node3D] = []


func _ready() -> void:
	sign_words("CREW", 0.05, Vector3(-0.12, 1.9075, 0.038), PALE)
	sign_words("IN      OUT", 0.032, Vector3(0.235, 1.9075, 0.038), PALE)
	for i: int in ROWS:
		var y := 1.775 - i * 0.098
		sign_words(NAMES[i], 0.038, Vector3(-0.17, y, 0.037), INK)
		var tile := pivot(Vector3(OUT, y, 0.040))
		rounded(Vector3(0.10, 0.052, 0.014), 0.005, Vector3.ZERO, ORANGE, tile)
		_tiles.append(tile)
		handle("Move %s in or out" % NAMES[i].capitalize(), Vector3(0.3, 0.07, 0.07), Vector3(0.235, y, 0.05), func(_player: Player) -> void: _slide(i, not out[i]))
	remember()
	for i: int in ROWS:
		_slide(i, out[i], true)


func _slide(row: int, now: bool, instant := false) -> void:
	out[row] = now
	if instant:
		_tiles[row].position.x = OUT if now else IN
		return
	sound("moon_suits_wood", _tiles[row].position, -14.0, 1.5)
	turn_to(_tiles[row], "position:x", OUT if now else IN, 0.18)


func capture() -> Array:
	return out


func restore(state: Array) -> void:
	for i: int in mini(state.size(), ROWS):
		_slide(i, bool(state[i]), true)
