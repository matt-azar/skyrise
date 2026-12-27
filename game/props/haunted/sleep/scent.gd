extends HauntedSleep
## An atomizer of scent. It is called Night Lily.

const LINES: Array[String] = ["It smells of lilies."]
const THINGS := "res://art/models/casino_things/casino_things.gltf"

var _sprays := 0


func _ready() -> void:
	var bottle := pivot(Vector3.ZERO)
	MadeModel.add(bottle, THINGS, "ScentBottle", Vector3.ZERO, Vector3.ZERO, 1.1)
	lathe([Vector2(0, 0.076), Vector2(0.013, 0.076), Vector2(0.012, 0.086), Vector2(0.005, 0.09), Vector2(0.005, 0.1), Vector2(0, 0.103)] as Array[Vector2], Vector3.ZERO, "haunted_brass", bottle)
	tube([Vector3(0, 0.094, 0), Vector3(0, 0.094, 0.022)] as Array[Vector3], 0.003, "haunted_brass", bottle)
	var hose: Array[Vector3] = []
	hose.assign(Shapes.bent(PackedVector3Array([Vector3(0, 0.094, 0), Vector3(0.02, 0.1, -0.014), Vector3(0.05, 0.085, -0.02), Vector3(0.062, 0.055, -0.018)])))
	tube(hose, 0.0025, "haunted_velvet_plum", bottle)
	MadeModel.add(bottle, THINGS, "ScentBulb", Vector3(0.062, 0.042, -0.018), Vector3.ZERO, 0.85)
	fuse(bottle)
	var cloud := mist(Vector3(0, 0.1, 0.05), Color(0.86, 0.8, 0.92, 0.3), 14, Vector3.ONE * 0.012, 0.14, 2.6, 0.14)
	cloud.one_shot = true
	cloud.explosiveness = 0.8
	cloud.direction = Vector3(0, 0.35, 1)
	handle("Spray the scent", Vector3(0.12, 0.13, 0.1), Vector3(0.015, 0.06, 0), func(_player: Player) -> void:
		sound(S + "spritz", Vector3(0, 0.1, 0), -8.0, 0.92)
		cloud.restart()
		say_next(LINES, _sprays)
		_sprays += 1)
