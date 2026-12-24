extends Prop
## The exhaust fan at the end of the lower deck, facing +Z, 3.4 m across. It turns
## slowly while there is power, and the light behind it goes round the walls.

var _rotor: Node3D
var _speed := 0.0
var _hum: AudioStreamPlayer3D
var _light: SpotLight3D


func _ready() -> void:
	lathe([Vector2(1.95, -0.3), Vector2(1.95, 0.35), Vector2(1.72, 0.35), Vector2(1.68, 0.1), Vector2(1.68, -0.3)], Vector3(0, 2.1, 0), "#5b5f5c r0.6 m0.4").rotation.x = PI / 2.0
	_rotor = pivot(Vector3(0, 2.1, 0))
	cylinder(0.32, 0.4, Vector3.ZERO, "#3b3f3d r0.6 m0.4", _rotor).rotation.x = PI / 2.0
	for i: int in 6:
		var blade := pivot(Vector3.ZERO, _rotor)
		blade.rotation.z = TAU * i / 6.0
		var leaf := rounded(Vector3(0.62, 1.32, 0.05), 0.02, Vector3(0, 0.96, 0), "#6d726e r0.5 m0.5", blade)
		leaf.rotation.y = 0.55
	for i: int in 5: # A guard.
		lathe([Vector2(0.35 * (i + 1) - 0.008, 0.0), Vector2(0.35 * (i + 1), 0.01), Vector2(0.35 * (i + 1) + 0.008, 0.0)], Vector3(0, 2.1, 0.42), "#2a2c2b r0.6 m0.5").rotation.x = PI / 2.0
	for i: int in 4:
		var bar := box(Vector3(3.6, 0.03, 0.02), Vector3(0, 2.1, 0.42), "#2a2c2b r0.6 m0.5")
		bar.rotation.z = PI * i / 4.0
	box(Vector3(3.2, 3.2, 0.02), Vector3(0, 2.1, -1.2), "#a9c4c0 r0.8 g0.8")
	_light = SpotLight3D.new()
	_light.position = Vector3(0, 2.1, -1.1)
	_light.rotation.y = PI
	_light.spot_angle = 52.0
	_light.spot_range = 15.0
	_light.light_energy = 7.0
	_light.light_color = Color("c9e6e0")
	_light.shadow_enabled = true
	_light.light_bake_mode = Light3D.BAKE_DISABLED
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 24.0
	_light.distance_fade_length = 5.0
	add_child(_light)
	_hum = loop("loop_garage_fan", Vector3(0, 2.1, 0), 2.0, 34.0)
	Blocks.add_shape(self, "Guard", Vector3(4.0, 4.2, 0.4), Vector3(0, 2.1, 0.2))
	Blocks.light_from_probes(self)
	var basement := Basement.of(self)
	basement.power_changed.connect(_on_power)
	_on_power(basement.power())
	_speed = 1.1 if basement.power() else 0.0


func _on_power(on: bool) -> void:
	_light.visible = on
	_hum.playing = on


func _process(delta: float) -> void:
	_speed = move_toward(_speed, 1.1 if _hum.playing else 0.0, delta * 0.25)
	if _speed <= 0.0:
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and player.global_position.distance_squared_to(global_position) < 1600.0:
		_rotor.rotation.z += _speed * delta
