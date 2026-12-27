class_name CathedralTreasuryLight
extends Prop
## Candles and lanterns to light and put out. The wax and the holder are the prop's own boxes.

## Where the flames stand, as [x, y, z].
@export var flames: Array = []
@export var thing := "candles"
@export var size := 1.8
@export var lit := true

var _fire: MultiMeshInstance3D
var _handle: Interactable


func _ready() -> void:
	remember()
	var points: Array[Vector3] = []
	var room := AABB()
	for each: Array in flames:
		var at := Vector3(each[0], each[1], each[2])
		room = AABB(at, Vector3.ZERO) if points.is_empty() else room.expand(at)
		points.append(at)
	_fire = CathedralTreasuryFlames.add(self, points, size)
	room = room.grow(0.07)
	_handle = handle("", room.size + Vector3(0, 0.08, 0), room.get_center() - Vector3(0, 0.03, 0), func(_player: Player) -> void:
		_show(not lit)
		sound("cathedral_treasury_light" if lit else "cathedral_treasury_sprig", room.get_center(), -8.0, randf_range(0.94, 1.08)))
	_show(lit)


func _show(now: bool) -> void:
	lit = now
	_fire.visible = now
	_handle.prompt = ("Put out the " if now else "Light the ") + thing


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	_show(bool(state))
