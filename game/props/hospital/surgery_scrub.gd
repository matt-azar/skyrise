class_name HospitalSurgeryScrub
extends Prop
## The long scrub sink: three taps worked by the knees, a foot pump for soap, a brush at
## the middle basin and a three-minute sandglass. Washing is water, soap, brush, water.
## Its trough comes from tools/floors/hospital_surgery.py. The front is +z.

const BAYS: Array[float] = [-0.88, 0.0, 0.88]
const GLASS_SECONDS := 180.0
const RIM := 0.92
const HINTS: Array[String] = [
	"Hold Space or a click: the knee lever     [Esc]  Step back",
	"Click: soap",
	"Move the mouse to scrub: fingers, palms, wrists",
	"Hold Space or a click to rinse, up to the elbows",
	"Clean. Hold them up, and let them drip.",
]

var step := 0 ## 0 water, 1 soap, 2 brush, 3 rinse, 4 done
var amount := 0.0
var running: Array[bool] = [false, false, false]
var sand := 0.0 ## Seconds left.

var _streams: Array[MeshInstance3D] = []
var _knees: Array[Node3D] = []
var _taps: Array[Interactable] = []
var _hiss: Array[AudioStreamPlayer3D] = []
var _station: PropStation
var _brush: Node3D
var _foam: Array[MeshInstance3D] = []
var _soap: Node3D
var _glass: Node3D
var _upper: MeshInstance3D
var _lower: MeshInstance3D
var _thread: MeshInstance3D
var _held := false
var _scratch := 0.0
var _home := Vector3(0.24, RIM + 0.014, 0.17)


func _ready() -> void:
	for i: int in 3:
		var x := BAYS[i]
		var spout := pivot(Vector3(x, 1.24, -0.27))
		HospitalSurgery.bar(spout, [Vector3(0, 0, 0), Vector3(0, 0.03, 0.05), Vector3(0, 0.1, 0.1), Vector3(0, 0.15, 0.17), Vector3(0, 0.14, 0.24), Vector3(0, 0.08, 0.27)], 0.013, HospitalSurgery.STEEL, 12)
		HospitalSurgery.add(spout, Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.022, 0.0), Vector2(0.026, 0.006), Vector2(0.014, 0.03), Vector2(0, 0.03)]), Blocks.material(HospitalSurgery.STEEL), 18), Vector3(0, 0.052, 0.27))
		HospitalSurgery.add(spout, Blocks.cylinder_mesh(Vector3(0.062, 0.012, 0.062), HospitalSurgery.STEEL), Vector3(0, 0, 0.004), Vector3(PI / 2, 0, 0))
		HospitalSurgery.weld(spout)
		var stream := cylinder(0.0085, 0.52, Vector3(x, 1.03, 0.0), "#d8ecf4 r0.05 a0.5")
		stream.hide()
		_streams.append(stream)
		var knee := pivot(Vector3(x, 0.66, 0.2))
		HospitalSurgery.bar(knee, [Vector3(0, 0.02, 0), Vector3(0, -0.02, 0.06), Vector3(0, -0.1, 0.1)], 0.01, HospitalSurgery.STEEL)
		rounded(Vector3(0.16, 0.11, 0.022), 0.01, Vector3(0, -0.12, 0.105), HospitalSurgery.ENAMEL, knee)
		rounded(Vector3(0.12, 0.014, 0.024), 0.005, Vector3(0, -0.12, 0.106), HospitalSurgery.COBALT, knee)
		HospitalSurgery.weld(knee)
		_knees.append(knee)
		_hiss.append(loop("loop_water_tap", Vector3(x, 0.8, 0), -14.0, 12.0))
		var tap := handle("Lean on the knee lever", Vector3(0.3, 0.34, 0.2), Vector3(x, 0.56, 0.3), func(_player: Player) -> void: run(i, not running[i]))
		_taps.append(tap)
	_brush = pivot(_home)
	rounded(Vector3(0.095, 0.02, 0.042), 0.008, Vector3(0, 0.024, 0), HospitalSurgery.WOOD, _brush)
	for i: int in 7:
		for j: int in 3:
			box(Vector3(0.008, 0.018, 0.009), Vector3(-0.036 + i * 0.012, 0.007, -0.012 + j * 0.012), HospitalSurgery.LINEN, _brush)
	HospitalSurgery.weld(_brush)
	for i: int in 26: # Lather, one bubble after another
		var spot := Vector2.from_angle(i * 2.4) * sqrt(i + 0.5) * 0.026
		var bubble := ball(0.02 + 0.008 * fmod(i * 0.37, 1.0), Vector3(spot.x * 1.5, 0.735, spot.y + 0.02), "#f4f6f4 r0.6 a0.93")
		bubble.hide()
		_foam.append(bubble)
	_soap = pivot(Vector3(0.44, 1.2, -0.24))
	HospitalSurgery.add(_soap, Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.03, 0.004), Vector2(0.046, 0.03), Vector2(0.046, 0.075), Vector2(0.018, 0.105), Vector2(0.018, 0.12), Vector2(0, 0.12)]), Blocks.material("#1b3fb0 r0.08 a0.8"), 22), Vector3(0, 0, 0.05))
	HospitalSurgery.bar(_soap, [Vector3(0, 0.12, 0.05), Vector3(0, 0.15, 0.05), Vector3(0, 0.15, 0.12), Vector3(0, 0.135, 0.135)], 0.006, HospitalSurgery.STEEL)
	HospitalSurgery.bar(_soap, [Vector3(0, 0.02, 0.0), Vector3(0, 0.02, 0.05)], 0.008, HospitalSurgery.STEEL)
	HospitalSurgery.weld(_soap)
	_station = station("Scrub in", HINTS[0], Vector3(0.5, 0.34, 0.4), Vector3(0, 0.98, 0.02), Vector3(0, 1.5, 0.52), Vector3(0, 0.8, 0.0))
	_station.pressed.connect(_on_event)
	_station.began.connect(func() -> void: _set_step(0))
	_station.finished.connect(_leave)
	_make_glass()
	remember()


