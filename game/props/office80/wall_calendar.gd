extends Prop
## The calendar for the end of 1986. Each use lifts the page to the next month,
## and after December it falls back to October. The origin is the middle of its
## top edge.

const PAGES: Array[String] = ["month_10", "month_11", "month_12"]
const SIZE := Vector2(0.42, 0.602)

var page := 0

var _under: MeshInstance3D
var _hinge: Node3D
var _over: MeshInstance3D
var _turning: Tween


func _ready() -> void:
	remember()
	box(Vector3(SIZE.x, SIZE.y, 0.006), Vector3(0, -SIZE.y / 2.0, 0.003), "#e6dabd r0.8")
	cylinder(0.005, SIZE.x, Vector3(0, 0, 0.01), "chrome").rotation.z = PI / 2.0
	_under = part(Office80Poster.sheet(SIZE, null), Vector3(0, -SIZE.y / 2.0, 0.007))
	_hinge = pivot(Vector3(0, 0, 0.009))
	_over = part(Office80Poster.sheet(SIZE, null), Vector3(0, -SIZE.y / 2.0, 0), _hinge)
	_hinge.hide()
	_show()
	handle("Turn the page", Vector3(SIZE.x, SIZE.y, 0.05), Vector3(0, -SIZE.y / 2.0, 0.02), func(_player: Player) -> void: turn())


func turn() -> void:
	if _turning != null and _turning.is_running():
		return
	_over.material_override = Office80Poster.print_of(PAGES[page])
	page = (page + 1) % PAGES.size()
	_show()
	_hinge.rotation.x = 0.0
	_hinge.show()
	sound("page", Vector3(0, -0.2, 0))
	_turning = create_tween()
	_turning.tween_property(_hinge, ^"rotation:x", -2.9, 0.45).set_trans(Tween.TRANS_SINE)
	_turning.tween_callback(_hinge.hide)


func capture() -> Dictionary:
	return {"page": page}


func restore(state: Dictionary) -> void:
	page = clampi(int(state.get("page", 0)), 0, PAGES.size() - 1)
	_show()


func _show() -> void:
	_under.material_override = Office80Poster.print_of(PAGES[page])
