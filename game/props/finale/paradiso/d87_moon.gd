class_name D87Moon
extends FinaleAct
## Letting go. Whoever steps off the last piece of the garden falls for a moment, slows, rests
## in the air before one of the faces, and rises past the ledge and through a cloud to the gallery
## round the opening. Later the edge above lets them down again as softly.
##
## While they are carried their way is worked out here, and nothing can be in it. They can always
## look around, and drift a little where they rest.

signal rested ## Before the face.

enum { WALKING, FALLING, SLOWING, RESTING, RISING, SINKING }

const AIR := preload("res://game/props/finale/paradiso/d87_air.gdshader")
const REST := Vector3(0, -15.0, 17.8)
const GALLERY := Vector3(0, 26.05, 35.4) ## Where they come to rest above, and on the ledge.
const LEDGE := Vector3(0.2, 0.3, 7.6)
const UP: Array[Vector3] = [Vector3(0.2, -8, 18.0), Vector3(0.4, 1, 16.6), Vector3(0.2, 10, 18.0), Vector3(0, 20, 20.5), Vector3(0, 27.0, 24.0), Vector3(0, 27.6, 30.0)]
const DOWN: Array[Vector3] = [Vector3(0, 23, 21.5), Vector3(0.5, 12, 18.5), Vector3(0.6, 4.4, 15.0), Vector3(0.4, 1.2, 10.6)]
const FALL := 11.0
const FALL_SECONDS := 1.45
const REST_SECONDS := 7.5
const FASTEST := 4.4
const DRIFT := 2.6
const CLOUD := 17.0

var state := WALKING

var _time := 0.0
var _speed := Vector3.ZERO
var _way: Curve3D
var _gone := 0.0
var _pace := 0.0
var _drift := Vector3.ZERO
var _again := false # Not the first time, so it goes quicker.
var _mask := 1
var _air := ShaderMaterial.new()
var _sheet: ColorRect
var _narrow := 0.0
var _beds: Array[AudioStreamPlayer] = []
var _loud := 1.0
var _bright := 0.0
var _sunk := 0.0


func focus() -> Vector3:
	match state:
		FALLING, SLOWING, RESTING:
			return to_global(REST + Vector3(0, 4, 8))
		RISING, SINKING:
			return to_global(_way.get_point_position(_way.point_count - 1))
	var at := player_at()
	if at.y > 20.0:
		return to_global(GALLERY)
	return to_global(D87Scene.TIP + Vector3.UP * 0.7 if at.z < 10.0 else Vector3(1.0, 1.6, 17.0))


func _build() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 0
	var sheet := ColorRect.new()
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_air.shader = AIR
	sheet.material = _air
	layer.add_child(sheet)
	add_child(layer)
	_sheet = sheet
	for bed: Array in [["loop_finale_paradiso", -15.0], ["loop_d87_pearl", -17.0]]:
		var speaker := AudioStreamPlayer.new()
		speaker.stream = Sounds.stream(bed[0])
		speaker.volume_db = bed[1]
		speaker.set_meta(&"usual", bed[1])
		add_child(speaker)
		speaker.play()
		_beds.append(speaker)


func _show_done() -> void:
	_again = true


func _exit_tree() -> void:
	_let_go()


func _process(delta: float) -> void:
	var eye := get_viewport().get_camera_3d()
	if eye == null:
		return
	var y := to_local(eye.global_position).y
	_narrow = move_toward(_narrow, 1.0 if state == FALLING else 0.0, delta * (0.85 if state == FALLING else 0.5))
	_air.set_shader_parameter(&"narrow", smoothstep(0.0, 1.0, _narrow) * 0.86)
	var white := smoothstep(6.0, 1.6, absf(y - CLOUD)) * 0.9
	_air.set_shader_parameter(&"white", white)
	_sheet.visible = _narrow > 0.0 or white > 0.0 # It covers the whole screen, and most of the time does nothing.
	_loud = move_toward(_loud, 0.0 if state == FALLING or state == SLOWING else 1.0, delta * (1.6 if state == FALLING else 0.25))
	for bed: AudioStreamPlayer in _beds:
		bed.volume_db = float(bed.get_meta(&"usual")) + linear_to_db(maxf(_loud, 0.004))
	# The one before whom they rest: she grows clear, and then goes "as through deep water something heavy".
	var scene := D87Scene.of(self)
	if scene == null or scene.speaker_face == null:
		return
	_bright = move_toward(_bright, 1.0 if state == RESTING else 0.0, delta * 0.4)
	_sunk = move_toward(_sunk, 1.0 if state == RISING else 0.0, delta * (0.2 if state == RISING else 0.06))
	scene.speaker_face.set_shader_parameter(&"bright", smoothstep(0.0, 1.0, _bright) * 0.4 + 0.07)
	scene.speaker_face.set_shader_parameter(&"sunk", _sunk)


