extends Prop
## The ring buoy on its hook, and the long rescue hook beside it.

var _ring: Held
var _pole: Node3D


func _ready() -> void:
	_ring = GymPoolGear.ring_buoy()
	_ring.position = Vector3(0, 0.36, 0.05)
	_ring.rotation.x = PI / 2.0
	add_child(_ring)
	Blocks.light_from_probes(_ring)
	handle("Take the ring buoy", Vector3(0.75, 0.75, 0.16), Vector3(0, 0.36, 0.12), _on_ring)
	words("FOR EMERGENCIES,\nAND PRACTICE", 0.05, Vector3(0, 0.86, 0.024), Color("f1ece0"), "round")
	_pole = GymPoolGear.hook()
	_pole.position = Vector3(-0.66, 0.35, 0.05)
	_pole.rotation = Vector3(PI / 2.0, 0, 0)
	add_child(_pole)
	Blocks.light_from_probes(_pole)
	for y: float in [-0.4, 0.95]:
		box(Vector3(0.09, 0.03, 0.05), Vector3(-0.66, y, 0.02), "chrome")
	handle("Take the rescue hook", Vector3(0.2, 2.1, 0.14), Vector3(-0.66, 0.3, 0.1), _on_pole)


func _on_ring(player: Player) -> void:
	_swap(player, _ring, "ring_buoy")


func _on_pole(player: Player) -> void:
	_swap(player, _pole, "rescue_hook")


func _swap(player: Player, thing: Node3D, id: String) -> void:
	sound("gym_pool_click", Vector3.ZERO, -8.0)
	if Hands.has(self, id):
		Hands.of(player).discard()
		thing.show()
	elif thing.visible:
		thing.hide()
		Hands.of(player).take(GymPoolGear.make("hook" if id == "rescue_hook" else id))
	else:
		thing.show() # Somebody has put a new one here.
