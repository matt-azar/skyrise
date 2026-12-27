extends Prop
## A birch broom on a peg. The origin is on the floor, against the wall.

const STRAW := "res://art/models/evening_things/evening_things.glb"

var _shown: Node3D
var _handle: Interactable


func _ready() -> void:
	_shown = _broom()
	_shown.position = Vector3(0, 0.02, 0.07)
	_shown.rotation.x = -0.02
	add_child(_shown)
	_handle = handle("Take the broom", Vector3(0.3, 1.5, 0.2), Vector3(0, 0.8, 0.1), _on_used)


func _broom() -> Node3D:
	var broom := Node3D.new()
	Blocks.add_mesh(broom, "Handle", Blocks.cylinder_mesh(Vector3(0.028, 1.1, 0.028), "#8d6a44 r0.8"), Vector3(0, 0.9, 0))
	var things := (load(STRAW) as PackedScene).instantiate() as Node3D
	var straw := things.get_node(^"corn_broom") as Node3D
	things.remove_child(straw)
	straw.owner = null
	things.free()
	straw.position = Vector3.ZERO
	broom.add_child(straw)
	Blocks.light_from_probes(straw)
	return broom


func _on_used(by: Player) -> void:
	if Hands.has(self, "broom"):
		Hands.of(by).discard()
		_show(true)
		return
	_show(false)
	var held := Held.new(&"broom", "Broom", Vector3(0.22, 1.45, 0.14))
	held.add_child(_broom())
	held.verb = "Sweep"
	held.pose = Transform3D(Basis.from_euler(Vector3(0.35, 0.2, -0.25)), Vector3(0.3, -1.35, -0.95))
	held.on_use = func(player: Player) -> void:
		Sounds.play(player, "haunted_trade_sweep", Vector3.ZERO, -12.0, randf_range(0.9, 1.1))
		var tween := held.create_tween()
		tween.tween_property(held, ^"rotation:z", 0.15, 0.2)
		tween.tween_property(held, ^"rotation:z", -0.25, 0.25)
	Hands.of(by).take(held)
	sound("haunted_trade_slot", Vector3(0, 1.3, 0), -14.0)


func _show(there: bool) -> void:
	_shown.visible = there
	_handle.prompt = "Take the broom" if there else "Hang up the broom"
