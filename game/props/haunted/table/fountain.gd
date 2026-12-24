extends Prop
## A fountain that has been dry since 1911. Its valve gives water that runs the
## wrong way. Once Mrs. Tansy is at rest it runs as it should.

var running := false

var _water: CPUParticles3D
var _rings: Array[MeshInstance3D] = []
var _wheel: Node3D
var _babble: AudioStreamPlayer3D
var _handle: Interactable
var _left := 0.0


func _ready() -> void:
	_wheel = pivot(Vector3(0, 0.59, 1.03))
	_water = CPUParticles3D.new()
	_water.amount = 90
	_water.lifetime = 1.3
	var drop := SphereMesh.new()
	drop.radius = 0.008
	drop.height = 0.034
	drop.radial_segments = 6
	drop.rings = 3
	drop.material = Blocks.paint("#c8dcec r0.05 g0.35 a0.55")
	_water.mesh = drop
	_water.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_water.emission_ring_axis = Vector3.UP
	_water.emission_ring_height = 0.02
	_water.direction = Vector3.UP
	_water.spread = 6.0
	_water.position = Vector3.ZERO
	_water.emitting = false
	_water.visibility_range_end = 16.0
	add_child(_water)
	for spot: Array in [[0.94, 0.4], [0.5, 0.835], [0.27, 1.235]]:
		var pool := cylinder(spot[0], 0.004, Vector3(0, spot[1], 0), "#26343c r0.03 m0.3 a0.85")
		pool.hide()
		_rings.append(pool)
	_babble = loop("loop_hotel_fountain", Vector3(0, 0.9, 0), -14.0, 13.0)
	_handle = handle("Turn the valve", Vector3(0.24, 0.2, 0.22), Vector3(0, 0.58, 1.05), func(_by: Player) -> void: turn())
	handle("Drop in a penny", Vector3(0.9, 0.24, 0.9), Vector3(0, 0.78, 0), func(_by: Player) -> void:
		sound("aquarium_token", Vector3(0, 0.8, 0.3), -14.0)
		if running:
			sound("aquarium_plop", Vector3(0, 0.5, 0.3), -10.0)
			Captions.say(self, "It floats.")
			return
		Captions.say(self, "It rolls into the drain. You wait.")
		create_tween().tween_callback(func() -> void:
			sound("aquarium_well_splash", Vector3(0, 0.3, 0), -16.0)
			Captions.say(self, "A splash, sixty-six floors down.")).set_delay(4.0))
	HauntedSupper.when_restored(self, _heal)
	HauntedSupper.hear(self, func(what: StringName, _about: Dictionary) -> void:
		if what == &"table_done":
			_heal())


func turn() -> void:
	sound("greenhouse_valve", Vector3(0, 0.6, 1.0), -10.0)
	if _is_healed():
		_run(not running, false)
		return
	if running:
		return
	Captions.say(self, "It coughs. It remembers which way is up, and is wrong.")
	_run(true, true)
	_left = 25.0


func _is_healed() -> bool:
	var house := HauntedHouse.of(self)
	return house != null and house.is_rested("tansy")


func _heal() -> void:
	if _is_healed():
		_run(true, false)
		_left = 0.0


func _run(now: bool, upward: bool) -> void:
	running = now
	_water.emitting = now
	_water.emission_ring_radius = 0.9 if upward else 0.03
	_water.emission_ring_inner_radius = 0.45 if upward else 0.0
	_water.position.y = 0.42 if upward else 1.45
	_water.direction = Vector3.UP
	_water.spread = 3.0 if upward else 28.0
	_water.gravity = Vector3(0, 0.5, 0) if upward else Vector3(0, -5.0, 0)
	_water.initial_velocity_min = 0.35 if upward else 1.1
	_water.initial_velocity_max = 0.6 if upward else 1.7
	_water.lifetime = 2.4 if upward else 0.95
	for pool: MeshInstance3D in _rings:
		pool.visible = now
	if now:
		_babble.pitch_scale = 0.7 if upward else 1.0
		_babble.play()
	else:
		_babble.stop()


func _process(delta: float) -> void:
	if _left > 0.0:
		_left -= delta
		if _left <= 0.0:
			_run(false, true)
