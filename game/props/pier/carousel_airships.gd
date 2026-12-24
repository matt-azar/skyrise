class_name PierCarouselAirships
extends PierCarouselTurner
## The Captive Airships, 1904: six on cables under an iron crown. The origin is in the middle
## of the well at the height of level 37's floor, and people board from +Z.

const ARM := 2.25
const TIPS := 7.3 # Height of the arms' tips.
const HOOK := 2.36 # From a gondola's floor up to its cable.
const LOWEST := -1.0
const HIGHEST := 2.9
const FARTHEST := 1.42 # How far out from its arm a ship may swing.
const NAMES: Array[String] = ["COLUMBINE", "SIROCCO", "PERIWINKLE", "ALBATROSS", "ZEPHYRINE", "HALCYON"]
const TINTS: Array[Color] = [Color("a5493c"), Color("4b7f79"), Color("c9a05a"), Color("35495e"), Color("b5735a"), Color("6d8574")]

var seat: PierSeat
var riding := 0 # Which ship.
var steer := 0.0 # How far the rider holds theirs above or below its course.

var _crown: Node3D
var _tips: Array[Node3D] = []
var _ships: Array[Node3D] = []
var _heights: Array[float] = []
var _cables: MultiMesh
var _blades: MultiMesh
var _spin := 0.0
var _bridge: Node3D
var _lever: Node3D
var _lever_handle: Interactable
var _air: AudioStreamPlayer3D
var _hum: AudioStreamPlayer3D
var _ridden := 0.0
var _creak_in := 3.0


func _ready() -> void:
	process_priority = -2
	top = 0.72
	gain = 0.075
	brake = 0.065
	step = TAU / 6.0
	first = PI / 6.0 # One of them waits at the bridge, which is at 270 degrees.
	angle = first
	var parts := model("airships")
	var up := pivot(Vector3(0, TIPS, 0))
	painted(parts["mast"], up)
	_crown = pivot(Vector3.ZERO, up)
	painted(parts["crown"], _crown)
	_cables = many(parts["cables"], 6, self)
	_blades = many(parts["propeller"], 12, self)
	for i: int in 6:
		var arm := pivot(Vector3.ZERO, _crown)
		arm.rotation.y = TAU / 6.0 * i
		var tip := pivot(Vector3(ARM, 0, 0), arm)
		var ship := pivot(Vector3.ZERO, tip)
		var hull := painted(parts["ship"], ship)
		hull.set_instance_shader_parameter(&"tint", TINTS[i])
		var plate := words(NAMES[i], 0.1, Vector3(0.352, 0.4, -0.22), Color("e6d3a0"), "sign", ship)
		plate.rotation.y = PI / 2.0
		plate.visibility_range_end = 16.0
		_tips.append(tip)
		_ships.append(ship)
		_heights.append(0.0)
	_build_station()
	_air = loop("loop_pier_carousel_airship", Vector3.ZERO, -30.0, 20.0)
	_hum = loop("loop_pier_motor", Vector3(0, TIPS + 1.3, 0), -12.0, 16.0)
	seat = PierSeat.add(self, "Board an airship", "W / S: climb or dive   Space: horn   Esc: get off", Vector3(1.3, 1.1, 0.3), Vector3(0, 0.65, 4.68), _ships[0], Vector3.ZERO)
	seat.began.connect(_boarded)
	seat.finished.connect(_got_off)
	seat.pressed.connect(_pressed)
	_pose(0.0)


func _build_station() -> void:
	# A gangplank that folds up against the railing.
	_bridge = pivot(Vector3(0, 0.0, 4.56))
	for i: int in 9:
		box(Vector3(0.84, 0.026, 0.135), Vector3(0, -0.02, -0.09 - i * 0.145), "#7d7264 r0.9" if i != 5 else "#a08a5e r0.9", _bridge)
	for x: float in [-0.36, 0.36]:
		box(Vector3(0.05, 0.05, 1.3), Vector3(x, -0.058, -0.66), "#4b7f79 r0.75", _bridge)
	for x: float in [-0.44, 0.44]:
		tube([Vector3(x, 0, -0.02), Vector3(x, 0, -1.28)], 0.012, "#a8874a r0.6 m0.55", _bridge)
	_lever = pivot(Vector3(1.55, 0.92, 4.8))
	tube([Vector3.ZERO, Vector3(0, 0.36, 0)], 0.014, "#57534c r0.5 m0.7", _lever)
	ball(0.034, Vector3(0, 0.38, 0), "#8f2f2a r0.45", _lever)
	_lever.rotation.z = 0.45
	_lever_handle = handle("Send them up", Vector3(0.45, 0.7, 0.3), Vector3(1.55, 1.05, 4.84), _pull)


