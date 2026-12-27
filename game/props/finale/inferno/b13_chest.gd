class_name B13Chest
extends Prop
## An oak chest with iron bands, whose lid still opens. A full one has coins to take,
## and another only a few left on its boards.

const OPEN := deg_to_rad(105)

@export var full := false

var open := false

var _lid: Node3D
var _handle: Interactable
var _coins: Interactable
var _shut_lid: CollisionShape3D
var _open_lid: CollisionShape3D
var _swing: Tween


func _ready() -> void:
	var hall := B13Hall.of(self)
	var lit := Vector2(0.8, 0)
	var oak := hall.oak(lit)
	hall.put("chest_base", oak, Vector3.ZERO, self)
	_lid = pivot(Vector3(0, 0.5, -0.32))
	hall.put("chest_lid", oak, Vector3.ZERO, _lid)
	hall.put("hoard_coins" if full else "few_coins", hall.stone(Color("#6d5026"), 0.0, 0.9, 1.0, lit), Vector3.ZERO, self)
	if full:
		hall.put("hoard", FinaleGround.of(self).material_of("b13"), Vector3.ZERO, self)
	# Hollow, so that a coin can be thrown in.
	Blocks.add_shape(self, "Front", Vector3(1.12, 0.5, 0.05), Vector3(0, 0.25, 0.3))
	Blocks.add_shape(self, "Back", Vector3(1.12, 0.5, 0.05), Vector3(0, 0.25, -0.3))
	Blocks.add_shape(self, "West", Vector3(0.05, 0.5, 0.6), Vector3(-0.53, 0.25, 0))
	Blocks.add_shape(self, "East", Vector3(0.05, 0.5, 0.6), Vector3(0.53, 0.25, 0))
	var deep := 0.4 if full else 0.065
	Blocks.add_shape(self, "Bottom", Vector3(1.05, deep, 0.58), Vector3(0, deep / 2.0, 0))
	Blocks.add_shape(self, "ShutLid", Vector3(1.12, 0.24, 0.66), Vector3(0, 0.62, 0))
	Blocks.add_shape(self, "OpenLid", Vector3(1.12, 0.62, 0.24), Vector3(0, 0.75, -0.5))
	_shut_lid = get_node(^"ShutLid") as CollisionShape3D
	_open_lid = get_node(^"OpenLid") as CollisionShape3D
	_handle = handle("Open the chest", Vector3(1.2, 0.8, 0.8), Vector3(0, 0.42, 0.05), func(_who: Player) -> void: _turn(not open))
	if full:
		_coins = handle("Take a coin", Vector3(0.98, 0.16, 0.52), Vector3(0, 0.5, 0), func(who: Player) -> void: B13Heap.pick(self, who))
	_show(0.0)
	remember()


func capture() -> Dictionary:
	return {"open": open}


func restore(state: Dictionary) -> void:
	open = state.get("open", false)
	_show(1.0 if open else 0.0)


func _turn(to: bool) -> void:
	open = to
	if to:
		sound("creak", Vector3(0, 0.6, -0.3), -6.0, 0.8)
	if _swing != null:
		_swing.kill()
	_swing = create_tween()
	_swing.tween_method(_show, clampf(-_lid.rotation.x / OPEN, 0.0, 1.0), 1.0 if to else 0.0, 1.5 if to else 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT if to else Tween.EASE_IN)
	if not to:
		_swing.tween_callback(sound.bind("cathedral_choir_lid", Vector3(0, 0.6, 0), -3.0, 0.8))


func _show(share: float) -> void:
	_lid.rotation.x = -OPEN * share
	_shut_lid.disabled = share > 0.1
	_open_lid.disabled = share < 0.9
	_handle.prompt = "Close the chest" if open else "Open the chest"
	_handle.position.y = 0.12 if open else 0.42 # Below the rim, so that what lies inside can be reached.
	if _coins != null:
		_coins.enabled = open
		_coins.collision_layer = Interactable.LAYER if open else 0
