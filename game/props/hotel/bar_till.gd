extends Prop
## The till. It opens, and has one card in it.

var _drawer: Node3D
var _open := false


func _ready() -> void:
	remember()
	var body := (load("res://art/models/CashRegister_01/CashRegister_01.gltf") as PackedScene).instantiate() as Node3D
	body.scale = Vector3.ONE * 0.8
	body.position = Vector3(-0.05, 0, 0.0)
	add_child(body)
	_drawer = body.get_node_or_null(^"CashRegister_011_drawer") as Node3D
	var button := handle("Ring it up", Vector3(0.42, 0.42, 0.42), Vector3(0, 0.22, 0.05), func(_player: Player) -> void: _swing(not _open, true))
	button.name = "Till"
	_swing(false, false)
	var card := pivot(Vector3(0.02, 0.05, 0.22), _drawer if _drawer != null else self)
	box(Vector3(0.09, 0.002, 0.05), Vector3.ZERO, "#efe6cc r0.9", card)
	Blocks.light_from_probes(self)


func capture() -> Variant:
	return _open


func restore(state: Variant) -> void:
	_swing(bool(state), false)


func _swing(now: bool, heard: bool) -> void:
	_open = now
	if _drawer == null:
		return
	var to := 0.184 if now else -0.012
	if not heard:
		_drawer.position.z = to
		return
	sound("order_bell" if now else "door_close", Vector3(0, 0.3, 0), -14.0, 1.4)
	create_tween().tween_property(_drawer, "position:z", to, 0.25).set_trans(Tween.TRANS_BACK if now else Tween.TRANS_SINE)
	if now:
		Captions.say(self, "There is no money in the drawer. A card says: \"Takings are in the office safe.\"")
