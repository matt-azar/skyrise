class_name WhiteRoomDrawers
extends Prop
## Drawers that slide out of a piece of furniture. Override `_make_drawers`.

const OPEN_SECONDS := 0.45
const WHITE := "#e6e8e0 r0.45"
const GOLD := "#c4a866 r0.38 m0.35"

var opened: Array[bool] = []

var _trays: Array[Node3D] = []
var _homes: Array[Vector3] = []
var _handles: Array[Interactable] = []
var _depths: Array[float] = []


func _ready() -> void:
	_make_drawers()
	remember()


func _make_drawers() -> void:
	pass


## A drawer whose front has this size. `at` is the middle of its front.
func drawer(front: Vector2, deep: float, at: Vector3) -> Node3D:
	var tray := pivot(at)
	var parts: Array = [[Blocks.rounded_mesh(Vector3(front.x, front.y, 0.018), 0.005, WHITE), Vector3(0, 0, -0.002)]]
	for side: float in [-1.0, 1.0]:
		parts.append([Blocks.box_mesh(Vector3(front.x - 0.05, 0.005, 0.004), GOLD), Vector3(0, side * (front.y / 2.0 - 0.025), 0.008)])
		parts.append([Blocks.box_mesh(Vector3(0.005, front.y - 0.045, 0.004), GOLD), Vector3(side * (front.x / 2.0 - 0.025), 0, 0.008)])
		parts.append([Blocks.box_mesh(Vector3(0.008, front.y * 0.7, deep), WHITE), Vector3(side * (front.x / 2.0 - 0.015), -front.y * 0.08, -deep / 2.0 - 0.01)])
	parts.append([Blocks.box_mesh(Vector3(front.x - 0.03, 0.006, deep), "#6f8f78 r0.8"), Vector3(0, -front.y * 0.42, -deep / 2.0 - 0.01)])
	parts.append([Blocks.box_mesh(Vector3(front.x - 0.03, front.y * 0.7, 0.008), WHITE), Vector3(0, -front.y * 0.08, -deep - 0.006)])
	parts.append([Shapes.sphere(Vector3(0.024, 0.024, 0.024), Blocks.material(GOLD), 12), Vector3(0, 0, 0.02)])
	part(WhiteRoomMeshes.gather(parts), Vector3.ZERO, tray)
	var number := _trays.size()
	_trays.append(tray)
	_homes.append(at)
	_depths.append(deep)
	opened.append(false)
	_handles.append(handle("Open the drawer", Vector3(front.x, front.y, 0.04), Vector3(0, 0, 0.012), func(_player: Player) -> void: slide(number, not opened[number]), tray))
	return tray


func slide(number: int, now: bool, instant := false) -> void:
	opened[number] = now
	_handles[number].prompt = "Close the drawer" if now else "Open the drawer"
	var to := _homes[number] + (Vector3.BACK * _depths[number] * 0.72 if now else Vector3.ZERO)
	if instant:
		_trays[number].position = to
		return
	sound("drawer_open" if now else "drawer_close", _homes[number], -14.0, 1.25)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_trays[number], ^"position", to, OPEN_SECONDS)


func capture() -> Variant:
	return opened.duplicate()


func restore(state: Variant) -> void:
	for i: int in mini(opened.size(), (state as Array).size()):
		slide(i, bool(state[i]), true)
