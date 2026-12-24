extends Prop
## Maps on a spring roller. Each pull brings down the next one. The origin is on
## the wall, at the roller.

const MAPS: Array[String] = ["map_world", "map_osmere", "map_school"]
const SIZE := Vector2(1.8, 1.2)

var showing := -1

var _sheet: MeshInstance3D
var _bar: Node3D
var _handle: Interactable
var _look: Interactable
var _next := 0


func _ready() -> void:
	remember()
	_sheet = part(null, Vector3(0, 0, 0.06))
	_bar = pivot(Vector3(0, -0.07, 0.06))
	cylinder(0.012, SIZE.x + 0.06, Vector3.ZERO, "maple", _bar).rotation.z = PI / 2.0
	tube([Vector3(0, -0.01, 0), Vector3(-0.012, -0.045, 0), Vector3(0.012, -0.045, 0), Vector3(0, -0.01, 0)], 0.003, SchoolKit.CHROME, _bar)
	_handle = handle("Pull down the map", Vector3(0.5, 0.2, 0.1), Vector3.ZERO, func(_player: Player) -> void: pull(), _bar)
	_look = handle("Read the map", Vector3(SIZE.x, SIZE.y - 0.12, 0.02), Vector3(0, -SIZE.y / 2.0, 0.06), func(_player: Player) -> void: Captions.say(self, SchoolKit.says(MAPS[showing])))
	_unroll(0.0)
	_refresh()


func capture() -> Variant:
	return [showing, _next]


func restore(state: Variant) -> void:
	showing = int(state[0])
	_next = int(state[1])
	_unroll(1.0 if showing >= 0 else 0.0)
	_refresh()


func pull() -> void:
	if showing >= 0:
		sound("school_map_snap", Vector3.ZERO, -8.0)
		create_tween().set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD).tween_method(_unroll.bind(showing), 1.0, 0.0, 0.5)
		showing = -1
	else:
		showing = _next
		_next = (_next + 1) % MAPS.size()
		sound("school_map_pull", Vector3(0, -0.4, 0), -9.0)
		create_tween().set_trans(Tween.TRANS_SINE).tween_method(_unroll, 0.0, 1.0, 1.0)
		fact("school_map_" + MAPS[showing])
	_refresh()


func _refresh() -> void:
	_handle.prompt = "Let the map go" if showing >= 0 else "Pull down the map"
	_look.enabled = showing >= 0
	_look.collision_layer = Interactable.LAYER if showing >= 0 else 0


## `part_down` runs from 0 to 1.
func _unroll(part_down: float, which := -1) -> void:
	var index := showing if which < 0 else which
	var tall := maxf(SIZE.y * part_down, 0.001)
	_bar.position.y = -0.07 - tall * 0.97
	_sheet.visible = index >= 0 and part_down > 0.01
	if _sheet.visible:
		_sheet.mesh = SchoolKit.picture(MAPS[index], Vector2(SIZE.x, tall), 0.0, Rect2(0, 1.0 - part_down, 1, part_down))
		_sheet.position.y = -0.07 - tall / 2.0
