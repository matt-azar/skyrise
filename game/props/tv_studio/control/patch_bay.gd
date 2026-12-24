extends Prop
## The camera cables. Pulling one turns that picture to snow all over the
## station, and plugging it in brings it back.

const CORDS: Array[StringName] = [&"cam1", &"cam2", &"cam3", &"cam4", &"cam5", &"cam6", &"vtr", &"dish"]
const COLORS: Array[String] = ["#c9652a r0.5", "#c79a3a r0.5", "#2f6f73 r0.5", "#d9cfb8 r0.5", "#a02a20 r0.5", "#3a4f8a r0.5", "#5b5e63 r0.5", "#1c1c1e r0.5"]
const TOP := 1.52
const BOTTOM := 1.28
const FRONT := 0.066

var pulled: Array[StringName] = []

var _cords: Array[Node3D] = []
var _hanging: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	for i: int in CORDS.size():
		var x := -0.245 + i * 0.07
		words(["CAM 1", "CAM 2", "CAM 3", "CAM 4", "CAM 5", "CAM 6", "TAPE", "DISH"][i], 0.015, Vector3(x, TOP + 0.045, FRONT), Color("#d9cfb8"), "sign").visibility_range_end = 5.0
		_hanging.append(_cord(i, x, false))
		_cords.append(_cord(i, x, true))
		var use := handle("", Vector3(0.066, 0.4, 0.1), Vector3(x, (TOP + BOTTOM) / 2.0, FRONT + 0.03), func(_player: Player) -> void:
			set_pulled(CORDS[i], CORDS[i] not in pulled))
		use.name = "Cord%d" % (i + 1)
		_handles.append(use)
	_show()


func _cord(i: int, x: float, plugged: bool) -> Node3D:
	var root := pivot(Vector3.ZERO)
	var from := Vector3(x, BOTTOM, FRONT)
	if plugged:
		tube([Vector3(x, TOP, FRONT), Vector3(x, TOP, FRONT + 0.05), Vector3(x + 0.008, TOP - 0.05, FRONT + 0.07), Vector3(x + 0.012, BOTTOM + 0.1, FRONT + 0.065),
				Vector3(x + 0.006, BOTTOM + 0.02, FRONT + 0.055), Vector3(x, BOTTOM, FRONT + 0.035), from], 0.0065, COLORS[i], root)
		cylinder(0.011, 0.03, Vector3(x, TOP, FRONT + 0.016), "chrome", root).rotation.x = PI / 2.0
	else:
		tube([from, Vector3(x, BOTTOM, FRONT + 0.04), Vector3(x + 0.006, BOTTOM - 0.06, FRONT + 0.055), Vector3(x + 0.01, BOTTOM - 0.24, FRONT + 0.03)], 0.0065, COLORS[i], root)
		cylinder(0.011, 0.04, Vector3(x + 0.01, BOTTOM - 0.26, FRONT + 0.03), "chrome", root)
	cylinder(0.011, 0.03, from + Vector3(0, 0, 0.016), "chrome", root).rotation.x = PI / 2.0
	return root


func capture() -> Variant:
	return pulled.map(func(id: StringName) -> String: return String(id))


func restore(state: Variant) -> void:
	await FloorManager.completed(self) # Every source has to be there first.
	for id: String in state:
		set_pulled(StringName(id), true, true)


func set_pulled(id: StringName, out: bool, instant := false) -> void:
	pulled.erase(id)
	if out:
		pulled.append(id)
	TvNet.of(self).set_dead(id, out)
	if not instant:
		sound("click", Vector3(0, 1.4, FRONT), -4.0, 0.7 if out else 0.9)
	_show()


func _show() -> void:
	for i: int in CORDS.size():
		var out := CORDS[i] in pulled
		_cords[i].visible = not out
		_hanging[i].visible = out
		var title: String = ["camera 1", "camera 2", "camera 3", "camera 4", "camera 5", "camera 6", "the tape", "the dish"][i]
		_handles[i].prompt = ("Plug in " if out else "Unplug ") + title
