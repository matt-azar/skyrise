class_name LullFrontPatternBook
extends Prop
## The pattern book of March 1928 on its sloping desk. Two pages show at a time.
## The origin is the middle of the open book, which leans toward +Z.

const PAGE := Vector2(0.27, 0.322)
const LEAVES := 4 # Spreads of two pages.
const NOTES: Array[String] = [
	"Butterick Fashions, March 1928. The month the shop opened.",
	"Somebody has penciled hems on half of these.",
	"A ticket stub marks the place.",
	"“Are you still sixteen? In figure, if not in fact?”",
]

var spread := 0

var _station: PropStation
var _pages: Array[MeshInstance3D] = []
var _leaf: Node3D
var _leaf_sides: Array[MeshInstance3D] = []
var _busy := false


func _ready() -> void:
	remember()
	box(Vector3(PAGE.x * 2 + 0.03, 0.012, PAGE.y + 0.02), Vector3(0, -0.018, 0), "#7a3a2c r0.7")
	box(Vector3(PAGE.x * 2, 0.014, PAGE.y), Vector3(0, -0.007, 0), "#dccaa4 r0.95")
	for side: int in 2:
		var page := part(null, Vector3((side - 0.5) * PAGE.x, 0.001, 0))
		page.rotation.x = -PI / 2.0
		_pages.append(page)
	_leaf = pivot(Vector3(0, 0.002, 0))
	for side: int in 2:
		var face := part(null, Vector3(PAGE.x / 2.0, 0.0006 * (1 - 2 * side), 0), _leaf)
		face.basis = Basis(Vector3.RIGHT, -PI / 2.0) if side == 0 else Basis(Vector3.LEFT, Vector3.FORWARD, Vector3.DOWN)
		_leaf_sides.append(face)
	_leaf.hide()
	_station = station("Look through the pattern book", "[A] [D]  Turn the page", Vector3(PAGE.x * 2, 0.06, PAGE.y), Vector3(0, 0.02, 0), Vector3(0, 0.44, 0.06), Vector3.ZERO)
	_station.field_of_view = 56.0
	_station.began.connect(func() -> void: Captions.say(self, NOTES[spread]))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"right") or (event.is_action_pressed(&"fire") and _station.is_held()):
			turn(1)
		elif event.is_action_pressed(&"left"):
			turn(-1))
	_show()


func turn(way: int) -> void:
	if _busy or spread + way < 0 or spread + way >= LEAVES:
		return
	_busy = true
	var from := spread
	spread += way
	sound("page", Vector3.ZERO, -6.0, randf_range(0.85, 0.95))
	var first := mini(from, spread)
	_leaf_sides[0].mesh = _sheet(first * 2 + 1)
	_leaf_sides[1].mesh = _sheet(first * 2 + 2)
	_leaf.show()
	_leaf.rotation.z = 0.0 if way > 0 else PI
	_pages[0].mesh = _sheet(first * 2)
	_pages[1].mesh = _sheet(first * 2 + 3)
	var tween := create_tween()
	tween.tween_property(_leaf, "rotation:z", PI if way > 0 else 0.0, 0.55).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void:
		_busy = false
		_leaf.hide()
		_show()
		Captions.say(self, NOTES[spread]))


func _sheet(page: int) -> QuadMesh:
	return LullFront.sheet("pattern_%d" % page, PAGE)


func _show() -> void:
	_pages[0].mesh = _sheet(spread * 2)
	_pages[1].mesh = _sheet(spread * 2 + 1)


func capture() -> int:
	return spread


func restore(state: Variant) -> void:
	spread = clampi(int(state), 0, LEAVES - 1)
	_show()
