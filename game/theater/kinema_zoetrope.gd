class_name KinemaZoetrope
extends Prop
## A slotted drum with a strip of pictures round the inside. Push it, look
## through the slots, and let it run down.

const SLOTS := 12
const RADIUS := 0.17
const HIGH := 0.2
const FLOOR_OF_DRUM := 1.02
const HAND := 1.9 # Turns a second.
const STRIPS: Array[String] = ["waltz", "dog", "moth", "stairs"]
const NAMES: Array[String] = ["A Waltz, about 1860", "A Dog and a Ball, about 1860", "The Moth", "A Man Going Up"]

var spinner := KinemaSpinner.new()
var strip := 0

var _viewer: PropStation
var _paper: ShaderMaterial
var _walls: Array[ShaderMaterial] = []
var _hum: AudioStreamPlayer3D
var _speed_told := 1.0


func _ready() -> void:
	remember()
	var drum := pivot(Vector3(0, FLOOR_OF_DRUM, 0))
	for inside: float in [1.0, 0.0]:
		var paint := KinemaSpinner.paint("kinema_drum")
		paint.set_shader_parameter(&"inside", inside)
		paint.render_priority = 1 if inside < 0.5 else 0
		var mesh := KinemaSpinner.wall(RADIUS if inside < 0.5 else RADIUS - 0.002, HIGH, paint)
		if inside > 0.5:
			mesh = _inside_out(mesh, paint)
		part(mesh, Vector3.ZERO, drum)
		_walls.append(paint)
	_paper = KinemaSpinner.paint("kinema_strip")
	_paper.set_shader_parameter(&"radius", RADIUS)
	_paper.set_shader_parameter(&"rim", HIGH)
	part(KinemaSpinner.wall(RADIUS - 0.004, 0.1, _paper), Vector3(0, 0.004, 0), drum)
	lathe([Vector2(0, -0.012), Vector2(RADIUS - 0.01, -0.012), Vector2(RADIUS + 0.004, -0.004), Vector2(RADIUS + 0.004, 0.003), Vector2(0, 0.003)], Vector3.ZERO, "#1a100c r0.6", drum)
	lathe([Vector2(0.016, 0), Vector2(0.01, 0.012), Vector2(0.006, 0.02), Vector2(0.011, 0.03), Vector2(0, 0.04)], Vector3(0, 0.002, 0), "#d49445 r0.33 m0.6", drum)
	_viewer = station("Spin the zoetrope", "[E]  Push     [A] [D]  Change the strip     Swipe the mouse to flick it",
			Vector3(0.46, 0.34, 0.46), Vector3(0, FLOOR_OF_DRUM + 0.12, 0), Vector3(0, FLOOR_OF_DRUM + 0.212, 0.36), Vector3(0, FLOOR_OF_DRUM + 0.036, -0.16))
	_viewer.field_of_view = 33.0
	_viewer.pressed.connect(_feel)
	_viewer.began.connect(func() -> void: spinner.push(0.7))
	handle("Change the strip", Vector3(0.32, 0.14, 0.2), Vector3(0, 0.67, 0.18), func(_by: Player) -> void: change(1))
	for x: float in [-0.075, 0.0, 0.075]: # Spare strips, rolled up.
		cylinder(0.024, 0.075, Vector3(x, 0.665, 0.18), "#e2d3a4 r0.9")
	_hum = loop("loop_kinema_spin", Vector3(0, FLOOR_OF_DRUM, 0), -14.0, 7.0)
	lamp(Vector3(0.1, 1.75, 0.35), Color(1.0, 0.86, 0.66), 0.5, 1.7)
	_put_in(0)
	Blocks.light_from_probes(self)


## The far wall is seen from within, so it needs its faces turned round.
func _inside_out(mesh: ArrayMesh, paint: Material) -> ArrayMesh:
	var arrays := mesh.surface_get_arrays(0)
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	order.reverse()
	arrays[Mesh.ARRAY_INDEX] = order
	var turned := ArrayMesh.new()
	turned.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	turned.surface_set_material(0, paint)
	return turned


func _feel(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		spinner.push(motion.relative.x * 0.0011)
	elif event.is_action_pressed(&"right"):
		change(1)
	elif event.is_action_pressed(&"left"):
		change(-1)
	elif event.is_action_pressed(&"fire") and not event.is_echo():
		spinner.push(0.22)


func change(step: int) -> void:
	_put_in(posmod(strip + step, STRIPS.size()))
	spinner.speed *= 0.45 # A hand in the drum.
	sound("page", Vector3(0, FLOOR_OF_DRUM, 0), -10.0, 1.2)
	Captions.say(self, NAMES[strip])
	fact("zoetrope")


func _put_in(index: int) -> void:
	strip = index
	_paper.set_shader_parameter(&"sheet", KinemaSpinner.picture("strip_%s.jpg" % STRIPS[strip]))


func _process(delta: float) -> void:
	if _viewer.is_held():
		spinner.drive(HAND, 1.0, delta)
	if spinner.speed == 0.0 and _speed_told == 0.0:
		return
	spinner.run(delta)
	spinner.tell(_paper, SLOTS)
	for paint: ShaderMaterial in _walls:
		spinner.tell(paint, SLOTS)
	spinner.sing(_hum, -13.0)
	_speed_told = spinner.speed


func capture() -> int:
	return strip


func restore(state: float) -> void:
	_put_in(clampi(int(state), 0, STRIPS.size() - 1))