func _pull(_player: Player) -> void:
	if parked or left <= 0.0:
		set_off()
	else:
		wind_down()
		sound("pier_carousel_lever", _lever.position, -4.0)


func _departed() -> void:
	_lever_handle.prompt = "Bring them down"
	sound("pier_bell", Vector3(1.2, 1.6, 4.8), -6.0)
	sound("pier_rusty_start", Vector3(0, TIPS + 1.3, 0), -4.0)
	sound("pier_carousel_lever", _lever.position, -3.0)
	var folding := create_tween().set_parallel()
	folding.tween_property(_bridge, ^"rotation:x", PI / 2.0 - 0.03, 1.4).set_trans(Tween.TRANS_SINE)
	folding.tween_property(_lever, ^"rotation:z", -0.45, 0.35)
	_air.play()
	_hum.play()


func _arrived() -> void:
	_lever_handle.prompt = "Send them up"
	sound("pier_creak_0", Vector3(0, 1.0, 4.4), -5.0)
	var folding := create_tween().set_parallel()
	folding.tween_property(_bridge, ^"rotation:x", 0.0, 1.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	folding.tween_property(_lever, ^"rotation:z", 0.45, 0.35)
	_air.stop()
	_hum.stop()
	if seat.in_use():
		seat.leave()


func _process(delta: float) -> void:
	super(delta)
	if parked:
		return
	_air.volume_db = lerpf(-32.0, -10.0, sqrt(power()))
	_air.pitch_scale = lerpf(0.6, 1.0, power())
	_air.position = _ships[riding].global_position - global_position
	_hum.pitch_scale = lerpf(0.6, 1.0, power())
	_creak_in -= delta
	if _creak_in < 0.0:
		_creak_in = randf_range(2.0, 6.0)
		sound("pier_creak_%d" % randi_range(0, 2), Vector3(0, TIPS, 0), randf_range(-10, -4), randf_range(0.7, 1.0))
	if seat.in_use():
		_ridden += delta
		steer = clampf(steer - seat.stick().y * delta * 0.8, -1.6, 1.6)


## The ships rise and fall in turn. Speed swings them outward, but never as far as the railings.
func _pose(delta: float) -> void:
	_crown.rotation.y = angle
	_spin = wrapf(_spin + delta * 26.0 * power(), 0.0, TAU)
	var lift := smoothstep(0.15, 0.95, power())
	if left <= 0.0 and speed < 0.35 * top:
		lift = 0.0
	for i: int in 6:
		var course := 1.0 + 1.9 * sin(angle * 0.62 + i * TAU / 3.0)
		if i == riding and seat != null and seat.in_use():
			course += steer
		var goal := clampf(course, LOWEST, HIGHEST) * lift
		_heights[i] = move_toward(_heights[i], goal, delta * minf(0.75, 0.12 + absf(goal - _heights[i]) * 1.2))
		if parked:
			_heights[i] = 0.0
		var long := TIPS - _heights[i]
		var out := minf(0.19 * power() * power(), asin(FARTHEST / long))
		_tips[i].rotation.z = out
		_ships[i].position = Vector3(0, -long, 0)
		_ships[i].rotation = Vector3(0.05 * sin(angle * 1.9 + i) * power(), 0, 0.03 * sin(angle * 2.7 + i * 2.0) * power())
		var frame := global_transform.affine_inverse() * _tips[i].global_transform if is_inside_tree() else Transform3D.IDENTITY
		_cables.set_instance_transform(i, frame * Transform3D(Basis.from_scale(Vector3(1, long - HOOK, 1)), Vector3.ZERO))
		var ship := frame * _ships[i].transform
		for side: int in 2:
			var turned := Basis(Vector3.BACK, _spin * (1.0 if side == 0 else -1.0) + i)
			_blades.set_instance_transform(i * 2 + side, ship * Transform3D(turned, Vector3(-0.58 if side == 0 else 0.58, 0.43, 0.3)))


func _boarded() -> void:
	riding = 0
	for i: int in 6: # Whichever is at the bridge.
		if _ships[i].global_position.z > _ships[riding].global_position.z:
			riding = i
	steer = 0.0
	_ridden = 0.0
	seat.view.reparent(_ships[riding], false)
	seat.view.position = Vector3(0, 1.0, 0.14)
	set_off()


func _got_off() -> void:
	if _ridden > 25.0 and is_inside_tree():
		Pier.punch(self, "airships")
		sound("pier_punch", seat.position, -4.0)
	_ridden = 0.0


func _pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire"):
		sound("pier_carousel_horn", _ships[riding].global_position - global_position, -2.0, randf_range(0.95, 1.05))
