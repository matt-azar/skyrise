class_name HauntedBottle
extends HauntedAtticProp
## Josiah's winter hobby: hearses in bottles. Draw the thread and the hearse
## stands up inside, with its horses, plumes and coachman.

const LEVER := "[Space]  Draw the thread      [Esc]  Step back"

var raised := 0.0
var done := false

var _station: PropStation
var _folds: Array[Node3D] = []
var _hat: Node3D
var _thread: Node3D
var _tick := 0


func _ready() -> void:
	remember()
	var bottle := pivot(Vector3(0, 0.13, 0))
	var glass := lathe([Vector2(0, 0), Vector2(0.075, 0.002), Vector2(0.092, 0.02), Vector2(0.094, 0.28), Vector2(0.07, 0.34), Vector2(0.026, 0.37), Vector2(0.024, 0.44), Vector2(0.03, 0.445), Vector2(0.03, 0.46), Vector2(0.024, 0.462)], Vector3(-0.2, 0, 0), "#cfe6da r0.05 a0.16", bottle)
	glass.rotation.z = -PI / 2.0
	var stage := pivot(Vector3(-0.05, 0.075, 0))
	box(Vector3(0.25, 0.012, 0.11), Vector3(0, 0, 0), "#3a3226 r1", stage)
	for i: int in 12:
		ball(0.008, Vector3(-0.11 + i * 0.02, 0.007, sin(i * 5.0) * 0.04), "#5a5446 r1", stage)
	var hearse := _fold(Vector3(-0.055, 0.02, 0), stage)
	rounded(Vector3(0.09, 0.045, 0.045), 0.004, Vector3(0, 0.035, 0), "#101014 r0.2", hearse)
	box(Vector3(0.066, 0.026, 0.0465), Vector3(0, 0.038, 0), "#cfe0e6 r0.05 a0.4", hearse)
	box(Vector3(0.05, 0.012, 0.018), Vector3(0, 0.028, 0), "haunted_wood", hearse)
	box(Vector3(0.1, 0.005, 0.052), Vector3(0, 0.06, 0), "#101014 r0.2", hearse)
	for x: float in [-0.04, 0.04]:
		for z: float in [-0.02, 0.02]:
			lathe([Vector2(0, 0), Vector2(0.004, 0.004), Vector2(0.006, 0.014), Vector2(0, 0.022)], Vector3(x, 0.062, z), "haunted_velvet_black", hearse)
	for x: float in [-0.032, 0.036]:
		for z: float in [-0.027, 0.027]:
			var wheel := pivot(Vector3(x, 0.013, z), hearse)
			wheel.rotation.x = PI / 2.0
			lathe([Vector2(0.0135, -0.0015), Vector2(0.016, -0.0015), Vector2(0.016, 0.0015), Vector2(0.0135, 0.0015), Vector2(0.0135, -0.0015)], Vector3.ZERO, "haunted_brass", wheel)
			for k: int in 3:
				box(Vector3(0.028, 0.0015, 0.002), Vector3.ZERO, "haunted_brass", wheel).rotation.y = k * PI / 3.0
	var driver := _fold(Vector3(0.0, 0.055, 0), stage)
	lathe([Vector2(0.008, 0), Vector2(0.005, 0.02), Vector2(0.002, 0.024)], Vector3.ZERO, "#17161c r0.9", driver)
	ball(0.005, Vector3(0, 0.029, 0), "#d8b898 r0.8", driver)
	_hat = pivot(Vector3(0, 0.033, 0), driver)
	lathe([Vector2(0.007, 0), Vector2(0.0045, 0.0005), Vector2(0.005, 0.01), Vector2(0, 0.0101)], Vector3.ZERO, "#0c0c10 r0.3", _hat)
	for i: int in 2:
		var horse := _fold(Vector3(0.045 + 0.004 * i, 0.012, -0.018 + i * 0.036), stage)
		rounded(Vector3(0.046, 0.018, 0.013), 0.005, Vector3(0.012, 0.036, 0), "#0e0d10 r0.35", horse)
		tube([Vector3(0.032, 0.04, 0), Vector3(0.042, 0.055, 0), Vector3(0.054, 0.052, 0)], 0.0045, "#0e0d10 r0.35", horse)
		for x: float in [-0.006, 0.03]:
			for z: float in [-0.004, 0.004]:
				box(Vector3(0.003, 0.03, 0.003), Vector3(x, 0.015, z), "#0e0d10 r0.4", horse)
		lathe([Vector2(0.001, 0), Vector2(0.004, 0.008), Vector2(0.003, 0.018), Vector2(0, 0.022)], Vector3(0.043, 0.06, 0), "haunted_velvet_plum", horse)
	_thread = pivot(Vector3(0.21, 0.13, 0))
	tube([Vector3(-0.2, -0.03, 0), Vector3(-0.02, 0, 0), Vector3(0.06, -0.02, 0), Vector3(0.1, -0.1, 0.03)], 0.0011, "#c8b080 r0.9", _thread)
	ball(0.006, Vector3(0.1, -0.1, 0.03), "haunted_wax", _thread)
	_station = station("Finish the hearse in the bottle", LEVER, Vector3(0.6, 0.3, 0.3), Vector3(0, 0.14, 0), Vector3(-0.02, 0.27, 0.44), Vector3(-0.03, 0.11, 0))
	_station.field_of_view = 42.0
	_station.began.connect(func() -> void: set_process(true))
	_station.finished.connect(func() -> void: set_process(false))
	_show()
	set_process(false)


func _fold(at: Vector3, parent: Node3D) -> Node3D:
	var made := pivot(at, parent)
	_folds.append(made)
	return made


func _process(delta: float) -> void:
	if done:
		return
	if not _station.is_held():
		return
	raised = minf(raised + delta / 5.0, 1.0)
	_show()
	if int(raised * 14.0) > _tick:
		_tick = int(raised * 14.0)
		sound("hotel_lib_tick", Vector3(0, 0.13, 0), -20.0, 1.2 + raised * 0.6)
	if raised >= 1.0:
		done = true
		var salute := create_tween().set_trans(Tween.TRANS_SINE)
		salute.tween_interval(0.5)
		salute.tween_property(_hat, ^"position", Vector3(0.006, 0.02, 0.012), 0.6)
		salute.tween_interval(1.0)
		salute.tween_property(_hat, ^"position", Vector3(0, 0.033, 0), 0.6)
		Captions.say(self, "The coachman takes off his hat. To you.")
		fact("haunted_attic_bottle")


## Each thing stands up in its turn.
func _show() -> void:
	for i: int in _folds.size():
		var t := smoothstep(i * 0.2, i * 0.2 + 0.3, raised)
		_folds[i].rotation.z = lerpf(PI / 2.0 * 0.97, 0.0, t)
		_folds[i].scale = Vector3.ONE * lerpf(0.8, 1.0, t)
	_thread.position.x = 0.21 + raised * 0.05


func capture() -> Variant:
	return done


func restore(state: Variant) -> void:
	done = bool(state)
	raised = 1.0 if done else 0.0
	_show()
