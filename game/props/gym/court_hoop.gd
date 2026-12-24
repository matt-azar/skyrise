class_name GymHoop
extends Prop
## A basket hung from the edge of the track: glass board, sprung orange rim, white
## cord net, and a winch that lowers it. The origin is on the floor under the edge
## of the track, and it faces +Z, into the court.

signal scored(ball: GymBall)

const GROUP := &"gym_hoops"
const HEIGHTS: Array[float] = [3.05, 2.75, 2.45, 2.15]
const NAMES: Array[String] = ["10 feet", "9 feet", "8 feet", "7 feet"]
const BOARD_FACE := -0.375 ## Counted from the middle of the hoop, with +Z away from the board.
const BOARD_HALF := 0.915
const BOARD_LOW := -0.15
const BOARD_HIGH := 0.92
const BOARD_SPRING := 0.68
const BOARD_GRIP := 0.45
const RIM_SPRING := 0.52
const BAR := 0.009
const RING := GymShot.RIM + BAR
const NET := 0.43 ## How far the net hangs.
const ARM := 1.42 ## From the pivots on the track's edge to the back of the board.
const PIVOT := Vector2(3.93, 0.2) ## Height of the upper pivots, and how far out they stand.
const LEVEL := 3.42 ## The board hangs level with its pivots at this rim height.

## A name for the score and for saving: "north" or "south".
@export var end := "north"
## Where the winch stands, from the origin.
@export var winch := Vector3(2.6, 1.15, -1.66)

var notch := 0
var height := HEIGHTS[0]

var _head: Node3D # Its origin is the middle of the hoop.
var _rim: Node3D
var _arms: Array[Node3D] = []
var _handle_wheel: Node3D
var _cable: MeshInstance3D
var _use: Interactable
var _net: ShaderMaterial
var _tilt := 0.0
var _tilting := 0.0
var _shiver := 0.0
var _swing := Vector2.ZERO
var _swinging := Vector2.ZERO
var _flick := 0.0
var _flicking := 0.0
var _ball_in_net: GymBall
var _calm := 0.0
var _inverse := Basis.IDENTITY


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	add_to_group(&"gym_hoop_" + end)
	_inverse = global_basis.inverse()
	_build()
	_set_height(height)
	set_process(false)


func _build() -> void:
	_head = pivot(Vector3.ZERO)
	var glass := box(Vector3(BOARD_HALF * 2.0, BOARD_HIGH - BOARD_LOW, 0.012), Vector3(0, (BOARD_HIGH + BOARD_LOW) / 2.0, BOARD_FACE - 0.008), "#cfe0e6 r0.05 a0.22", _head)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var frame := MeshInstance3D.new()
	frame.mesh = GymCourtMeshes.hoop_board()
	frame.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_head.add_child(frame)
	_rim = pivot(Vector3(0, 0, BOARD_FACE), _head)
	var iron := MeshInstance3D.new()
	iron.mesh = GymCourtMeshes.hoop_rim()
	iron.position.z = -BOARD_FACE
	iron.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_rim.add_child(iron)
	var cords := MeshInstance3D.new()
	cords.mesh = GymCourtMeshes.net()
	cords.position.z = -BOARD_FACE
	cords.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	cords.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_net = ShaderMaterial.new()
	_net.shader = load("res://game/props/gym/court_net.gdshader") as Shader
	cords.material_override = _net
	_rim.add_child(cords)
	for side: float in [-1.0, 1.0]:
		for upper: float in [0.0, 1.0]:
			var arm := pivot(Vector3(side * 0.62, PIVOT.x - (1.0 - upper) * 0.62, PIVOT.y))
			var bar := MeshInstance3D.new()
			bar.mesh = GymCourtMeshes.arm(ARM)
			bar.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
			arm.add_child(bar)
			_arms.append(arm)
	# The winch on the wall and its cable, which runs up under the track.
	_handle_wheel = pivot(winch + Vector3(0, 0, 0.17))
	tube([Vector3.ZERO, Vector3(0, 0.17, 0.01), Vector3(0, 0.17, 0.1)], 0.011, "chrome", _handle_wheel)
	cylinder(0.021, 0.09, Vector3(0, 0.17, 0.12), "#e4572e r0.4", _handle_wheel).rotation.x = PI / 2.0
	_cable = box(Vector3(0.006, 1.0, 0.006), Vector3.ZERO, "#8d9296 r0.4 m0.8")
	_use = handle("", Vector3(0.34, 0.5, 0.3), winch + Vector3(0, 0.02, 0.14), _crank)