func capture() -> Variant:
	return {"sand": sand}


func restore(state: Variant) -> void:
	sand = float((state as Dictionary).get("sand", 0.0)) if state is Dictionary else 0.0
	_show_sand()


func run(i: int, now: bool) -> void:
	running[i] = now
	_streams[i].visible = now
	_taps[i].prompt = "Let the lever go" if now else "Lean on the knee lever"
	create_tween().tween_property(_knees[i], "rotation:x", 0.22 if now else 0.0, 0.2)
	if now:
		_hiss[i].play()
	else:
		_hiss[i].stop()


## Turns the sandglass over.
func turn_glass() -> void:
	sand = GLASS_SECONDS - sand if sand > 0.0 else GLASS_SECONDS
	sound("hospital_surgery_sand", _glass.position, -12.0)
	_glass.rotation.z = 0.0
	create_tween().tween_property(_glass, "rotation:z", PI, 0.5).set_trans(Tween.TRANS_BACK)
	_show_sand()


func scrub(much: float) -> void:
	if step != 2:
		return
	amount = minf(amount + much, 1.0)
	_scratch -= much
	if _scratch < 0.0:
		_scratch = 0.09
		sound("hospital_surgery_bristles", Vector3(0, 0.95, 0), -14.0, randf_range(0.92, 1.1))
	for i: int in _foam.size():
		_foam[i].visible = i < amount * _foam.size()
	if amount >= 1.0:
		_set_step(3)


func _process(delta: float) -> void:
	if sand > 0.0:
		sand = maxf(sand - delta, 0.0)
		_show_sand()
		if sand <= 0.0:
			sound("hospital_surgery_time_up", _glass.position, -10.0)
	if not _station.in_use():
		return
	if step in [0, 3]:
		if _held != running[1]:
			run(1, _held)
		if _held:
			amount += delta / (1.0 if step == 0 else 1.8)
			if step == 3:
				for i: int in _foam.size():
					_foam[i].visible = i < (1.0 - amount) * _foam.size()
			if amount >= 1.0:
				_set_step(1 if step == 0 else 4)
	if step == 2:
		var stick := _station.stick()
		if stick != Vector2.ZERO:
			_rub(stick * delta * 500.0)
	_brush.position = _brush.position.lerp(_brush.position if step == 2 else _home, 1.0 - exp(-6.0 * delta))


