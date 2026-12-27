class_name HospitalSurgeryOpHeart
extends HospitalSurgeryOp
## The heart: put back the wheel that fits, then turn the regulator until the small
## heart swings evenly and stays so for four beats.

const POST := Vector2(0.002, 0.026) # Where the missing wheel goes.
const DRIVER := 0.024
const LAST := 0.018
const LOOSE: Array[Array] = [[0.014, 9, Vector2(-0.053, -0.05)], [0.02, 13, Vector2(-0.012, -0.05)], [0.027, 17, Vector2(0.043, -0.045)]]
const RIGHT := 1
const EVEN := 0.045
const NEEDED := 4
const NEARLY := 0.22

var phase := 0 ## 0 the wheel, 1 the regulator
var carried := -1
var setting := 0.0 ## Of the regulator, -1 to 1.
var target := 0.0
var even := 0

var _loose: Array[Node3D] = []
var _homes: Array[Vector2] = []
var _driver: Node3D
var _last: Node3D
var _bob: Node3D
var _needle: Node3D
var _lamps: Array[MeshInstance3D] = []
var _tweezers: Node3D
var _swing := 0.0
var _turned := 0.0
var _late := 0.0


func build(done: bool) -> void:
	var plate := Node3D.new()
	add_child(plate)
	HospitalSurgery.add(plate, Blocks.rounded_mesh(Vector3(0.14, 0.088, 0.004), 0.0018, "#b98d3e r0.35 m0.7"), Vector3(0, 0.03, 0.004))
	HospitalSurgery.add(plate, Blocks.rounded_mesh(Vector3(0.148, 0.046, 0.003), 0.0014, HospitalSurgery.COBALT_CLOTH), Vector3(0, -0.05, 0.003))
	for corner: Vector2 in [Vector2(-0.064, 0.068), Vector2(0.064, 0.068), Vector2(-0.064, -0.008), Vector2(0.064, -0.008)]:
		HospitalSurgery.add(plate, Blocks.cylinder_mesh(Vector3(0.006, 0.003, 0.006), HospitalSurgery.STEEL), Vector3(corner.x, corner.y, 0.007), Vector3(PI / 2, 0, 0))
		HospitalSurgery.add(plate, Blocks.box_mesh(Vector3(0.005, 0.0008, 0.001), HospitalSurgery.STEEL_DARK), Vector3(corner.x, corner.y, 0.0085))
	HospitalSurgery.add(plate, Blocks.cylinder_mesh(Vector3(0.007, 0.013, 0.007), HospitalSurgery.STEEL), Vector3(POST.x, POST.y, 0.011), Vector3(PI / 2, 0, 0))
	for i: int in 9: # The regulator's scale
		var angle := deg_to_rad(90.0 + (i - 4) * 13.0)
		HospitalSurgery.add(plate, Blocks.box_mesh(Vector3(0.0006, 0.004 if i % 4 else 0.007, 0.0008), HospitalSurgery.RUBBER), Vector3(0.048, 0.034, 0.0065) + Vector3(cos(angle), sin(angle), 0) * 0.03, Vector3(0, 0, angle - PI / 2))
	HospitalSurgery.weld(plate)
	_driver = HospitalSurgery.gear(self, DRIVER, 15, 0.003, HospitalSurgery.BRASS, Vector3(POST.x - DRIVER - 0.0205, POST.y, 0.01))
	var lower := Vector2.from_angle(deg_to_rad(-52.0)) * (LAST + 0.0205)
	_last = HospitalSurgery.gear(self, LAST, 11, 0.003, "#b8763a r0.3 m0.75", Vector3(POST.x + lower.x, POST.y + lower.y, 0.01))
	_needle = Node3D.new()
	_needle.position = Vector3(0.048, 0.034, 0.012)
	add_child(_needle)
	HospitalSurgery.cut(_needle, [Vector2(-0.0022, -0.006), Vector2(0.0022, -0.006), Vector2(0.0004, 0.027), Vector2(-0.0004, 0.027)], 0.001, HospitalSurgery.COBALT)
	HospitalSurgery.add(_needle, Blocks.cylinder_mesh(Vector3(0.009, 0.004, 0.009), HospitalSurgery.STEEL), Vector3.ZERO, Vector3(PI / 2, 0, 0))
	# The small heart hangs from the top and swings across the works.
	_bob = Node3D.new()
	_bob.position = Vector3(0, 0.07, 0.02)
	add_child(_bob)
	HospitalSurgery.bar(_bob, [Vector3.ZERO, Vector3(0, -0.046, 0)], 0.0008, HospitalSurgery.STEEL, 6)
	var heart: Array[Vector2] = []
	for i: int in 30:
		var t := TAU * i / 30.0
		heart.append(Vector2(16.0 * pow(sin(t), 3), 13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t)) * 0.00062)
	HospitalSurgery.cut(_bob, heart, 0.0035, "#9c2a22 r0.2 m0.2", Vector3(0, -0.053, 0))
	for i: int in NEEDED:
		_lamps.append(HospitalSurgery.add(self, Shapes.sphere(Vector3.ONE * 0.0052, Blocks.material("#5a5140 r0.3"), 12), Vector3(-0.06 + i * 0.011, 0.066, 0.008)))
	for i: int in LOOSE.size():
		var wheel := HospitalSurgery.gear(self, LOOSE[i][0], LOOSE[i][1], 0.003, HospitalSurgery.BRASS if i != 0 else HospitalSurgery.STEEL)
		_loose.append(wheel)
		_homes.append(LOOSE[i][2])
	_tweezers = Node3D.new()
	add_child(_tweezers)
	for side: float in [-1.0, 1.0]:
		_shank(_tweezers, 0.0, 0.0012, HospitalSurgery.STEEL).position = Vector3(side, side * 0.6, 0) * 0.0016
	_tweezers.hide()
	phase = 2 if done else 0
	_place()


