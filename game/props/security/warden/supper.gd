extends Prop
## The warden's supper, under a cover. Half of the sandwich can be eaten.

var bites := 0
var is_open := false

var _cover: Node3D
var _halves: Array[MeshInstance3D] = []
var _eat: Interactable


func _ready() -> void:
	remember()
	for i: int in 3: # The other half, a bite at a time.
		_halves.append(rounded(Vector3(0.034, 0.03, 0.05), 0.006, Vector3(0.036 + i * 0.034, 0.757, 0.13), "#d9b98a r0.9"))
	_cover = pivot(Vector3(0, 0.742, 0.12))
	lathe([Vector2(0.14, 0), Vector2(0.138, 0.03), Vector2(0.11, 0.09), Vector2(0.05, 0.125), Vector2(0.012, 0.13), Vector2(0.016, 0.15), Vector2(0, 0.158)] as Array[Vector2], Vector3.ZERO, "#c4c8c4 r0.15 m1", _cover)
	var slip := Document.new()
	slip.name = "Slip"
	slip.text = "security_warden/supper"
	slip.position = Vector3(-0.27, 0.733, -0.06)
	slip.rotation.y = 0.4
	add_child(slip)
	var lift := handle("Lift the cover", Vector3(0.26, 0.14, 0.2), Vector3(0, 0.1, -0.04), func(_player: Player) -> void: _lift(not is_open), _cover)
	lift.name = "Lift"
	_eat = handle("Eat a little", Vector3(0.24, 0.08, 0.2), Vector3(0, 0.78, 0.12), func(_player: Player) -> void: _bite())
	_lift(false, true)


func _bite() -> void:
	if bites >= 3:
		return
	bites += 1
	sound("bite", Vector3(0, 0.78, 0.12), -8.0)
	_show_food()


func _lift(now: bool, instant := false) -> void:
	is_open = now
	(_cover.get_node(^"Lift") as Interactable).prompt = "Put the cover back" if now else "Lift the cover"
	_show_food()
	var to := Vector3(0.27, 0.735, -0.12) if now else Vector3(0, 0.742, 0.12)
	if instant:
		_cover.position = to
		return
	sound("hotel_cloche", _cover.position, -12.0)
	var move := create_tween().set_trans(Tween.TRANS_SINE)
	move.tween_property(_cover, "position", (_cover.position + to) / 2.0 + Vector3.UP * 0.16, 0.25)
	move.tween_property(_cover, "position", to, 0.25)


## What is left on the plate, and whether it can be reached.
func _show_food() -> void:
	for i: int in 3:
		_halves[i].visible = i < 3 - bites
	var can_eat := is_open and bites < 3
	_eat.enabled = can_eat
	_eat.collision_layer = Interactable.LAYER if can_eat else 0


func capture() -> Dictionary:
	return {"bites": bites, "open": is_open}


func restore(state: Dictionary) -> void:
	bites = clampi(int(state.get("bites", 0)), 0, 3)
	_lift(bool(state.get("open", false)), true)