func _on_event(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	var click := event as InputEventMouseButton
	if motion != null:
		if step == 2:
			_rub(motion.relative)
		return
	var down := event.is_action_pressed(&"fire") or (click != null and click.button_index == MOUSE_BUTTON_LEFT and click.pressed)
	var up := event.is_action_released(&"fire") or (click != null and click.button_index == MOUSE_BUTTON_LEFT and not click.pressed)
	if down:
		_held = true
		if step == 1:
			sound("glug", _soap.position, -12.0, 1.5)
			var tween := create_tween()
			tween.tween_property(_soap, "position:y", _soap.position.y - 0.015, 0.1)
			tween.tween_property(_soap, "position:y", _soap.position.y, 0.2)
			_set_step(2)
	elif up:
		_held = false


func _rub(by: Vector2) -> void:
	var at := _brush.position + Vector3(by.x, 0, by.y) * 0.0006
	_brush.position = Vector3(clampf(at.x, -0.17, 0.17), 0.78, clampf(at.z, -0.1, 0.12))
	scrub(by.length() / 5200.0)


func _set_step(next: int) -> void:
	step = next
	amount = 0.0
	_held = false
	run(1, false)
	_station.say_hint(HINTS[step])
	if step == 0:
		for bubble: MeshInstance3D in _foam:
			bubble.hide()
	elif step == 2:
		_brush.position = Vector3(0, 0.78, 0)
	elif step == 4:
		HospitalSurgery.keep(self, "scrubbed", true)
		sound("hospital_surgery_time_up", Vector3(0, 1.2, 0), -16.0, 1.5)
		await get_tree().create_timer(1.8, false).timeout
		if is_inside_tree() and _station.in_use() and step == 4:
			_station.leave()


func _leave() -> void:
	_held = false
	run(1, false)
	_brush.position = _home
	for bubble: MeshInstance3D in _foam:
		bubble.hide()


func _make_glass() -> void:
	_glass = pivot(Vector3(-0.44, 1.31, -0.2))
	for end: float in [-1.0, 1.0]:
		HospitalSurgery.add(_glass, Blocks.cylinder_mesh(Vector3(0.09, 0.012, 0.09), HospitalSurgery.BRASS), Vector3(0, end * 0.092, 0))
	for i: int in 3:
		var way := Vector3(cos(TAU * i / 3.0), 0, sin(TAU * i / 3.0)) * 0.036
		HospitalSurgery.bar(_glass, [way + Vector3(0, -0.09, 0), way + Vector3(0, 0.09, 0)], 0.0032, HospitalSurgery.BRASS, 6)
	HospitalSurgery.weld(_glass)
	HospitalSurgery.add(_glass, Shapes.lathe(PackedVector2Array([Vector2(0.0, -0.084), Vector2(0.027, -0.08), Vector2(0.03, -0.055), Vector2(0.02, -0.022), Vector2(0.0035, 0.0), Vector2(0.02, 0.022), Vector2(0.03, 0.055), Vector2(0.027, 0.08), Vector2(0.0, 0.084)]), Blocks.material("#dcecf2 r0.03 a0.25"), 20))
	# The sand stays upright while the glass turns.
	var cone: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.025, 0.0), Vector2(0.0, 1.0)]
	var bowl: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.026, 1.0), Vector2(0.0, 1.0)]
	_lower = lathe(cone, _glass.position + Vector3(0, -0.081, 0), "#2f54b8 r0.95")
	_upper = lathe(bowl, _glass.position + Vector3(0, 0.002, 0), "#2f54b8 r0.95")
	_thread = cylinder(0.0009, 0.07, _glass.position + Vector3(0, -0.035, 0), "#2f54b8 r0.95")
	handle("Turn the three-minute glass", Vector3(0.13, 0.24, 0.13), _glass.position, func(_player: Player) -> void: turn_glass())
	_show_sand()


func _show_sand() -> void:
	var left := sand / GLASS_SECONDS
	_upper.visible = left > 0.01
	_upper.scale = Vector3(sqrt(left) + 0.001, 0.055 * left + 0.0005, sqrt(left) + 0.001)
	_lower.visible = left < 0.99
	_lower.scale = Vector3(1, 0.005 + 0.05 * (1.0 - left), 1)
	_thread.visible = sand > 0.0
