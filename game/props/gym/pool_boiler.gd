extends Prop
## Heats the pool. Above 84 degrees the water steams.

const HEATS: Array[float] = [78.0, 82.0, 90.0, 97.0]
const SAID: Array[String] = ["The water is set to 78 degrees.", "The water is set to 82 degrees.", "The water is set to 90 degrees.", "The water is set to 97 degrees."]

var _knob: Node3D
var _gauge: GymPoolGauge
var _fire: MeshInstance3D
var _roar: AudioStreamPlayer3D
var _glow: OmniLight3D


func _ready() -> void:
	cylinder(0.105, 0.012, Vector3(-0.55, 0.72, 0.492), "#241004 r0.4").rotation.x = PI / 2.0
	_fire = cylinder(0.095, 0.004, Vector3(-0.55, 0.72, 0.5), "#ff9a3c r0.4 g3")
	_fire.rotation.x = PI / 2.0
	_glow = lamp(Vector3(-0.55, 0.72, 0.75), Color(1.0, 0.55, 0.2), 0.5, 2.0)
	_gauge = GymPoolGauge.add_to(self, Vector3(0.27, 0.8, 0.505), 0.115, "°F", 0.4)
	words("WATER", 0.035, Vector3(0.58, 0.94, 0.4965), Color("1c2b4a"), "round")
	_knob = pivot(Vector3(0.58, 0.79, 0.5))
	cylinder(0.05, 0.03, Vector3(0, 0, 0.012), GymClub.INK, _knob).rotation.x = PI / 2.0
	box(Vector3(0.012, 0.045, 0.006), Vector3(0, 0.022, 0.03), GymClub.ORANGE, _knob)
	for i: int in 4:
		var angle := _knob_angle(i)
		words(str(roundi(HEATS[i])), 0.028, Vector3(0.58 - sin(angle) * 0.085, 0.79 + cos(angle) * 0.085, 0.4965), Color("1c2b4a"), "bold")
	_roar = loop("loop_gym_pool_boiler", Vector3(-0.5, 0.7, 0.3), -8.0, 9.0)
	handle("Turn the heat", Vector3(0.62, 0.42, 0.2), Vector3(0.42, 0.8, 0.52), _on_used)
	GymPool.hear(self, _show.unbind(1))
	_show()


func _knob_angle(i: int) -> float:
	return lerpf(1.2, -1.2, i / 3.0)


func _step() -> int:
	return maxi(HEATS.find(float(GymPool.of(self).settings.heat)), 0)


func _on_used(_player: Player) -> void:
	var next := (_step() + 1) % 4
	sound("gym_pool_click", Vector3(0.58, 0.79, 0.5), -5.0)
	GymPool.of(self).put(&"heat", HEATS[next])
	Captions.say(self, SAID[next])


func _show() -> void:
	var step := _step()
	create_tween().tween_property(_knob, ^"rotation:z", _knob_angle(step), 0.2)
	_gauge.value = 0.2 + step * 0.22
	_fire.scale = Vector3.ONE * (0.4 + step * 0.2)
	_glow.light_energy = 0.15 + step * 0.35
	_roar.volume_db = -15.0 + step * 4.0
	if not _roar.playing:
		_roar.play(randf() * 5.0)