func _physics_process(delta: float) -> void:
	var them := player()
	if them == null or not is_inside_tree():
		return
	if Finale.of(self).crossing:
		if state != WALKING:
			_let_go()
		return
	var at := player_at()
	if state == WALKING:
		if _has_stepped_off(them, at):
			if at.y > 20.0:
				_carry(SINKING, DOWN, LEDGE)
			else:
				_begin()
		return
	_time += delta
	match state:
		FALLING:
			var out := Vector3(at.x, 0, at.z - 3.0).normalized() * 1.5
			_speed = Vector3(lerpf(_speed.x, out.x, 2.0 * delta), _speed.y - FALL * delta, lerpf(_speed.z, out.z, 2.0 * delta))
			if _time > FALL_SECONDS * (0.7 if _again else 1.0) or at.y < -13.0:
				_enter(SLOWING)
		SLOWING:
			_float_to(REST, at, delta, smoothstep(0.0, 0.9, _time))
			if _time > 1.5 and at.distance_to(REST) < 1.6 and _speed.length() < 1.2:
				_enter(RESTING)
				rested.emit()
		RESTING:
			var input := Input.get_vector(&"left", &"right", &"forward", &"back")
			_drift += Vector3(input.x, 0, input.y).rotated(Vector3.UP, them.yaw) * 1.3 * delta
			_drift = _drift.limit_length(DRIFT)
			_float_to(REST + _drift + Vector3(0, sin(_time * 0.9) * 0.12, 0), at, delta, 0.6)
			if _time > REST_SECONDS * (0.5 if _again else 1.0):
				_carry(RISING, UP, GALLERY)
				Sounds.play(them, "d87_rise", Vector3.UP, -7.0)
		RISING, SINKING:
			var left := _way.get_baked_length() - _gone
			var quick := FASTEST * (1.3 if _again else 1.0)
			_pace = minf(move_toward(_pace, quick, delta * (0.75 if state == RISING else 1.2)), sqrt(1.1 * maxf(left, 0.0)) + 0.35)
			_gone += _pace * delta
			_speed = (_way.sample_baked(_gone, true) - at) / maxf(delta, 0.001)
			_speed = _speed.limit_length(quick * 1.6)
			if left < 0.05 and at.distance_to(_way.get_point_position(_way.point_count - 1)) < 0.25:
				_arrive()
				return
	them.velocity = global_basis * _speed


func _has_stepped_off(them: Player, at: Vector3) -> bool:
	if them.is_on_floor() and at.y > -1.6 or them.station != null or them.frozen:
		return false
	if absf(at.x) < 2.2 and absf(at.z) < 1.7: # The elevator.
		return false
	if at.y < -1.0 or (at.y > 20.0 and at.y < 25.4):
		return true
	var query := PhysicsRayQueryParameters3D.create(them.global_position + Vector3.UP * 0.4, them.global_position + Vector3.DOWN * 2.4, 1, [them.get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _begin() -> void:
	_hold()
	_drift = Vector3.ZERO
	_enter(FALLING)
	Sounds.play(player(), "d87_breath", Vector3.UP, -6.0)


func _enter(next: int) -> void:
	state = next
	_time = 0.0


## Takes the player's own weight and will to walk, but not their eyes.
func _hold() -> void:
	var them := player()
	if state == WALKING:
		_mask = them.collision_mask
		_speed = global_basis.inverse() * them.velocity
	them.stand()
	them.frozen = true
	them.gravity = 0.0
	them.grip = 0.0
	them.air_grip = 0.0
	them.collision_mask = 0


func _let_go() -> void:
	if state == WALKING:
		return
	state = WALKING
	var them := get_tree().get_first_node_in_group(&"player") as Player
	if them == null:
		return
	them.frozen = false
	them.gravity = Player.GRAVITY
	them.grip = Player.ACCELERATION
	them.air_grip = Player.ACCELERATION
	them.collision_mask = _mask
	them.velocity = Vector3.ZERO


func _carry(how: int, through: Array[Vector3], to: Vector3) -> void:
	_hold()
	var from := player_at()
	_way = Curve3D.new()
	var points: Array[Vector3] = [from]
	points.append_array(through)
	points.append(to)
	for i: int in points.size():
		var along := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) / 6.0
		_way.add_point(points[i], -along, along)
	_gone = 0.0
	_pace = 0.0
	_enter(how)


func _arrive() -> void:
	var above := state == RISING
	_let_go()
	Sounds.play(player(), "d87_rest", Vector3.UP, -12.0)
	if above and not is_done():
		_again = true
		finish()


## Like something in water: it is drawn to a place and overshoots a little.
func _float_to(place: Vector3, at: Vector3, delta: float, strength: float) -> void:
	var pull := 1.5 * strength
	_speed += ((place - at) * pull * pull - _speed * 2.0 * pull * 0.92) * delta
	var level_ := Vector3(_speed.x, 0, _speed.z).limit_length(6.0)
	_speed = Vector3(level_.x, _speed.y, level_.z)
