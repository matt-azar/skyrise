extends Prop
## Something small left on block 2, once the mile is whole.

var _made := false


func _ready() -> void:
	if Facts.has(GymPoolIvy.FACT):
		_leave()
		return
	GymPool.hear(self, func(what: StringName) -> void:
		if what == &"mile":
			get_tree().create_timer(7.0).timeout.connect(_leave))


func _leave() -> void:
	if _made:
		return
	_made = true
	var towel := GymPoolGear.towel()
	towel.position = Vector3(0, 0.71, 0.02)
	towel.rotation.x = deg_to_rad(-9)
	add_child(towel)
	Blocks.light_from_probes(towel)
	var card := Document.new()
	card.name = "Card"
	card.text = "gym_pool/thanks"
	card.position = Vector3(0, 0.807, 0.0)
	card.rotation_degrees = Vector3(-9, 6, 0)
	add_child(card)
	handle("Take the warm towel", Vector3(0.34, 0.1, 0.12), Vector3(0, 0.75, 0.2), func(player: Player) -> void:
		if towel.visible:
			towel.hide()
			Hands.of(player).take(GymPoolGear.towel())
			Captions.say(self, "Warm from the boiler room."))