func start() -> void:
	super()
	phase = 0
	carried = -1
	even = 0
	setting = 0.0
	target = [-0.62, 0.55, -0.45, 0.7][randi() % 4]
	hand = Vector2(0, -0.02)
	_tweezers.show()
	_place()


func stop() -> void:
	super()
	carried = -1
	_tweezers.hide()
	if not is_done:
		phase = 0
	_place()


func move(by: Vector2) -> void:
	if phase == 1:
		setting = clampf(setting + by.x * 9.0, -1.0, 1.0)
		return
	hand = (hand + by).clamp(Vector2(-0.07, -0.072), Vector2(0.07, 0.074))


func press() -> void:
	if phase != 0:
		return
	holding = true
	for i: int in _loose.size():
		if hand.distance_to(_homes[i]) < float(LOOSE[i][0]) + 0.003:
			carried = i
			note("hospital_surgery_grip", -14.0)


func let_go() -> void:
	holding = false
	if carried < 0:
		return
	if hand.distance_to(POST) < 0.014:
		if carried == RIGHT:
			_fit()
		else:
			touches += 1
			note("hospital_surgery_gear_slip", -8.0)
			said.emit("This wheel is too small." if carried == 0 else "This wheel is too large.")
	carried = -1
	_place()


func tick(delta: float) -> void:
	_tweezers.position = Vector3(hand.x, hand.y, 0.016) + Vector3(_tremble().x, _tremble().y, 0)
	_tweezers.visible = phase == 0
	if phase >= 1:
		_run(delta)
	_place()


func solve() -> void:
	phase = 2
	setting = target
	_place()
	_finish()


func words_when_done() -> String:
	return "The heart is beating evenly."


## Keeps his works going round, with the door open and after.
func _run(delta: float) -> void:
	var off := 0.0 if phase == 2 else setting - target
	var before := _swing
	# Uneven: it hurries one way and dawdles the other.
	_swing = fmod(_swing + delta / 1.1 / (1.0 + clampf(off, -0.8, 0.8) * (1.0 if _swing < 0.5 else -1.0) * 0.75), 1.0)
	if before < 0.5 and _swing >= 0.5:
		note("hospital_surgery_tock", -6.0)
	elif _swing < before:
		note("hospital_surgery_tick", -6.0)
		_turned += 1.0
		if phase == 1:
			_judge(absf(off))
	_late = move_toward(_late, _turned, delta * 5.0)


func _judge(off: float) -> void:
	even = even + 1 if off < EVEN * lerpf(1.0, 1.8, steady) else 0
	for i: int in NEEDED:
		_lamps[i].mesh = Shapes.sphere(Vector3.ONE * 0.0052, Blocks.material("#ffd98a r0.3 g2" if i < even else "#5a5140 r0.3"), 12)
	if even >= NEEDED:
		phase = 2
		_finish()
	elif even > 0:
		said.emit("The beat is even. Hold it there.")
	elif off < NEARLY:
		said.emit("The beat is nearly even. Move a little.")
	else:
		said.emit("The beat is uneven. Move left or right.")


func _fit() -> void:
	phase = 1
	note("hospital_surgery_gear", -6.0)
	said.emit("The wheel fits. Move left or right to even the beat.")


func _place() -> void:
	for i: int in _loose.size():
		var at := _homes[i]
		var high := 0.007
		if i == RIGHT and phase >= 1:
			at = POST
			high = 0.01
		elif i == carried:
			at = hand
			high = 0.02
		_loose[i].position = Vector3(at.x, at.y, high)
	var turn := _late * 0.5
	_driver.rotation.z = turn
	_loose[RIGHT].rotation.z = -turn * DRIVER / 0.02 + 0.12 if phase >= 1 else 0.0
	_last.rotation.z = turn * DRIVER / LAST
	_needle.rotation.z = -setting * deg_to_rad(50.0)
	_bob.rotation.z = sin(_swing * TAU) * 0.62 if phase >= 1 else 0.0
