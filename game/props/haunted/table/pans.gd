extends Prop
## Copper pans on a rack. Knock one and the others talk about it.

const PANS: Array[Vector3] = [Vector3(-0.85, 0.16, 0.25), Vector3(-0.55, 0.13, 0.25), Vector3(-0.2, 0.11, 0.25), Vector3(0.15, 0.14, 0.25), Vector3(0.52, 0.1, 0.25), Vector3(0.82, 0.13, 0.25), Vector3(-0.72, 0.12, -0.25), Vector3(-0.35, 0.15, -0.25), Vector3(0.05, 0.1, -0.25), Vector3(0.4, 0.13, -0.25), Vector3(0.75, 0.16, -0.25)]

var _pans: Array[Node3D] = []
var _swing: Array[float] = []
var _time := 0.0


func _ready() -> void:
	for i: int in PANS.size():
		var radius := PANS[i].y
		var pan := pivot(Vector3(PANS[i].x, 0, PANS[i].z))
		HotelFood.bar(pan, [Vector3(0, 0.012, 0), Vector3(0, -0.03, 0.01), Vector3(0, -0.05, 0)], 0.003, "haunted_iron")
		HotelFood.bar(pan, [Vector3(0, -0.045, 0), Vector3(0, -0.24, 0)], 0.008, "haunted_iron")
		var bowl := HotelFood.turned(pan, [0.0, 0.0, radius * 0.9, 0.0, radius, 0.02, radius, 0.075, radius * 1.03, 0.08, radius * 0.97, 0.08, radius * 0.96, 0.02, 0.0, 0.006], Vector3(0, -0.24 - radius, -0.03), "#8c4a2a r0.32 m0.8", 22)
		bowl.rotation.x = PI / 2.0
		_pans.append(pan)
		_swing.append(0.0)
		handle("Knock on the pan", Vector3(radius * 2.0, 0.3 + radius, 0.12), Vector3(PANS[i].x, -0.2 - radius * 0.6, PANS[i].z), func(_by: Player) -> void: knock(i))
	HauntedSupper.hear(self, func(what: StringName, _about: Dictionary) -> void:
		if what == &"table_all_bells":
			knock(randi() % PANS.size()))
	set_process(false)


func knock(i: int) -> void:
	_hit(i, -8.0)
	var talk := create_tween()
	for k: int in 3:
		talk.tween_interval(0.35 + 0.2 * k)
		talk.tween_callback(func() -> void: _hit((i + 3 + k * 4) % PANS.size(), -15.0))


func _hit(i: int, volume_db: float) -> void:
	_swing[i] = 0.22
	set_process(true)
	sound("hotel_pan", _pans[i].position + Vector3.DOWN * 0.4, volume_db, 1.7 - PANS[i].y * 6.0)


func _process(delta: float) -> void:
	_time += delta
	var still := true
	for i: int in _pans.size():
		_swing[i] *= exp(-0.8 * delta)
		_pans[i].rotation.x = sin(_time * 5.5 + i) * _swing[i]
		still = still and _swing[i] < 0.003
	if still:
		set_process(false)
