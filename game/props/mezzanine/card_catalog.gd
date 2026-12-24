extends Prop
## The reading room's card catalog. Every drawer slides out and has something
## filed near the front.

const COLUMNS := 4
const ROWS := 3
const CARDS: Array[Array] = [
	["A - Be", "ATRIUM. See HALL. See also ECHO."], ["Bi - Co", "BRIDGE, mezzanine. Added after the plans were approved. By whom: see H."],
	["Cu - El", "ELEVATORS. Five. (Six: see SHAFT.)"], ["Em - F", "EMPTY, building when. 0 references."],
	["G - Ha", "HALE, CORWIN, architect. B. 1911. D. 1966. Attended the opening, 1971."], ["He - I", "IVY. No card. The next card has been moved forward to fill the gap."],
	["J - Le", "LETTERS, returned. Shelf 9. The shelves stop at 8."], ["Li - M", "MEZZANINE. See where you are standing."],
	["N - O", "OPENING DAY. Photographs, 1. People in photographs, 0."], ["P - Sh", "SHAFT, sixth. Withdrawn."],
	["Si - T", "TENANTS, list of. Checked out. Due back 3 March 1974."], ["U - Z", "VISITORS. One. Date due: today."],
]

var _drawers: Array[Node3D] = []
var _open := -1


func _ready() -> void:
	for i: int in CARDS.size():
		var at := Vector3((i % COLUMNS - (COLUMNS - 1) / 2.0) * 0.27, 1.06 - (i / COLUMNS) * 0.17, 0.222)
		var drawer := pivot(at)
		rounded(Vector3(0.25, 0.15, 0.02), 0.004, Vector3.ZERO, "#5a3420 r0.4", drawer)
		box(Vector3(0.22, 0.1, 0.36), Vector3(0, -0.015, -0.19), "#3a2216 r0.6", drawer)
		box(Vector3(0.19, 0.03, 0.3), Vector3(0, 0.045, -0.17), "#e8dcb8 r0.8", drawer)
		box(Vector3(0.1, 0.04, 0.004), Vector3(0, 0.028, 0.011), "#a9854a r0.32 m1", drawer)
		box(Vector3(0.088, 0.03, 0.002), Vector3(0, 0.028, 0.0135), "#efe6cc r0.7", drawer)
		words(CARDS[i][0], 0.02, Vector3(0, 0.028, 0.0152), Color("2a2218"), "typed", drawer).visibility_range_end = 5.0
		rounded(Vector3(0.05, 0.012, 0.022), 0.004, Vector3(0, -0.035, 0.018), "#a9854a r0.32 m1", drawer)
		_drawers.append(drawer)
		handle("Open drawer " + String(CARDS[i][0]), Vector3(0.25, 0.15, 0.06), Vector3(0, 0, 0.01), func(_player: Player) -> void: pull(i), drawer).name = "Drawer"


func pull(number: int) -> void:
	var was := _open
	if was >= 0:
		_open = -1
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(_drawers[was], "position:z", 0.222, 0.3)
	sound("mezzanine/drawer", _drawers[number].position, -6.0, randf_range(0.92, 1.08))
	if was == number:
		Captions.hush(self)
		return
	_open = number
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_drawers[number], "position:z", 0.48, 0.35)
	Captions.say(self, CARDS[number][1], 6.0)
	fact("card_catalog:%d" % number)
