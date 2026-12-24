extends Prop
## The bell on Anselme's stand. The whole house can hear that somebody rang.

var _dome: Node3D


func _ready() -> void:
	cylinder(0.05, 0.01, Vector3(0, 0.005, 0), "rest_wood_loose")
	_dome = pivot(Vector3(0, 0.012, 0))
	lathe([Vector2(0.044, 0), Vector2(0.043, 0.012), Vector2(0.035, 0.028), Vector2(0.02, 0.038), Vector2(0, 0.041)], Vector3.ZERO, "#b99a55 r0.28 m0.9", _dome)
	for i: int in 3: # A little lily to press.
		var petal := rounded(Vector3(0.007, 0.022, 0.004), 0.0018, Vector3((i - 1) * 0.005, 0.051, 0), "#b99a55 r0.28 m0.9", _dome)
		petal.rotation.z = -(i - 1) * 0.4
	handle("Ring the bell", Vector3(0.13, 0.12, 0.13), Vector3(0, 0.05, 0), func(_player: Player) -> void:
		sound("desk_bell", Vector3(0, 0.05, 0), -4.0, randf_range(0.99, 1.01))
		var tap := create_tween()
		tap.tween_property(_dome, "scale:y", 0.88, 0.04)
		tap.tween_property(_dome, "scale:y", 1.0, 0.12)
		var restaurant := Personne.of(self)
		if restaurant != null:
			restaurant.tell(&"bell", {"at": "foyer"}))
	Blocks.light_from_probes(self)