## The middle of the hoop, in the world.
func rim() -> Vector3:
	return _head.global_position


## A point counted from the middle of the hoop, +Z away from the board.
func near_side(point: Vector3) -> Vector3:
	return _inverse * (point - rim())


func in_world(spot: Vector3) -> Vector3:
	return rim() + global_basis * spot


func _set_height(new_height: float) -> void:
	height = new_height
	var drop := asin(clampf((LEVEL - height) / ARM, -0.95, 0.95))
	_head.position = Vector3(0, height, PIVOT.y + cos(drop) * ARM - BOARD_FACE + 0.03)
	for arm: Node3D in _arms:
		arm.rotation.x = drop
	var top := PIVOT.x - 0.05
	_cable.position = Vector3(winch.x, (winch.y + top) / 2.0, winch.z + 0.06)
	_cable.scale.y = top - winch.y
	_use.prompt = "Crank the basket %s to %s" % ["up" if notch == HEIGHTS.size() - 1 else "down", NAMES[(notch + 1) % HEIGHTS.size()]]


func _crank(_player: Player) -> void:
	set_notch((notch + 1) % HEIGHTS.size())
	sound("gym_court_crank", winch, -6.0)


func set_notch(new_notch: int) -> void:
	notch = new_notch
	_use.enabled = false
	var seconds := 1.4 * (1.0 if notch > 0 else 1.6)
	var turning := create_tween()
	turning.tween_method(_set_height, height, HEIGHTS[notch], seconds).set_trans(Tween.TRANS_SINE)
	turning.parallel().tween_property(_handle_wheel, "rotation:z", _handle_wheel.rotation.z + (TAU * 3 if notch > 0 else -TAU * 5), seconds)
	turning.tween_callback(func() -> void:
		_handle_wheel.rotation.z = 0.0
		_use.enabled = true)


## Moves a ball that is close by as the board, the rim and the net would. The rest
## of the world does the same in GymBall.
func meet(ball: GymBall, seconds: float) -> void:
	var at := near_side(ball.global_position)
	if at.length_squared() > 2.6:
		return
	_meet_box(ball, at, Vector3(-BOARD_HALF, BOARD_LOW, BOARD_FACE - 0.03), Vector3(BOARD_HALF, BOARD_HIGH, BOARD_FACE), true)
	_meet_box(ball, near_side(ball.global_position), Vector3(-0.05, -0.05, BOARD_FACE), Vector3(0.05, 0.0, -RING), false)
	at = near_side(ball.global_position)
	var across := Vector2(at.x, at.z)
	if across.length() > 0.0001:
		var edge := across.normalized() * RING
		var off := at - Vector3(edge.x, 0, edge.y)
		var gap := off.length() - BAR - GymBall.RADIUS
		if gap < 0.0:
			var normal := off.normalized()
			ball.global_position += global_basis * normal * -gap
			var into := ball.push(global_basis * normal, RIM_SPRING, 0.4)
			if into > 0.15:
				ball.touched = true
				ball.say("rim_soft" if into < 1.4 else "rim_%d" % (randi() % 3), into * 1.5)
				rattle(into, at)
	_meet_net(ball, seconds)


func _meet_box(ball: GymBall, at: Vector3, low: Vector3, high: Vector3, is_board: bool) -> void:
	var nearest := at.clamp(low, high)
	var off := at - nearest
	var gap := off.length()
	if gap >= GymBall.RADIUS or gap < 0.0001:
		return
	var normal := off / gap
	ball.global_position += global_basis * normal * (GymBall.RADIUS - gap)
	var into := ball.push(global_basis * normal, BOARD_SPRING if is_board else RIM_SPRING, BOARD_GRIP)
	if into > 0.2:
		ball.touched = true
		ball.say("board_%d" % (randi() % 2) if is_board else "rim_soft", into)
		rattle(into * 0.35, at)


