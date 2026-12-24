extends Prop
## The till on the order desk. The clerk stands at +Z.

const MODEL := "res://art/models/CashRegister_01/CashRegister_01.gltf"
const OUT := 0.2

var is_open := false

var _drawer: Node3D
var _home := Vector3.ZERO
var _handle: Interactable


func _ready() -> void:
	var till := (load(MODEL) as PackedScene).instantiate() as Node3D
	till.scale = Vector3.ONE * 0.8
	add_child(till)
	Blocks.light_from_probes(till)
	_drawer = till.find_child("*drawer*", true, false) as Node3D
	_home = _drawer.position
	_handle = handle("Ring up a sale", Vector3(0.44, 0.5, 0.4), Vector3(0, 0.25, 0.02), func(_by: Player) -> void: ring_up())


func ring_up() -> void:
	is_open = not is_open
	_handle.prompt = "Close the drawer" if is_open else "Ring up a sale"
	sound("bowling_register" if is_open else "drawer_close", Vector3(0, 0.2, 0.2), -8.0, 0.9)
	create_tween().tween_property(_drawer, ^"position", _home + (Vector3(0, 0, OUT) if is_open else Vector3.ZERO), 0.3).set_trans(Tween.TRANS_BACK)
	if is_open:
		Captions.say(self, ["Two pennies, for the eyes. You leave them.", "A pressed lily, and a note: I owe the till $18. J. M.", "Empty, but it has been dusted."].pick_random())
