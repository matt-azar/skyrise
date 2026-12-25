class_name LullCellarIronDoor
extends Door
## The iron door to the alley: a wheel in the middle that draws four bolts, from both sides.

const LEAF := 0.09
const TURNS := 0.9

var _wheels: Array[Node3D] = []
var _bolts: Array[Node3D] = []
var _busy := false


func _ready() -> void:
	_hinge = AnimatableBody3D.new()
	_hinge.sync_to_physics = false
	_hinge.position.x = -width / 2.0
	add_child(_hinge)
	var size := Vector3(width - 0.012, height - 0.015, LEAF)
	var iron := "#3b3a3a r0.55 m0.45"
	var dark := "#29282a r0.5 m0.55"
	var weld := BowlingAssembly.new()
	weld.box(size, Vector3(width / 2.0, height / 2.0, 0), iron)
	for side: float in [-1.0, 1.0]:
		var out := side * (LEAF / 2.0 + 0.004)
		for y: float in [0.1, 1.05, height - 0.1]:
			weld.box(Vector3(size.x, 0.12, 0.012), Vector3(width / 2.0, y, out), dark)
		for x: float in [0.07, width - 0.07]:
			weld.box(Vector3(0.12, size.y, 0.011), Vector3(x, height / 2.0, out), dark)
		for i: int in 11:
			for x: float in [0.07, width - 0.07]:
				weld.ball(Vector3(0.026, 0.026, 0.016), Vector3(x, 0.1 + i * (height - 0.2) / 10.0, out + side * 0.006), dark, Vector3.ZERO, 7)
		for i: int in 5:
			for y: float in [0.1, height - 0.1]:
				weld.ball(Vector3(0.026, 0.026, 0.016), Vector3(0.21 + i * (width - 0.42) / 4.0, y, out + side * 0.006), dark, Vector3.ZERO, 7)
		weld.cylinder(0.05, 0.03, Vector3(width / 2.0, 1.05, out + side * 0.012), dark, Vector3(90, 0, 0), 20)
	Blocks.add_mesh(_hinge, "Leaf", weld.build(), Vector3.ZERO)
	Blocks.add_shape(_hinge, "LeafShape", size, Vector3(width / 2.0, height / 2.0, 0))
	for side: float in [-1.0, 1.0]:
		var wheel := Node3D.new()
		wheel.position = Vector3(width / 2.0, 1.05, side * (LEAF / 2.0 + 0.06))
		_hinge.add_child(wheel)
		var spokes := BowlingAssembly.new()
		var rim: Array[Vector3] = []
		for i: int in 25:
			rim.append(Vector3(cos(TAU * i / 24.0), sin(TAU * i / 24.0), 0) * 0.17)
		spokes.tube(rim, 0.014, "#8a2f24 r0.45 m0.2")
		for i: int in 3:
			spokes.cylinder(0.009, 0.33, Vector3.ZERO, "#8a2f24 r0.45 m0.2", Vector3(0, 0, i * 60 + 10), 10)
		spokes.cylinder(0.028, 0.06, Vector3(0, 0, -side * 0.02), "#8d9296 r0.35 m0.8", Vector3(90, 0, 0), 14)
		Blocks.add_mesh(wheel, "Wheel", spokes.build(), Vector3.ZERO)
		_wheels.append(wheel)
		for y: float in [0.55, 1.6]:
			var bolt := Node3D.new()
			bolt.position = Vector3(width - 0.16, y, side * (LEAF / 2.0 + 0.026))
			_hinge.add_child(bolt)
			var rod := BowlingAssembly.new()
			rod.cylinder(0.016, 0.26, Vector3.ZERO, "#a9abad r0.3 m0.9", Vector3(0, 0, 90), 14)
			rod.ball(Vector3.ONE * 0.036, Vector3(-0.1, 0, side * 0.02), "#a9abad r0.3 m0.9", Vector3.ZERO, 10)
			Blocks.add_mesh(bolt, "Bolt", rod.build(), Vector3.ZERO)
			_bolts.append(bolt)
			var keep := BowlingAssembly.new()
			for x: float in [-0.05, 0.06]:
				keep.box(Vector3(0.03, 0.06, 0.04), bolt.position + Vector3(x, 0, -side * 0.004), dark)
			Blocks.add_mesh(_hinge, "Keep", keep.build(), Vector3.ZERO)
	Blocks.light_from_probes(self)
	add_to_group(FloorManager.PERSIST)
	_handle = Interactable.new()
	_hinge.add_child(_handle)
	Blocks.add_shape(_handle, "Shape", size + Vector3(0, 0, 0.22), Vector3(width / 2.0, height / 2.0, 0))
	_handle.used.connect(_turn)
	_show()


func _turn(player: Player) -> void:
	if _busy:
		return
	if is_open:
		close()
		return
	_busy = true
	Sounds.play(self, "jazz_cellar_wheel", Vector3(0, 1.05, 0), -5.0)
	_spin(TAU * TURNS, -0.075, 0.75)
	if FloorManager.is_coming(self):
		await FloorManager.completed(self)
	await get_tree().create_timer(0.8).timeout
	_busy = false
	if is_inside_tree() and not is_open:
		open(player.global_position)


func _spin(angle: float, slide: float, seconds: float) -> void:
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for i: int in _wheels.size():
		tween.tween_property(_wheels[i], ^"rotation:z", angle, seconds)
	for bolt: Node3D in _bolts:
		tween.tween_property(bolt, ^"position:x", width - 0.16 + slide, seconds)


func _swing(opening: bool, angle: float, instant: bool) -> void:
	is_open = opening
	_show()
	if _tween != null:
		_tween.kill()
	_hinge.collision_layer = 0
	if instant:
		_hinge.rotation.y = angle
		_spin(TAU * TURNS if opening else 0.0, -0.075 if opening else 0.0, 0.01)
		_settle()
		return
	Sounds.play(self, "jazz_cellar_iron", Vector3(0, 1, 0), -4.0, 1.0 if opening else 0.92)
	_tween = create_tween()
	_tween.tween_property(_hinge, ^"rotation:y", angle, 1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	if not opening:
		_tween.tween_callback(func() -> void:
			Sounds.play(self, "jazz_cellar_bolt", Vector3(0, 1, 0), -4.0)
			_spin(0.0, 0.0, 0.5))
	_tween.tween_callback(_settle)


func _show() -> void:
	if _handle != null:
		_handle.prompt = "Close the iron door" if is_open else "Turn the wheel"
