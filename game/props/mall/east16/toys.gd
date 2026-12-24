extends Prop
## A bin of dog toys. Every one of them squeaks.

const TOYS: Array[String] = ["duck", "bone", "ring", "sausage"]

@export var top := 0.62

var squeezed := 0

var _toys: Array[Node3D] = []


func _ready() -> void:
	for i: int in TOYS.size():
		var angle := TAU * i / 4.0 + 0.5
		var toy := pivot(Vector3(cos(angle) * 0.22, top, sin(angle) * 0.22))
		toy.rotation.y = -angle * 1.7
		match TOYS[i]:
			"duck":
				part(Shapes.sphere(Vector3(0.12, 0.1, 0.17), Blocks.material("#f0c030 r0.35")), Vector3(0, 0.05, 0), toy)
				ball(0.045, Vector3(0, 0.13, 0.055), "#f0c030 r0.35", toy)
				part(Shapes.sphere(Vector3(0.035, 0.014, 0.05), Blocks.material("#e0702a r0.4")), Vector3(0, 0.122, 0.105), toy)
				for side: float in [-1.0, 1.0]:
					ball(0.007, Vector3(side * 0.024, 0.145, 0.09), "#1d1f24 r0.2", toy)
			"bone":
				tube([Vector3(-0.08, 0.035, 0), Vector3(0.08, 0.035, 0)], 0.024, "#f4ead8 r0.5", toy)
				for end: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1)]:
					ball(0.034, Vector3(end.x * 0.085, 0.035, end.y * 0.028), "#f4ead8 r0.5", toy)
			"ring":
				var hoop := TorusMesh.new()
				hoop.inner_radius = 0.045
				hoop.outer_radius = 0.09
				hoop.material = Blocks.material("#1f8a86 r0.4")
				part(hoop, Vector3(0, 0.03, 0), toy)
			"sausage":
				tube([Vector3(-0.1, 0.05, 0), Vector3(-0.05, 0.035, 0.01), Vector3(0.05, 0.035, 0.01), Vector3(0.1, 0.05, 0)], 0.026, "#c0503a r0.35", toy)
				rounded(Vector3(0.15, 0.04, 0.09), 0.018, Vector3(0, 0.02, 0), "#e0a860 r0.6", toy)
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
