extends Prop
## A jar of dog biscuits.

const Pieces := preload("res://game/props/mall/pieces.gd")

@export var at := Vector3(0, 0.1, 0)


func _ready() -> void:
	handle("Take a biscuit", Vector3(0.18, 0.24, 0.18), at, _take)


func _take(player: Player) -> void:
	sound("mall_latch", at, -12.0, 0.9)
	var held := Held.new(&"dog_biscuit", "Dog biscuit", Vector3(0.07, 0.015, 0.03))
	part(Pieces.of("mall_dog_biscuit", "One"), Vector3.ZERO, held)
	held.pose = Transform3D(Basis.IDENTITY, Vector3(0.13, -0.15, -0.36))
	held.verb = "Eat"
	held.on_use = func(by: Player) -> void:
		Sounds.play(by.camera, "crunch", Vector3(0, -0.2, -0.4), -10.0, 0.8)
		Captions.say(by, "It is hard and tastes of liver.")
		Hands.of(by).discard()
	Hands.of(player).take(held)
