extends Prop
## A bin of dog toys. Every one of them squeaks.

const Pieces := preload("res://game/props/mall/pieces.gd")
const TOYS: Array[String] = ["duck", "bone", "ring", "sausage"]

@export var top := 0.62

var squeezed := 0

var _toys: Array[Node3D] = []


func _ready() -> void:
	for i: int in TOYS.size():
		var angle := TAU * i / 4.0 + 0.5
		var toy := pivot(Vector3(cos(angle) * 0.22, top, sin(angle) * 0.22))
		toy.rotation.y = -angle * 1.7
		part(Pieces.of("mall_dog_toys", TOYS[i].capitalize()), Vector3.ZERO, toy)
		_toys.append(toy)
		handle("Squeeze the " + TOYS[i], Vector3(0.18, 0.18, 0.18), toy.position + Vector3(0, 0.07, 0), func(_player: Player) -> void: squeeze(i))


func squeeze(i: int) -> void:
	squeezed += 1
	var toy := _toys[i]
	sound("mall_squeak_%d" % i, toy.position, -5.0, randf_range(0.92, 1.1))
	get_tree().call_group(&"mall_parrot", &"heard", "mall_squeak_%d" % i)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(toy, "scale", Vector3(1.18, 0.6, 1.18), 0.1)
	tween.tween_property(toy, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
