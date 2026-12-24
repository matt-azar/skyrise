extends Prop
## A cash register that rings up whatever the player is carrying. Everything
## comes to nothing, one way or another.

@export var shop := "Marlowe's"

const EXCUSES: Array[String] = [
	"Discount for being the only customer", "Staff discount, just in case", "Less patience, for waiting", "Coupon, found in register", "Employee of the month, by default",
]

var _drawer: Node3D
var _shut := 0.0
var _open := false
var _flag: Label3D
var _sales := 0
var _handle: Interactable


func _ready() -> void:
	var till := (load("res://art/models/CashRegister_01/CashRegister_01.gltf") as PackedScene).instantiate() as Node3D
	till.scale = Vector3.ONE * 0.8
	add_child(till)
	_drawer = till.get_node(^"CashRegister_011_drawer") as Node3D
	_shut = _drawer.position.z
	_handle = handle("Ring up nothing", Vector3(0.46, 0.5, 0.42), Vector3(0.03, 0.24, 0.02), _ring)
	Blocks.add_shape(self, "TillShape", Vector3(0.44, 0.48, 0.34), Vector3(0.03, 0.24, 0))
	_flag = words("", 0.05, Vector3(0.015, 0.467, 0.06), Color(0.1, 0.05, 0.03), "serif_bold")
	Blocks.light_from_probes(till)


func _process(_delta: float) -> void:
	var held := Hands.carried(self)
	_handle.prompt = "Close the drawer" if _open else ("Ring up the " + held.title.to_lower() if held != null else "Ring up nothing")


func _ring(_player: Player) -> void:
	_open = not _open
	create_tween().tween_property(_drawer, "position:z", _shut + (0.2 if _open else 0.0), 0.22).set_trans(Tween.TRANS_QUAD)
	if not _open:
		_flag.text = ""
		sound("film_can", Vector3(0, 0.1, 0.1), -10.0, 0.8)
		return
	sound("mall_w15_till", Vector3(0, 0.3, 0), -6.0)
	var held := Hands.carried(self)
	if held == null:
		_flag.text = "0.00"
		Captions.say(self, "No sale. The drawer has one button in it, and a peppermint.")
		return
	var price := 4 + absi(held.title.hash()) % 60
	_flag.text = "%d.00" % price
	Captions.say(self, "%s: one %s, $%d.00. %s: $%d.00. Please come again." % [shop, held.title.to_lower(), price, EXCUSES[_sales % EXCUSES.size()], price], 7.0)
	_sales += 1
