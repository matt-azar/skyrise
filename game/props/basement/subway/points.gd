extends Prop
## The moving rails of the crossover. Lever 2 in the tower throws them.

const STEEL := "#8a837a r0.3 m0.9"

var _blades: Array[Node3D] = []


func _ready() -> void:
	for end: float in [-1.0, 1.0]:
		for z: float in [-0.68, 0.68]:
			var blade := pivot(Vector3(end * 6.0, 0.2, end * -1.75 + z))
			box(Vector3(2.6, 0.08, 0.05), Vector3(-end * 1.3, 0, 0), STEEL, blade)
			blade.rotation.y = 0.0
			_blades.append(blade)
		box(Vector3(0.05, 0.03, 1.9), Vector3(end * 5.6, 0.14, end * -1.75), "#33191a r0.5 m0.2")
	FloorManager.when_complete(func() -> void:
		if SubwaySignals.current != null:
			SubwaySignals.current.changed.connect(func(lever: int) -> void:
				if lever == 1:
					sound("subway_points", Vector3(0, 0.3, 0), 2.0)
					_turn(false))
			_turn(true))


func _turn(at_once: bool) -> void:
	var over := SubwaySignals.current.pulled[1]
	for i: int in _blades.size():
		var angle := -0.045 if over else 0.0
		if at_once:
			_blades[i].rotation.y = angle
		else:
			create_tween().tween_property(_blades[i], ^"rotation:y", angle, 0.35)
