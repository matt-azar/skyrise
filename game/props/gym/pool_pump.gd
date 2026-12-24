extends Prop
## A circulation pump. One is always enough. With both off, the water goes cloudy.

@export var on := true

var _hum: AudioStreamPlayer3D
var _gauge: GymPoolGauge
var _light: MeshInstance3D
var _shaft: Node3D


func _ready() -> void:
	remember()
	add_to_group(&"gym_pool_pumps")
	_gauge = GymPoolGauge.add_to(self, Vector3(0, 0.9, 0.5), 0.075, "FLOW", 0.0)
	_hum = loop("loop_gym_pool_pump", Vector3(0, 0.5, 0), -7.0, 13.0)
	box(Vector3(0.05, 0.02, 0.11), Vector3(0.06, 0.755, -0.2), "chrome")
	_light = ball(0.016, Vector3(-0.05, 0.755, -0.15), "#4a2a1a r0.3")
	_shaft = pivot(Vector3(0, 0.45, 0.13))
	for i: int in 3:
		box(Vector3(0.012, 0.075, 0.06), Vector3.ZERO, GymClub.ORANGE, _shaft).rotation.z = PI * i / 3.0
	handle("Switch the pump", Vector3(0.5, 0.75, 1.0), Vector3(0, 0.5, 0), _on_used)
	_show()


func _on_used(_player: Player) -> void:
	on = not on
	sound("gym_pool_thunk", Vector3(0, 0.7, -0.2), -3.0)
	_show()
	var any := get_tree().get_nodes_in_group(&"gym_pool_pumps").any(func(pump: Node) -> bool: return pump.get(&"on"))
	GymPool.of(self).put(&"pump", any)
	if not any:
		Captions.say(self, "Both pumps are off. The pool will turn cloudy.")


func _show() -> void:
	_gauge.value = 0.62 if on else 0.0
	_light.mesh.surface_set_material(0, Blocks.material("#5fe08a r0.3 g3" if on else "#4a2a1a r0.3"))
	set_process(on)
	if on:
		_hum.play(randf() * 4.0)
	else:
		_hum.stop()


func _process(delta: float) -> void:
	_shaft.rotation.z += delta * 23.0


func capture() -> Dictionary:
	return {"on": on}


func restore(state: Dictionary) -> void:
	on = state.get("on", on)
	_show()
