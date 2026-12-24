extends Prop
## What the night has further off: crickets that stop when somebody comes near,
## tires on a wet road, a truck that idles always on the other side of the
## building, and headlights that never get here.

const CRICKETS: Array[Vector3] = [Vector3(-18.5, 0.2, 9.0), Vector3(-13.0, 0.2, -13.0), Vector3(-19.0, 0.2, -8.0), Vector3(17.5, 0.2, 8.8), Vector3(6.0, 0.2, 14.4), Vector3(-7.0, 0.2, 14.4)]
const SHY := 4.2 # They hear steps from here.
const CALM := 3.5 # Seconds of quiet before they start again.
const FRONT := Vector3(6.0, 1.0, -14.0) # Where the truck is while the player is out front.
const BACK := Vector3(-3.0, 1.0, 14.6)

var _crickets: Array[AudioStreamPlayer3D] = []
var _calm: Array[float] = []
var _truck: AudioStreamPlayer3D
var _beams: Node3D
var _discs: Array[MeshInstance3D] = []
var _next := 14.0
var _pass := -1.0
var _side := 1.0


func _ready() -> void:
	for i: int in CRICKETS.size():
		var speaker := loop("loop_reststop_crickets", CRICKETS[i], -17.0, 16.0)
		speaker.pitch_scale = 0.94 + 0.025 * i
		_crickets.append(speaker)
		_calm.append(CALM)
		speaker.play(i * 1.7)
	_truck = loop("loop_reststop_truck", FRONT, -16.0, 40.0)
	_truck.unit_size = 8.0
	_truck.play()
	_beams = pivot(Vector3.ZERO)
	for x: float in [-0.7, 0.7]:
		_discs.append(RestStop.add_halo(_beams, Vector3(0, 0, x), 1.0, Color(0.95, 0.9, 0.75, 1.0)))
	_beams.hide()


## True while a cricket sings.
func is_singing(which: int) -> bool:
	return _calm[which] >= CALM


func truck_at() -> Vector3:
	return _truck.position


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var at := to_local(player.global_position)
	for i: int in _crickets.size():
		var near := at.distance_to(CRICKETS[i]) < SHY
		if near and Vector2(player.velocity.x, player.velocity.z).length() > 0.4:
			_calm[i] = 0.0
		else:
			_calm[i] = minf(_calm[i] + delta, CALM)
		_crickets[i].volume_db = move_toward(_crickets[i].volume_db, -17.0 if is_singing(i) else -70.0, delta * (18.0 if is_singing(i) else 260.0))
	# Always the far side of the building, and quieter the closer anybody gets.
	var wanted := BACK if at.z < -5.0 else FRONT
	if wanted != _truck.position:
		_truck.volume_db -= delta * 12.0
		if _truck.volume_db < -44.0:
			_truck.position = wanted
	else:
		_truck.volume_db = move_toward(_truck.volume_db, -13.0 - 14.0 * clampf(1.0 - at.distance_to(wanted) / 16.0, 0.0, 1.0), delta * 5.0)
	_headlights(delta)


## Sends a car down the road now.
func send() -> void:
	_next = 0.0


func _headlights(delta: float) -> void:
	if _pass < 0.0:
		_next -= delta
		if _next > 0.0:
			return
		_pass = 0.0
		_side = 1.0 if randf() < 0.5 else -1.0
		sound("reststop_pass", Vector3(_side * 19.0, 1.0, 13.0), -10.0, randf_range(0.92, 1.05))
	_pass += delta / 17.0
	if _pass >= 1.0:
		_pass = -1.0
		_next = randf_range(35.0, 90.0)
		_beams.hide()
		return
	# They come on, grow, and are gone, as a car over the top of a rise.
	var near := sin(_pass * PI)
	var strength := smoothstep(0.0, 0.35, _pass) * smoothstep(1.0, 0.72, _pass) * (1.0 - RestStop.of(self).lost)
	_beams.show()
	_beams.position = Vector3(_side * 19.7, 0.8 + near * 0.1, 11.2 if _side > 0.0 else 13.2)
	for i: int in 2:
		_discs[i].position.z = (i - 0.5) * lerpf(0.16, 0.62, near)
		_discs[i].scale = Vector3.ONE * lerpf(0.25, 1.9, near * near)
		_discs[i].set_instance_shader_parameter(&"tint", Color(0.95, 0.88, 0.7, strength * 0.85))
