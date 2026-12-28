extends Prop
## "The Long Hall," open on a stand. A and D turn the pages.

const PAGE := 0.24

var spread := 0 # 0 is the cover.

var _left: MeshInstance3D
var _right: MeshInstance3D
var _turning: Node3D
var _leaf: MeshInstance3D
var _station: PropStation


func _ready() -> void:
	var tilt := pivot(Vector3.ZERO)
	tilt.rotation.x = -0.95
	box(Vector3(PAGE * 2 + 0.02, PAGE + 0.02, 0.006), Vector3(0, 0, -0.006), "#3f6555 r0.6", tilt)
	for side: float in [-1.0, 1.0]: # The leaves under each open page.
		box(Vector3(PAGE - 0.002, PAGE - 0.002, 0.0046), Vector3(side * PAGE / 2.0, 0, -0.0026), "#e9e3d2 r0.9", tilt)
	cylinder(0.006, PAGE + 0.022, Vector3(0, 0, -0.008), "#325246 r0.55", tilt)
	_stand()
	_left = part(null, Vector3(-PAGE / 2.0, 0, 0.001), tilt)
	_right = part(null, Vector3(PAGE / 2.0, 0, 0.001), tilt)
	_turning = pivot(Vector3(0, 0, 0.002), tilt)
	_leaf = part(null, Vector3(PAGE / 2.0, 0, 0), _turning)
	_turning.visible = false
	_station = station("Read the picture book", "[A] [D]  Turn the page      [Esc]  Step back", Vector3(0.52, 0.12, 0.26), Vector3(0, 0.02, 0), Vector3(0, 0.3, 0.24), Vector3.ZERO)
	_station.event_name = &"item_read"
	_station.began.connect(_say)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"right"):
			turn(1)
		elif event.is_action_pressed(&"left"):
			turn(-1))
	_show()


## A wooden easel under it, on the table 0.11 below: a ledge for the foot of the book and a leg at each side.
func _stand() -> void:
	var wood := Blocks.material("maple")
	var lean := Vector3(-0.95, 0, 0)
	var ledge := box(Vector3(PAGE * 2 + 0.05, 0.014, 0.03), Vector3(0, -0.087, 0.107), "maple")
	ledge.rotation.x = -0.95 + PI / 2.0
	for x: float in [-0.17, 0.17]:
		var up := Basis.from_euler(lean)
		part(Shapes.tube(PackedVector3Array([Vector3(x, -0.103, 0.11), up * Vector3(x, -PAGE / 2.0, -0.02), up * Vector3(x, 0.07, -0.02),
				Vector3(x, -0.103, -0.09), Vector3(x, -0.103, 0.11)]), 0.007, wood, 8), Vector3.ZERO)


func turn(way: int) -> void:
	if spread + way < 0 or spread + way > 3:
		return
	sound("page", Vector3.ZERO, -8.0, 0.9)
	_turning.visible = true
	_leaf.mesh = _page(spread * 2 + (1 if way > 0 else 0))
	_leaf.position.x = PAGE / 2.0 if way > 0 else -PAGE / 2.0
	_turning.rotation.y = 0.0
	spread += way
	_show()
	_say()
	var flip := create_tween()
	flip.tween_property(_turning, "rotation:y", -way * PI * 0.5, 0.3).set_trans(Tween.TRANS_SINE)
	flip.tween_callback(func() -> void: _turning.visible = false)


func _page(which: int) -> ArrayMesh:
	return SchoolKit.picture("book_%d" % which, Vector2(PAGE, PAGE))


func _show() -> void:
	_left.mesh = _page(spread * 2)
	_right.mesh = _page(spread * 2 + 1)


func _say() -> void:
	Captions.say(self, SchoolKit.says("book_%d" % (spread * 2)) + (" " if spread > 0 else ". ") + SchoolKit.says("book_%d" % (spread * 2 + 1)), 7.0)
