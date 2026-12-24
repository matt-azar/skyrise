extends WhiteRoomProp
## A cane that leans on the wall by the bed. Taken away, it is back once the
## room changes.

var _cane: Node3D
var _take: Interactable
var _held: Held


func _ready() -> void:
	middle = Vector3(0, 0.5, 0)
	_cane = pivot(Vector3.ZERO)
	_cane.rotation.x = -0.11
	_make(_cane)
	_take = handle("Take the cane", Vector3(0.16, 0.95, 0.2), Vector3(0, 0.48, 0), _pick_up)
	live()


func _make(parent: Node3D) -> void:
	cylinder(0.011, 0.82, Vector3(0, 0.42, 0), "#4a2f22 r0.35", parent)
	cylinder(0.013, 0.03, Vector3(0, 0.015, 0), "#c4a866 r0.38 m0.35", parent)
	cylinder(0.014, 0.02, Vector3(0, 0.82, 0), "#c4a866 r0.38 m0.35", parent)
	tube([Vector3(0, 0.83, 0), Vector3(0, 0.88, 0.004), Vector3(0, 0.905, 0.03), Vector3(0, 0.905, 0.07), Vector3(0, 0.885, 0.1)], 0.013, "#eceee9 r0.25", parent)


func _pick_up(player: Player) -> void:
	_held = Held.new(&"white_room_cane", "Cane", Vector3(0.05, 0.92, 0.12))
	_held.verb = "Tap"
	_held.pose = Transform3D(Basis(Vector3.RIGHT, -0.25), Vector3(0.26, -0.98, -0.5))
	_make(_held)
	_held.on_use = func(by: Player) -> void: Sounds.play(by, "white_room_suite_cane", Vector3(0.2, 0.0, -0.4), -8.0, randf_range(0.96, 1.04))
	Hands.of(player).take(_held)
	_away(true)


func _away(now: bool) -> void:
	_cane.visible = not now
	_take.enabled = not now
	_take.collision_layer = 0 if now or not here else Interactable.LAYER


func _grow_old(_age: int, _instant: bool) -> void:
	if is_instance_valid(_held) and not Hands.has(self, "white_room_cane"):
		_held = null
	if not is_instance_valid(_held):
		_away(false)
