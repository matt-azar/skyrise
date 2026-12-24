extends GymRingProp
## The swear jar. A quarter each, and Rooster Kehoe has paid for most of it.

const SAID: Array[String] = ["You say it quietly. The jar hears you.", "That was a fifty-cent word.", "You pay in advance.", "The jar is nearly a new speed bag."]
const START := 46

var coins := START

var _pile: MultiMeshInstance3D


func _ready() -> void:
	remember()
	_pile = MultiMeshInstance3D.new()
	_pile.multimesh = MultiMesh.new()
	_pile.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_pile.multimesh.mesh = Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.012, 0), Vector2(0.012, 0.002), Vector2(0, 0.002)]), Blocks.material("#b9bdc2 r0.35 m1"), 14)
	_pile.multimesh.instance_count = 140
	_pile.visibility_range_end = 10.0
	add_child(_pile)
	var dice := RandomNumberGenerator.new()
	dice.seed = 64
	for i: int in 140:
		var layer := i / 9
		var way := Vector2.from_angle(dice.randf() * TAU) * sqrt(dice.randf()) * 0.041
		_pile.multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(dice.randf_range(-0.35, 0.35), dice.randf() * TAU, dice.randf_range(-0.35, 0.35))),
				Vector3(way.x, 0.012 + layer * 0.0065 + dice.randf() * 0.004, way.y)))
	words("LANGUAGE", 0.017, Vector3(0, 0.086, 0.0585), Color("1c2b4a"), "bold")
	words("25¢", 0.026, Vector3(0, 0.066, 0.0585), Color("e4572e"), "round")
	handle("Pay the swear jar", Vector3(0.15, 0.22, 0.15), Vector3(0, 0.1, 0), func(_by: Player) -> void: pay())
	_show()


func capture() -> Variant:
	return coins


func restore(state: Variant) -> void:
	coins = int(state)
	_show()


func pay() -> void:
	coins = mini(coins + 1, 9999)
	sound(S + "coin", Vector3(0, 0.1, 0), -4.0, randf_range(0.95, 1.06))
	tell(SAID[(coins - START - 1) % SAID.size()] + "  $%.2f." % (coins * 0.25), 2.6)
	_show()


func _show() -> void:
	_pile.multimesh.visible_instance_count = clampi(coins, 0, 140)