## The net slows a ball, straightens its fall and drops it out below.
func _meet_net(ball: GymBall, seconds: float) -> void:
	var at := near_side(ball.global_position)
	var across := Vector2(at.x, at.z)
	var inside := across.length() < GymShot.RIM and at.y < 0.0 and at.y > -NET
	if not inside:
		if _ball_in_net == ball:
			_leave_net(ball, at)
		elif ball.velocity.length() > 0.5 and at.y < -0.08 and at.y > -NET - 0.05 and across.length() < GymShot.RIM + GymBall.RADIUS * 0.8:
			# Brushing it from outside only stirs it.
			_swinging += Vector2(ball.velocity.x, ball.velocity.z) * seconds * 9.0
			_stir()
		return
	if _ball_in_net != ball:
		if ball.velocity.y >= 0.0 or at.y < -NET * 0.6: # Up from below: the net holds it back.
			ball.velocity.y *= exp(-9.0 * seconds)
			_stir()
			return
		_ball_in_net = ball
		var into := -ball.velocity.y
		Sounds.play(self, "gym_court_net_%d" % (randi() % 3), _head.position + Vector3.DOWN * 0.2, -3.0 if not ball.touched else -8.0, clampf(0.86 + into * 0.035, 0.85, 1.15))
		if not ball.scored:
			ball.scored = true
			scored.emit(ball)
			if ball.court != null:
				ball.court.on_basket(self, ball)
	var pull := exp(-16.0 * seconds)
	var velocity := ball.velocity
	velocity.x *= pull
	velocity.z *= pull
	velocity.y = lerpf(minf(velocity.y, -1.6), -2.3, 1.0 - exp(-11.0 * seconds))
	ball.velocity = velocity
	ball.spin *= exp(-6.0 * seconds)
	var middle := global_basis * Vector3(at.x, 0, at.z)
	ball.global_position -= middle * (1.0 - exp(-9.0 * seconds))
	_net.set_shader_parameter(&"ball", at)
	_net.set_shader_parameter(&"bulge", 1.0)
	_stir()


func _leave_net(ball: GymBall, at: Vector3) -> void:
	_ball_in_net = null
	_net.set_shader_parameter(&"bulge", 0.0)
	_flicking = clampf(-ball.velocity.y * 1.9, 2.5, 7.0)
	_swinging += Vector2(at.x, at.z) * 8.0 + Vector2(randf_range(-0.5, 0.5), randf_range(-0.5, 0.5))
	_stir()


func rattle(into: float, at: Vector3) -> void:
	_tilting += clampf(into * 0.34 * clampf(at.z + 0.4, 0.1, 0.7), 0.0, 2.4)
	_shiver = minf(_shiver + into * 0.1, 1.0)
	_swinging += Vector2(at.x, at.z) * into * 0.6
	_stir()


func _stir() -> void:
	_calm = 0.0
	set_process(true)


func _process(delta: float) -> void:
	var step := minf(delta, 0.03)
	_tilting += (-_tilt * 900.0 - _tilting * 11.0) * step
	_tilt = clampf(_tilt + _tilting * step, -0.12, 0.2)
	_shiver *= exp(-5.0 * step)
	_rim.rotation.x = _tilt
	_head.rotation.x = sin(_calm * 70.0) * _shiver * 0.004
	_swinging += (-_swing * 60.0 - _swinging * 3.2) * step
	_swing += _swinging * step
	_flicking += (-_flick * 160.0 - _flicking * 7.0) * step
	_flick += _flicking * step
	_net.set_shader_parameter(&"swing", _swing.limit_length(0.3))
	_net.set_shader_parameter(&"flick", clampf(_flick, -0.12, 0.55))
	if _ball_in_net != null and (not is_instance_valid(_ball_in_net) or not _ball_in_net.is_awake()):
		_ball_in_net = null
		_net.set_shader_parameter(&"bulge", 0.0)
	_calm += delta
	if _calm > 2.6:
		_head.rotation.x = 0.0
		_rim.rotation.x = 0.0
		set_process(false)


func capture() -> Variant:
	return notch


func restore(state: Variant) -> void:
	notch = clampi(int(state), 0, HEIGHTS.size() - 1)
	_set_height(HEIGHTS[notch])
