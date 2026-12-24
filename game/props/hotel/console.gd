extends Prop
## A console table with one drawer. `holds` is what somebody left in it: "card",
## "letter", "matches" or nothing.

@export var holds := ""

const OUT := 0.2

var is_open := false
var is_empty := false

var _drawer: Node3D
var _front: Interactable
var _inside: Interactable
var _thing: Node3D


func _ready() -> void:
	remember()
	_drawer = pivot(Vector3(0, 0.725, 0))
	box(Vector3(0.47, 0.13, 0.016), Vector3(0, 0, 0.146), "hotel_walnut", _drawer)
	box(Vector3(0.45, 0.008, 0.27), Vector3(0, -0.05, 0), "hotel_velvet_green", _drawer)
	box(Vector3(0.45, 0.09, 0.01), Vector3(0, -0.01, -0.13), "hotel_walnut", _drawer)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.01, 0.09, 0.27), Vector3(side * 0.225, -0.01, 0), "hotel_walnut", _drawer)
		box(Vector3(0.43, 0.005, 0.006), Vector3(0, side * 0.052, 0.155), "hotel_gold", _drawer)
	ball(0.014, Vector3(0, 0, 0.168), "hotel_gold", _drawer)
	_front = handle("", Vector3(0.47, 0.14, 0.05), Vector3(0, 0, 0.16), func(_player: Player) -> void: slide(not is_open), _drawer)
	if not holds.is_empty():
		_thing = _make().get_child(0) as Node3D
		var made := _thing.get_parent()
		made.remove_child(_thing)
		made.free()
		_drawer.add_child(_thing)
		_thing.position = Vector3(0.04, -0.043, 0.06)
		_thing.rotation.y = 0.2
		_inside = handle("Take the " + {"card": "postcard", "letter": "letter", "matches": "matchbook"}[holds] as String,
				Vector3(0.3, 0.06, 0.16), Vector3(0, -0.01, 0.06), _take, _drawer)
	_show()


func capture() -> Variant:
	return [is_open, is_empty]


func restore(state: Variant) -> void:
	is_open = state[0]
	is_empty = state[1]
	_drawer.position.z = OUT if is_open else 0.0
	_show()


func slide(out: bool) -> void:
	is_open = out
	sound("hotel_drawer", Vector3(0, 0.7, 0.15), -14.0, 1.0 if out else 1.1)
	create_tween().tween_property(_drawer, "position:z", OUT if out else 0.0, 0.35).set_trans(Tween.TRANS_SINE)
	_show()


func _show() -> void:
	_front.prompt = "Close the drawer" if is_open else "Open the drawer"
	if _thing != null:
		_thing.visible = is_open and not is_empty
		_inside.enabled = _thing.visible
		_inside.collision_layer = Interactable.LAYER if _thing.visible else 0


func _take(player: Player) -> void:
	is_empty = true
	_show()
	Hands.of(player).take(_make())


func _make() -> Held:
	match holds:
		"matches":
			return HotelPost.matches()
		"letter":
			return HotelPost.letter("Front Desk, The Evenholm")
	return HotelPost.postcard()
