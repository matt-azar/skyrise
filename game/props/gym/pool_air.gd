extends Prop
## The air line. Open it and a curtain of bubbles rises across the deep end.

var _wheel: GymPoolWheel
var _gauge: GymPoolGauge


func _ready() -> void:
	_wheel = GymPoolWheel.add_to(self, Vector3(0, 1.15, 0.31), 0.1, GymClub.COBALT)
	_gauge = GymPoolGauge.add_to(self, Vector3(0, 1.5, 0.18), 0.085, "AIR", 0.05)
	handle("Turn the air valve", Vector3(0.34, 0.45, 0.35), Vector3(0, 1.17, 0.22), _on_used)
	_show()


func _show() -> void:
	_gauge.value = 0.7 if GymPool.of(self).settings.air else 0.05


func _on_used(_player: Player) -> void:
	var pool := GymPool.of(self)
	pool.put(&"air", not pool.settings.air)
	_wheel.turn(1.0 if pool.settings.air else -1.0)
	sound("gym_pool_valve", Vector3(0, 1.15, 0.2), -4.0)
	Captions.say(self, "The air is on. The bubbles rise across the deep end." if pool.settings.air else "The air is off.")
	_show()


func restore(_state: Dictionary) -> void:
	_show()


func capture() -> Dictionary:
	return {}
