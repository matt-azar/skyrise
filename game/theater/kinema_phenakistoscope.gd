class_name KinemaPhenakistoscope
extends Prop
## A spinning disc that faces a mirror. From behind it, with an eye to the
## passing slots, the picture in the mirror comes to life.

const AXLE := Vector3(0, 1.3, 0.13)
const RADIUS := 0.17
const GLASS := -0.17
const HAND := 1.75
## Picture, slots, and where the first slot is in turns from the top.
const DISCS: Array[Array] = [["cats", 10, -0.0365], ["dancer", 8, 0.024], ["shapes", 10, 0.0055]]
const NAMES: Array[String] = ["Cats and a donkey, Vienna, 1830s", "Professor Stampfer's No. IX, Vienna, 1830s", "Circles and a star, Vienna, 1830s"]

var spinner := KinemaSpinner.new()
var disc := 0

var _viewer: PropStation
var _back: ShaderMaterial
var _mirror: ShaderMaterial
var _hung: Array[ShaderMaterial] = []
var _hum: AudioStreamPlayer3D
var _speed_told := 1.0


func _ready() -> void:
	remember()
	_mirror = KinemaSpinner.paint("kinema_mirror")
	_mirror.set_shader_parameter(&"middle", Vector2.ZERO)
	_mirror.set_shader_parameter(&"gap", AXLE.z - GLASS)
	_mirror.set_shader_parameter(&"radius", RADIUS)
	part(KinemaSpinner.quad(Vector2(0.44, 0.5), _mirror), Vector3(0, AXLE.y, GLASS))
	_back = KinemaSpinner.paint("kinema_disc")
	_back.render_priority = 1
	part(KinemaSpinner.quad(Vector2.ONE * RADIUS * 2.0, _back), AXLE)
	for z: float in [-0.012, 0.012]:
		cylinder(0.011, 0.014, AXLE + Vector3(0, 0, z), "#d49445 r0.33 m0.6").rotation.x = PI / 2.0
	for x: float in [-0.44, 0.44]:
		var paint := KinemaSpinner.paint("kinema_disc")
		paint.set_shader_parameter(&"painted", 1.0)
		part(KinemaSpinner.quad(Vector2.ONE * 0.31, paint), Vector3(x, AXLE.y, GLASS + 0.004))
		_hung.append(paint)
		handle("Try this disc", Vector3(0.32, 0.32, 0.05), Vector3(x, AXLE.y, GLASS + 0.03),
				func(_by: Player) -> void: change(1 if x > 0.0 else -1))
	var slot := AXLE + Vector3(0, RADIUS * 0.87, 0)
	var eye := slot + (slot - Vector3(0, AXLE.y, GLASS * 2.0 - AXLE.z)).normalized() * 0.062
	_viewer = station("Look through the slots", "[E]  Spin the disc     [A] [D]  Change the disc", Vector3(0.36, 0.36, 0.08), AXLE, eye, Vector3(0, AXLE.y - 0.045, GLASS * 2.0 - AXLE.z))
	_viewer.field_of_view = 40.0
	_viewer.pressed.connect(_feel)
	_viewer.began.connect(func() -> void: _peek(1.0); spinner.push(1.1))
	_viewer.finished.connect(_peek.bind(0.0))
	_hum = loop("loop_kinema_spin", AXLE, -18.0, 6.0)
	lamp(Vector3(0, 1.85, 0.12), Color(1.0, 0.86, 0.66), 0.55, 1.6)
	_put_on(0)
	Blocks.light_from_probes(self)


func _peek(amount: float) -> void:
	create_tween().tween_method(func(at: float) -> void: _back.set_shader_parameter(&"peeking", at), 1.0 - amount, amount, 0.5)


func _feel(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		spinner.push(motion.relative.x * 0.0009)
	elif event.is_action_pressed(&"right"):
		change(1)
	elif event.is_action_pressed(&"left"):
		change(-1)
	elif event.is_action_pressed(&"fire") and not event.is_echo():
		spinner.push(0.2)


func change(step: int) -> void:
	_put_on(posmod(disc + step, DISCS.size()))
	spinner.speed *= 0.4
	sound("tile", AXLE, -14.0, 0.8)
	sound("page", AXLE, -14.0, 1.4)
	Captions.say(self, NAMES[disc])
	fact("phenakistoscope")


func slots() -> int:
	return DISCS[disc][1]


func _put_on(index: int) -> void:
	disc = index
	_mirror.set_shader_parameter(&"sheet", KinemaSpinner.picture("disc_%s.jpg" % DISCS[disc][0]))
	_describe(_back, disc)
	for side: int in 2: # What isn't on the axle hangs beside the mirror.
		_describe(_hung[side], posmod(disc + (-1 if side == 0 else 1), DISCS.size()))
	_speed_told = 1.0


func _describe(paint: ShaderMaterial, which: int) -> void:
	paint.set_shader_parameter(&"sheet", KinemaSpinner.picture("disc_%s.jpg" % DISCS[which][0]))
	paint.set_shader_parameter(&"slots", float(DISCS[which][1]))
	paint.set_shader_parameter(&"first", float(DISCS[which][2]))


func _process(delta: float) -> void:
	if _viewer.is_held():
		spinner.drive(HAND, 1.0, delta)
	if spinner.speed == 0.0 and _speed_told == 0.0:
		return
	spinner.run(delta)
	spinner.tell(_mirror, slots())
	spinner.tell(_back, slots())
	spinner.sing(_hum, -18.0)
	_speed_told = spinner.speed


func capture() -> int:
	return disc


func restore(state: float) -> void:
	_put_on(clampi(int(state), 0, DISCS.size() - 1))
