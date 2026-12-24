extends Prop
## One thing lying about that can be picked up: a parcel, or a find, from
## "loose" in data/basement_freight/mail.json. It is back when the floor is.

@export var goods := ""

var _spot: FreightSpot


func _ready() -> void:
	collision_layer = 0
	_spot = FreightSpot.add(self, Vector3.ZERO, Vector3(0.4, 0.3, 0.34))
	_spot.accepts = func(_held: Held) -> bool: return false
	_spot.put(FreightGoods.unpack(Building.read_json("res://data/basement_freight/mail.json").loose[goods]))

	if get_tree().get_first_node_in_group(&"player") == null:
		return
	var held := Hands.carried(self)
	if held != null and held.data.get("goods", "") == goods:
		_spot.clear()
	else:
		_spot.item.data["goods"] = goods
