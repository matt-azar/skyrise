extends Prop
## The watch that stopped at four o'clock, when he put his hand on the Article.

var _watch: Node3D
var _winds := 0


func _ready() -> void:
	_watch = pivot(Vector3(0, 0.075, 0.0))
	_watch.rotation.x = deg_to_rad(-28.0)
	var model := (load("res://art/models/vintage_pocket_watch/vintage_pocket_watch.gltf") as PackedScene).instantiate() as Node3D
	model.scale = Vector3.ONE * 1.7
	_watch.add_child(model)
	model.find_child("*hour_hand*").set("rotation", Vector3(0, 0, _turned(model, "hour_hand", 4.0 / 12.0)))
	model.find_child("*minute_hand*").set("rotation", Vector3(0, 0, _turned(model, "minute_hand", 0.0)))
	var art := BowlingAssembly.new()
	art.tube([Vector3(-0.03, 0.02, -0.01), Vector3(-0.03, 0.035, 0.03), Vector3(-0.03, 0.05, 0.036)], 0.0025, "#b08d4a r0.3 m0.85", 6)
	art.tube([Vector3(0.03, 0.02, -0.01), Vector3(0.03, 0.035, 0.03), Vector3(0.03, 0.05, 0.036)], 0.0025, "#b08d4a r0.3 m0.85", 6)
	art.tube([Vector3(0, 0.02, -0.03), Vector3(0, 0.1, -0.05)], 0.003, "#b08d4a r0.3 m0.85", 6)
	part(art.build(), Vector3.ZERO)
	handle("Wind the watch", Vector3(0.14, 0.17, 0.12), Vector3(0, 0.08, 0), func(_player: Player) -> void:
		_winds += 1
		sound("lab_files_wind", Vector3(0, 0.1, 0), -14.0, 1.7)
		var tween := create_tween()
		for i: int in 4:
			tween.tween_property(_watch, "rotation:z", 0.05 if i % 2 else -0.05, 0.08)
		tween.tween_property(_watch, "rotation:z", 0.0, 0.1)
		Captions.say(self, "It will not go. It says four o'clock." if _winds < 4 else "Four o'clock. It has made up its mind.")).name = "Watch"


## How far to turn a hand that was modeled pointing somewhere else. `part` is the share of a round.
func _turned(model: Node3D, hand: String, part_of_turn: float) -> float:
	var mesh := (model.find_child("*%s*" % hand) as MeshInstance3D).mesh.get_aabb()
	var far := mesh.position + mesh.size * Vector3(1.0 if absf(mesh.end.x) > absf(mesh.position.x) else 0.0, 1.0 if absf(mesh.end.y) > absf(mesh.position.y) else 0.0, 0)
	var now := atan2(far.x, far.y)
	return now - TAU * part_of_turn
