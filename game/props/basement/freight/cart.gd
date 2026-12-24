class_name FreightCart
extends FreightVehicle
## Something with wheels to push: a canvas mail cart, or a hand truck. Space
## hops on and lets it roll. A mail cart carries what the player drops in it.

const WALK := 2.0
const RUN := 3.9
const HINT := "[W][S] Push    [A][D] or mouse  Turn    [Shift] Faster    [Space] Hop on    [Esc] Let go"

## Width, height and length.
@export var size := Vector3(0.7, 1.0, 1.05)
@export var carries := true

var _wheels: Array[Node3D] = []
var _casters: Array[Node3D] = []
var _beds: Array[FreightSpot] = []
var _roll_sound: AudioStreamPlayer3D
var _riding := false
var _hop := 0.0
var _heading := 0.0
var _turning := 0.0


func _ready() -> void:
	remember()
	Blocks.add_shape(self, "Solid", size, Vector3(0, size.y / 2.0, 0))
	var grip := Vector3(size.x + 0.1, 0.34, 0.24)
	_seat_driver("Push the cart" if carries else "Push the hand truck", HINT, grip, Vector3(0, size.y + 0.02, size.z / 2.0 + 0.04), 0.0, Vector3(0, 1.67, size.z / 2.0 + 0.52))
	var back := size.z / 2.0 + 0.45
	_spots = [Vector3(0, 0, back), Vector3(-size.x / 2.0 - 0.42, 0, 0.2), Vector3(size.x / 2.0 + 0.42, 0, 0.2), Vector3(0, 0, -back)]
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var caster := pivot(Vector3(x * (size.x / 2.0 - 0.08), 0.06, z * (size.z / 2.0 - 0.12)))
			var wheel := pivot(Vector3.ZERO, caster)
			cylinder(0.06, 0.03, Vector3.ZERO, "#1d1d1c r0.8", wheel).rotation.z = PI / 2.0
			box(Vector3(0.034, 0.02, 0.06), Vector3.ZERO, "#8a8d8f r0.4 m0.6", wheel)
			_wheels.append(wheel)
			_casters.append(caster)
	if carries:
		for i: int in 4:
			var bed := FreightSpot.add(self, Vector3(-0.15 + 0.3 * (i % 2), 0.45 + 0.1 * (i / 2), -0.28 + 0.36 * (i / 2)), Vector3(0.32, 0.5, 0.36), "Drop %s in the cart")
			_beds.append(bed)
	_roll_sound = loop("loop_freight_cart", Vector3(0, 0.1, 0), -12.0, 18.0)


func capture() -> Variant:
	return [super(), _beds.map(func(bed: FreightSpot) -> Dictionary: return bed.capture())]


func restore(state: Variant) -> void:
	super(state[0])
	for i: int in _beds.size():
		_beds[i].restore(state[1][i])


func beds() -> Array[FreightSpot]:
	return _beds


func _mounted() -> void:
	_riding = false
	_hop = 0.0
	for bed: FreightSpot in _beds:
		bed.hold.enabled = false
	# Take hold at whichever end has room.
	if not _has_room(global_transform) and _has_room(global_transform.rotated_local(Vector3.UP, PI)):
		rotate_y(PI)
	_heading = global_rotation.y


func _dismounted() -> void:
	_roll_sound.stop()
	for bed: FreightSpot in _beds:
		bed.hold.enabled = true


func _key(event: InputEvent) -> void:
	if event is InputEventKey and event.is_pressed() and not event.is_echo() and (event as InputEventKey).physical_keycode == KEY_SPACE:
		_riding = not _riding and speed > 1.2
		if _riding:
			speed = minf(speed + 0.9, 4.6)
			sound("freight_hop", Vector3(0, 0.3, 0), -6.0)


func _drive(delta: float, stick: Vector2) -> void:
	# The mouse turns the cart itself, so the eyes stay on it.
	var turn := _turn.x * 6.0 * delta
	_turn.x -= turn
	_heading += turn - stick.x * 1.7 * delta
	if _riding:
		speed = move_toward(speed, 0.0, 0.55 * delta)
		if absf(speed) < 0.3 or stick.y > 0.2:
			_riding = false
	else:
		var most := RUN if Input.is_action_pressed(&"sprint") else WALK
		speed = move_toward(speed, -stick.y * (most if stick.y < 0.0 else 1.2), (3.0 if absf(stick.y) > 0.1 else 2.2) * delta)
	_hop = move_toward(_hop, 0.24 if _riding else 0.0, delta * 1.6)
	var left := delta
	while left > 0.0001:
		var step := minf(left, 0.025)
		left -= step
		_roll(step)
	if absf(speed) > 0.1:
		if not _roll_sound.playing:
			_roll_sound.play()
		_roll_sound.pitch_scale = 0.7 + absf(speed) * 0.16
		_roll_sound.volume_db = -20.0 + minf(absf(speed) * 4.0, 10.0)
	else:
		_roll_sound.stop()
	for wheel: Node3D in _wheels:
		wheel.rotation.x -= speed * delta / 0.06
	for i: int in _casters.size():
		if i % 2 == 0: # The front ones swivel.
			_casters[i].rotation.y = lerp_angle(_casters[i].rotation.y, _turning * 1.2, 1.0 - exp(-8.0 * delta))


func _roll(step: float) -> void:
	# It turns about the hands, not its middle.
	var turn := clampf(angle_difference(global_rotation.y, _heading), -2.4 * step, 2.4 * step)
	_turning = turn / step
	var hands := global_transform * Vector3(0, 0, size.z / 2.0 + 0.3)
	var basis_now := global_basis.rotated(Vector3.UP, turn)
	var next := Transform3D(basis_now, hands - basis_now * Vector3(0, 0, size.z / 2.0 + 0.3) - basis_now.z * speed * step)
	if _has_room(next):
		global_transform = next
		return
	var straight := Transform3D(global_basis, global_position - global_basis.z * speed * step)
	if _has_room(straight):
		global_transform = straight
	elif absf(speed) > 0.01:
		if absf(speed) > 1.0:
			sound("freight_bump", Vector3(0, 0.3, -0.5), linear_to_db(absf(speed) / 5.0) - 6.0, 1.3)
			_turn.y += 0.03
		speed = 0.0
		_riding = false
	_heading = global_rotation.y


func _has_room(where: Transform3D) -> bool:
	return may_stand(where, Vector3(size.x, 0, size.z + 1.0), Vector3(0, 0, 0.4)) and _is_free(where, size - Vector3(0.02, 0.14, 0.02), Vector3(0, size.y / 2.0 + 0.06, 0)) \
			and _is_free(where, Vector3(0.5, 1.5, 0.45), Vector3(0, 0.95, size.z / 2.0 + 0.4))


func _lean() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0, _hop, -_hop * 0.8))
