extends Prop
## Two sherry glasses on the Sub-Sub-Librarian's desk. One is kept for whoever
## wrote the book.

const YOURS := Vector3(0.1, 0, 0.05)
const THEIRS := Vector3(-0.1, 0, -0.03)
const WINE := "#c9983f r0.15 a0.8"

var is_yours_full := false
var is_theirs_full := false
var has_bottle := false

var _wine: Array[MeshInstance3D] = []
var _bottle: Node3D
var _timer: Timer
var _handle: Interactable


func _ready() -> void:
	remember()
	var glass := "#dfe6e2 r0.05 a0.32"
	var outline: Array[Vector2] = [Vector2(0, 0), Vector2(0.03, 0), Vector2(0.03, 0.003), Vector2(0.006, 0.008), Vector2(0.004, 0.05), Vector2(0.012, 0.06), Vector2(0.024, 0.08), Vector2(0.026, 0.105), Vector2(0.022, 0.125), Vector2(0.021, 0.125), Vector2(0.0, 0.064)]
	part(Ironwork.join([[Ironwork.spun(outline, glass, 16), YOURS], [Ironwork.spun(outline, glass, 16), THEIRS]]), Vector3.ZERO)
	for at: Vector3 in [YOURS, THEIRS]:
		_wine.append(part(Ironwork.spun([Vector2(0, 0.062), Vector2(0.011, 0.063), Vector2(0.022, 0.082), Vector2(0.024, 0.1), Vector2(0, 0.1)] as Array[Vector2], WINE, 14), at))
	_bottle = pivot(Vector3(0.27, 0, -0.08))
	part(bottle(), Vector3.ZERO, _bottle)
	_handle = handle("Pour", Vector3(0.36, 0.2, 0.2), Vector3(0, 0.08, 0.01), _use)
	_timer = Timer.new()
	_timer.wait_time = 15.0
	_timer.autostart = true
	_timer.timeout.connect(_look_away)
	add_child(_timer)
	_show()


func capture() -> Variant:
	return [is_yours_full, is_theirs_full, has_bottle]


func restore(state: Variant) -> void:
	is_yours_full = bool(state[0])
	is_theirs_full = bool(state[1])
	has_bottle = bool(state[2])
	_show()


func _show() -> void:
	_wine[0].visible = is_yours_full
	_wine[1].visible = is_theirs_full
	_bottle.visible = has_bottle
	_handle.prompt = "Drink to the Sub-Sub" if is_yours_full else "Pour" if has_bottle else "Look at the glasses"


func _use(player: Player) -> void:
	if not has_bottle:
		if not Hands.has(self, "pale_sherry"):
			Captions.say(self, "Two glasses, both clean. Something pale would suit them.")
			return
		Hands.of(player).discard()
		has_bottle = true
		is_yours_full = false
	if is_yours_full:
		is_yours_full = false
		_show()
		sound("moby_library_ivory", YOURS, -12.0, 1.7)
		Captions.say(self, "“%s”" % String(MobyLibraryShapes.words().sherry[1]), 6.0)
		return
	is_yours_full = true
	is_theirs_full = true
	_show()
	sound("moby_library_pour", YOURS, -6.0)
	Captions.say(self, "“… %s.”" % String(MobyLibraryShapes.words().sherry[0]), 6.0)


## The other glass gets emptied too, by and by.
func _look_away() -> void:
	var ship := Pequod.of(self)
	if ship != null and is_theirs_full and not is_yours_full and not ship.is_watched(to_global(THEIRS)):
		is_theirs_full = false
		_show()


static func bottle() -> Mesh:
	return Ironwork.join([
		[Ironwork.spun([Vector2(0, 0), Vector2(0.038, 0), Vector2(0.041, 0.01), Vector2(0.041, 0.14), Vector2(0.034, 0.165), Vector2(0.015, 0.185), Vector2(0.013, 0.24), Vector2(0.016, 0.243), Vector2(0.016, 0.252), Vector2(0, 0.252)] as Array[Vector2], "#4a4a24 r0.15", 18), Vector3.ZERO],
		[Ironwork.spun([Vector2(0.0415, 0.045), Vector2(0.0418, 0.045), Vector2(0.0418, 0.115), Vector2(0.0415, 0.115)] as Array[Vector2], "#d8caa6 r0.9", 18), Vector3.ZERO],
		[Ironwork.spun([Vector2(0, 0.25), Vector2(0.011, 0.25), Vector2(0.012, 0.268), Vector2(0, 0.268)] as Array[Vector2], "#a88d66 r0.9", 10), Vector3.ZERO],
	], "moby_library_bottle")
