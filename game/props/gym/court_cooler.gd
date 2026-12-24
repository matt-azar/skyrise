extends Prop
## A bottled water cooler with a tube of paper cones, which cannot be set down.

var _busy := false


func _ready() -> void:
	handle("Take a cone of water", Vector3(0.34, 0.5, 0.2), Vector3(0, 0.86, 0.2), _pour)


static func _cone(water: bool) -> Node3D:
	var made := Node3D.new()
	var paper := MeshInstance3D.new()
	paper.mesh = Shapes.lathe(PackedVector2Array([Vector2(0.001, 0), Vector2(0.034, 0.09), Vector2(0.0325, 0.09), Vector2(0.001, 0.006)]), Blocks.material("#f4f1e8 r0.9"), 16)
	made.add_child(paper)
	if water:
		var top := MeshInstance3D.new()
		top.name = "Water"
		top.mesh = Blocks.cylinder_mesh(Vector3(0.054, 0.002, 0.054), "#b9d3dc r0.05 a0.6")
		top.position.y = 0.075
		made.add_child(top)
	return made


func _pour(player: Player) -> void:
	if _busy:
		return
	_busy = true
	sound("gym_court_cone", Vector3(-0.2, 0.95, 0.1), -9.0)
	sound("gym_court_glug", Vector3(0, 1.2, 0), -5.0)
	await get_tree().create_timer(0.9).timeout
	_busy = false
	var held := Held.new(&"paper_cone", "Paper cone", Vector3(0.07, 0.09, 0.07))
	held.verb = "Drink"
	held.pose.origin = Vector3(0.2, -0.27, -0.42)
	var cone := _cone(true)
	held.add_child(cone)
	held.on_use = func(by: Player) -> void:
		var water := cone.get_node_or_null(^"Water") as Node3D
		if water != null:
			Sounds.play(by.camera, "slurp", Vector3(0, -0.1, -0.2), -10.0)
			water.free()
			held.verb = "Crumple"
			Hands.of(by).describe()
		else:
			Sounds.play(by.camera, "paper_crumple", Vector3(0, -0.2, -0.3), -10.0, 1.2)
			Hands.of(by).discard()
	Hands.of(player).take(held)
