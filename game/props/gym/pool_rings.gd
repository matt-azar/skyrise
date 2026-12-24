extends Prop
## A bucket with five dive rings.

var _rings: Held


func _ready() -> void:
	_rings = GymPoolGear.dive_rings()
	_rings.position = Vector3(0, 0.14, 0)
	add_child(_rings)
	Blocks.light_from_probes(_rings)
	handle("Take the dive rings", Vector3(0.34, 0.4, 0.34), Vector3(0, 0.18, 0), _on_used)


func _on_used(player: Player) -> void:
	sound("gym_pool_clink", Vector3(0, 0.2, 0), -10.0, 0.8)
	if Hands.has(self, "dive_rings"):
		Hands.of(player).discard()
		_rings.show()
		return
	_rings.hide()
	for ring: Node in get_tree().get_nodes_in_group(GymPoolDiveRing.GROUP): # The old ones come out of the pool.
		ring.queue_free()
	Hands.of(player).take(GymPoolGear.dive_rings())
	Captions.say(self, "Five rings. Throw them in, then go and get them.")
