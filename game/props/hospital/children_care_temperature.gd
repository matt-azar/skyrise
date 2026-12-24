class_name HospitalChildrenCareTemperature
extends HospitalChildrenCare
## The wooden soldier feels wooden. Shake the thermometer down, give it to him, and read it.

enum Stage { SHAKE, PLACE, WAIT, READ }

const LOW := 60.0
const HIGH := 110.0
const ROOM := 72.0
const TALL := 0.13 # Of the scale, from LOW to HIGH.
const WAIT_SECONDS := 5.0

var stage := Stage.SHAKE
var level := 106.0
## What the visitor reads.
var reading := 90.0

var _glass: Node3D
var _mercury: MeshInstance3D
var _marker: Node3D
var _number: Label3D
var _last := 0.0
var _far := 0.0
var _side := 0
var _wait := 0.0


func begin() -> void:
	_glass = Node3D.new()
	add_child(_glass)
	part(Blocks.rounded_mesh(Vector3(0.034, 0.165, 0.004), 0.0018, "#f4eedd r0.4"), Vector3(0, 0.0775, -0.004), _glass)
	part(Blocks.cylinder_mesh(Vector3(0.0075, 0.15, 0.0075), "#dfe9ee r0.05 a0.35"), Vector3(0, 0.07, 0), _glass)
	part(Shapes.sphere(Vector3(0.011, 0.016, 0.011), Blocks.material("#b3202a r0.15"), 14), Vector3(0, -0.006, 0), _glass)
	_mercury = bar(0.0019, "#b3202a r0.2 g0.15", _glass)
	for degree: int in range(60, 111, 2):
		var long := 0.01 if degree % 10 == 0 else 0.0055
		part(Blocks.box_mesh(Vector3(long, 0.0006, 0.0006), "#2a2622"), Vector3(0.0055 + long / 2.0, _height(degree), -0.0017), _glass)
		if degree % 10 == 0:
			table.words(str(degree), 0.0075, Vector3(-0.0105, _height(degree), -0.0015), HospitalChildrenProp.INK, "serif_bold", _glass)
	_marker = Node3D.new()
	_glass.add_child(_marker)
	var arrow := PackedVector2Array([Vector2(0.018, 0), Vector2(0.03, 0.006), Vector2(0.05, 0.006), Vector2(0.05, -0.006), Vector2(0.03, -0.006)])
	part(Shapes.prism(arrow, 0.003, Blocks.material("#22459c r0.3")), Vector3.ZERO, _marker)
	_number = table.words("", 0.017, Vector3(0.071, 0, 0), HospitalChildrenProp.INK, "typed", _marker)
	_number.outline_size = 14
	_number.outline_modulate = Color("f3e8cc")
	_marker.hide()
	_glass.transform = Transform3D(Basis(Vector3.BACK, -0.3), Vector3(0.15, 0.12, 0.16))
	_show_level()


func hint() -> String:
	return ["Move the mouse from side to side, or [A] [D]  Shake it down", "Click or [E]  Under his arm", "He has been told not to laugh", "Mouse or [A] [D]  Point at the top of the red      Click or [E]  Write it down"][stage]


func aimed(_from: Vector3, _way: Vector3) -> void:
	if stage == Stage.SHAKE:
		var moved := aim.x - _last
		_last = aim.x
		if signf(moved) != _side:
			_side = int(signf(moved))
			_far = 0.0
		_far += absf(moved)
		if _far > 0.05:
			_far = -1.0
			shake()
		_glass.position.x = clampf(aim.x, -0.25, 0.25)
		_glass.rotation.z = clampf(-moved * 14.0, -0.7, 0.7)
	elif stage == Stage.READ:
		_read(lerpf(LOW, HIGH, clampf((aim.y - _glass.position.y) / (_glass.scale.y * TALL), 0.0, 1.0)))


func step(way: int) -> void:
	if stage == Stage.SHAKE:
		_glass.rotation.z = -0.5 * way
		shake()
	elif stage == Stage.READ:
		_read(reading + way)


func press(down: bool, _by_hand: bool) -> void:
	if not down:
		return
	if stage == Stage.PLACE:
		put_under_arm()
	elif stage == Stage.READ:
		write_down()


func shake() -> void:
	if stage != Stage.SHAKE:
		return
	sound(P + "swish", _glass.position, -8.0, randf_range(0.95, 1.15))
	level = maxf(level - 9.5, LOW)
	_show_level()
	if level <= LOW:
		_go(Stage.PLACE)
		say("Down to sixty. He has stood up straighter, if that is possible.")


func put_under_arm() -> void:
	_go(Stage.WAIT)
	var arm := toy.parts["arm_r"]
	var tween := create_tween()
	tween.tween_property(arm, "rotation:z", 1.15, 0.35)
	tween.tween_property(_glass, "transform", Transform3D(Basis(Vector3.BACK, 0.5).scaled(Vector3.ONE * 0.75), Vector3(0.052, 0.185, 0.012)), 0.4)
	tween.tween_property(arm, "rotation:z", 0.42, 0.3)
	tween.tween_callback(sound.bind(P + "knock", Vector3(0.05, 0.2, 0), -12.0, 1.4))
	_wait = 0.0


func write_down() -> void:
	sound(P + "pen", _glass.position, -10.0)
	var off := absf(reading - ROOM)
	finish(String(HospitalChildrenToy.about("soldier").fits) if off <= 1.5 else "You write down %d. It was seventy-two. He would rather have yours." % roundi(reading))


func tick(delta: float) -> void:
	if stage == Stage.SHAKE:
		_glass.rotation.z = move_toward(_glass.rotation.z, 0.0, delta * 3.0)
	if stage != Stage.WAIT:
		return
	_wait += delta
	if _wait < 1.1:
		return
	level = lerpf(LOW, ROOM, smoothstep(0.0, 1.0, (_wait - 1.1) / WAIT_SECONDS))
	_show_level()
	if _wait > 1.1 + WAIT_SECONDS + 0.3:
		_go(Stage.READ)
		sound(P + "tock", Vector3(0, 0.2, 0), -8.0)
		var tween := create_tween()
		tween.tween_property(toy.parts["arm_r"], "rotation:z", 0.0, 0.3)
		tween.parallel().tween_property(_glass, "transform", Transform3D(Basis.from_scale(Vector3.ONE * 1.35), Vector3(0.13, 0.12, 0.24)), 0.5).set_trans(Tween.TRANS_SINE)
		tween.tween_callback(_marker.show)
		_read(90.0)


func _read(degrees: float) -> void:
	var was := roundi(reading)
	reading = clampf(degrees, LOW, HIGH)
	if was != roundi(reading) and _marker.visible:
		sound("click", _glass.position, -28.0, 1.8)
	_marker.position.y = _height(reading)
	_number.text = "%d°" % roundi(reading)


func _go(next: Stage) -> void:
	stage = next
	renew_hint()


func _height(degrees: float) -> float:
	return 0.01 + (degrees - LOW) / (HIGH - LOW) * TALL


func _show_level() -> void:
	stretch(_mercury, Vector3(0, -0.004, 0.0), Vector3(0, _height(level), 0.0))
