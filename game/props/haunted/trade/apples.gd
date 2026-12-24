extends Prop
## A bucket of apples for Bishop. F eats one, and he would rather you didn't.

const MODEL := "res://art/models/food_apple_01/food_apple_01.gltf"

var _shown: Array[Node3D] = []


func _ready() -> void:
	for at: Vector3 in [Vector3(-0.06, 0.2, 0.03), Vector3(0.05, 0.2, 0.06), Vector3(0.02, 0.2, -0.07), Vector3(-0.01, 0.255, 0.0)]:
		var apple := (load(MODEL) as PackedScene).instantiate() as Node3D
		apple.position = at
		apple.rotation = Vector3(randf_range(-0.5, 0.5), randf() * TAU, 0)
		add_child(apple)
		Blocks.light_from_probes(apple)
		_shown.append(apple)
	handle("Take an apple", Vector3(0.34, 0.2, 0.34), Vector3(0, 0.3, 0), _take)


func _take(by: Player) -> void:
	if Hands.has(self, HauntedBishop.APPLE):
		Hands.of(by).discard()
		return
	var held := Held.new(HauntedBishop.APPLE, "Apple", Vector3(0.08, 0.08, 0.08))
	held.add_child((load(MODEL) as PackedScene).instantiate())
	held.verb = "Take a bite"
	held.on_use = func(player: Player) -> void:
		Sounds.play(player, "crunch", Vector3(0, 1.5, 0), -8.0)
		Captions.say(player, "Behind you, something sighs.")
		Hands.of(player).discard()
	Hands.of(by).take(held)
	sound("haunted_trade_slot", Vector3(0, 0.3, 0), -16.0)
