extends Prop
## Five pots of paint and a brush for the horse.

const POTS: Array[Array] = [
	["Coral", "b5524a", Vector3(-0.26, 0, 0)], ["Sea green", "3f7f78", Vector3(-0.13, 0, 0.04)], ["Cream", "e2d2aa", Vector3(0, 0, 0)],
	["Navy", "2c3d5e", Vector3(0.13, 0, 0.04)], ["Gold", "c49a45", Vector3(0.26, 0, 0)],
]


func _ready() -> void:
	var art := BowlingAssembly.new()
	for pot: Array in POTS:
		var color := "#%s r0.25" % pot[1]
		var at: Vector3 = pot[2]
		art.cylinder(0.0465, 0.002, at + Vector3(0, 0.071, 0), color)
		art.box(Vector3(0.012, 0.05, 0.001), at + Vector3(0.02, 0.062, 0.051), color)
		art.box(Vector3(0.008, 0.032, 0.001), at + Vector3(0.0, 0.071, 0.0525), color)
		handle("Dip the brush: " + String(pot[0]).to_lower(), Vector3(0.115, 0.13, 0.115), at + Vector3(0, 0.055, 0), _dip.bind(pot)).name = String(pot[0])
	part(art.build(), Vector3.ZERO)
	PierStoryModels.fade(self, 13.0)


func _dip(player: Player, pot: Array) -> void:
	sound("pier_story_brush", pot[2], -14.0, 0.8)
	var held := Hands.carried(self)
	if held != null and held.id == &"pier_brush":
		held.data["color"] = pot[1]
		(held.get_node("Tip") as MeshInstance3D).material_override = Blocks.material("#%s r0.25" % pot[1])
		held.title = "Brush, %s" % String(pot[0]).to_lower()
		Hands.of(player).describe()
		return
	var brush := Held.new(&"pier_brush", "Brush, %s" % String(pot[0]).to_lower(), Vector3(0.04, 0.24, 0.03))
	brush.data["color"] = pot[1]
	var art := BowlingAssembly.new()
	art.lathe([Vector2(0.004, 0), Vector2(0.008, 0.03), Vector2(0.006, 0.09), Vector2(0.009, 0.14), Vector2(0.0, 0.14)], Vector3.ZERO, "#7d5a34 r0.6", Vector3.ZERO, 10)
	art.box(Vector3(0.032, 0.03, 0.012), Vector3(0, 0.152, 0), "#8c8d88 r0.4 m0.8")
	var body := MeshInstance3D.new()
	body.mesh = art.build()
	brush.add_child(body)
	var tip := MeshInstance3D.new()
	tip.name = "Tip"
	tip.mesh = Blocks.box_mesh(Vector3(0.03, 0.045, 0.01), "#%s r0.25" % pot[1])
	tip.position = Vector3(0, 0.187, 0)
	brush.add_child(tip)
	brush.pose = Transform3D(Basis(Vector3.RIGHT, -0.95) * Basis(Vector3.BACK, 0.35), Vector3(0.16, -0.2, -0.32))
	Hands.of(player).take(brush)
