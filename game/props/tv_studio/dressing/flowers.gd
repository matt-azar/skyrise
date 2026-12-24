extends Prop
## Cut flowers in a vase. They are always fresh.

@export_enum("lilies", "tulips") var style := "tulips"
@export var card := ""

var _heads: Node3D


func _ready() -> void:
	add_to_group(&"tv_blown")
	_heads = pivot(Vector3(0, 0.27, 0))
	var tints: Array[String] = ["#d06a28 r0.6", "#c79a3a r0.6", "#e2d8c2 r0.6"]
	if style == "lilies":
		tints = ["#efe8dc r0.6", "#efe8dc r0.6", "#e6b8a0 r0.6"]
	for i: int in 11:
		var angle := i * 2.4
		var lean := 0.05 + 0.035 * sqrt(i as float)
		var tip := Vector3(cos(angle) * lean * 1.6, 0.21 + 0.07 * cos(i * 1.9) - lean * 0.25, sin(angle) * lean * 1.6)
		tube([Vector3(cos(angle) * 0.01, -0.12, sin(angle) * 0.01), Vector3(cos(angle) * lean * 0.5, 0.08, sin(angle) * lean * 0.5), tip], 0.0025, "#4a6a3a r0.7", _heads)
		var flower := pivot(tip, _heads)
		flower.rotation = Vector3(sin(angle) * lean * 3.5, angle, -cos(angle) * lean * 3.5)
		if style == "tulips":
			for petal: int in 4:
				var leaf := pivot(Vector3.ZERO, flower)
				leaf.rotation.y = TAU * petal / 4.0
				var side := part(Shapes.sphere(Vector3(0.032, 0.05, 0.014), Blocks.material(tints[i % 3]), 10), Vector3(0, 0.022, 0.011), leaf)
				side.rotation.x = -0.1
		else:
			for petal: int in 6:
				var leaf := pivot(Vector3.ZERO, flower)
				leaf.rotation.y = TAU * petal / 6.0
				var side := part(Shapes.sphere(Vector3(0.036, 0.009, 0.095), Blocks.material(tints[petal % 3]), 10), Vector3(0, 0.026, 0.04), leaf)
				side.rotation.x = -0.55
			ball(0.01, Vector3(0, 0.026, 0), "#c79a3a r0.7", flower)
		if i % 2 == 0:
			var blade := pivot(Vector3(0, -0.02, 0), _heads)
			blade.rotation = Vector3(0.5, angle + 0.8, 0)
			part(Shapes.sphere(Vector3(0.026, 0.2, 0.005), Blocks.material("#557a44 r0.7"), 10), Vector3(0, 0.1, 0.02), blade)
	TvWeld.all(_heads)
	handle("Smell the flowers", Vector3(0.26, 0.5, 0.26), Vector3(0, 0.3, 0), func(player: Player) -> void:
		blow(global_position, Vector3.ZERO)
		Captions.say(player, card if not card.is_empty() else "Cut this morning."))


func blow(from: Vector3, _way: Vector3) -> void:
	if global_position.distance_to(from) > 1.6:
		return
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_heads, "rotation:x", -0.1, 0.12)
	tween.tween_property(_heads, "rotation:x", 0.05, 0.18)
	tween.tween_property(_heads, "rotation:x", 0.0, 0.3)
