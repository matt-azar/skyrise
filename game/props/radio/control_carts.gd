extends Prop
## The shelf of tape carts by the door. A few can be taken to the cart machine.

const Machine := preload("res://game/props/radio/cart_machine.gd")
const PLACES: Array[Vector3] = [Vector3(-0.42, 0.843, 0.03), Vector3(0.02, 0.843, 0.03), Vector3(0.44, 0.843, 0.03)]


func _ready() -> void:
	for i: int in PLACES.size():
		var id: String = Machine.LOOSE[i][0]
		var cart := Machine.cart_mesh(id)
		cart.position = PLACES[i]
		cart.rotation.y = [0.12, -0.06, 0.2][i]
		add_child(cart)
		Blocks.light_from_probes(cart)
		var take := handle("Take the %s" % String(Machine.LOOSE[i][1]).to_lower(), Vector3(0.18, 0.08, 0.16), PLACES[i] + Vector3.UP * 0.03,
				func(player: Player) -> void:
					Hands.of(player).take(Machine.held_cart(id))
					sound("radio_ctl_cart", PLACES[i], -12.0, 1.3))
		take.name = "Take%d" % i
		var kept := KeptPlace.make(take, [cart], "cart:" + id)
		kept.elsewhere = func() -> bool: return get_tree().get_nodes_in_group(&"radio_cart_machine").any(func(machine: Node) -> bool: return machine.get(&"_spare_id") == id)
		take.add_child(kept)
