extends Prop
## The housekeeper's vacuum cleaner. It runs, and creeps along the hall by itself
## while it does. The cord is wound on its handle the whole time.

const STROKE := 0.55
const SPEED := 1.1

var running := false

var _body: Node3D
var _bag: MeshInstance3D
var _lens: MeshInstance3D
var _light: SpotLight3D
var _motor: AudioStreamPlayer3D
var _time := 0.0
var _start: Interactable


func _ready() -> void:
	remember()
	set_process(false)
	_body = pivot(Vector3.ZERO)
	rounded(Vector3(0.36, 0.09, 0.3), 0.035, Vector3(0, 0.075, 0.06), "#6a1f22 r0.25", _body)
	rounded(Vector3(0.37, 0.02, 0.31), 0.008, Vector3(0, 0.035, 0.06), "chrome", _body)
	lathe([Vector2(0, 0), Vector2(0.095, 0), Vector2(0.1, 0.05), Vector2(0.07, 0.12), Vector2(0.03, 0.14), Vector2(0, 0.14)], Vector3(0, 0.11, 0.0), "chrome", _body)
	for side: float in [-1.0, 1.0]:
		var wheel := cylinder(0.045, 0.025, Vector3(side * 0.14, 0.045, -0.13), "#15110f r0.7", _body)
		wheel.rotation.z = PI / 2.0
	_lens = ball(0.028, Vector3(0, 0.12, 0.2), "#fff0c0 r0.2", _body)
	var arm := pivot(Vector3(0, 0.13, -0.09), _body)
	arm.rotation.x = -0.32
	cylinder(0.012, 1.0, Vector3(0, 0.5, 0), "chrome", arm)
	tube([Vector3(0, 0.98, 0), Vector3(0, 1.06, -0.02), Vector3(0, 1.1, -0.07), Vector3(0, 1.09, -0.14)], 0.015, "#15110f r0.5", arm)
	_bag = part(Shapes.lathe(PackedVector2Array([Vector2(0.02, 0), Vector2(0.07, 0.06), Vector2(0.1, 0.22), Vector2(0.09, 0.48), Vector2(0.05, 0.66), Vector2(0.012, 0.72)]), Blocks.material("#2c3f38 r0.95"), 16), Vector3(0, 0.1, -0.055), arm)
	words("Hush", 0.075, Vector3(0, 0.27, -0.104), Color(0.93, 0.8, 0.5), "script", _bag).rotation.y = PI
	for y: float in [0.62, 0.86]:
		rounded(Vector3(0.012, 0.014, 0.07), 0.004, Vector3(0, y, 0.035), "chrome", arm)
	for i: int in 5: # The cord, wound up, with its plug hanging.
		var x := 0.018 + i * 0.005
		tube([Vector3(-x, 0.64, 0.04), Vector3(-x, 0.84, 0.04), Vector3(0, 0.875 + i * 0.004, 0.04), Vector3(x, 0.84, 0.04), Vector3(x, 0.64, 0.04), Vector3(0, 0.605 - i * 0.004, 0.04), Vector3(-x, 0.64, 0.04)], 0.0035, "#15110f r0.8", arm)
	tube([Vector3(0.03, 0.66, 0.05), Vector3(0.05, 0.52, 0.06), Vector3(0.05, 0.42, 0.065)], 0.0035, "#15110f r0.8", arm)
	rounded(Vector3(0.026, 0.035, 0.02), 0.006, Vector3(0.05, 0.4, 0.065), "#15110f r0.5", arm)
	_light = SpotLight3D.new()
	_light.position = Vector3(0, 0.12, 0.24)
	_light.rotation = Vector3(-0.12, PI, 0)
	_light.light_color = Color("#ffe0a0")
	_light.light_energy = 1.4
	_light.spot_range = 3.5
	_light.spot_angle = 38.0
	_light.light_bake_mode = Light3D.BAKE_DISABLED
	_body.add_child(_light)
	_motor = loop("loop_hotel_vacuum", Vector3(0, 0.2, 0), -10.0, 24.0, _body)
	_start = handle("", Vector3(0.38, 1.2, 0.5), Vector3(0, 0.6, -0.12), func(_player: Player) -> void: run(not running), _body)
	run(false)


func capture() -> Variant:
	return running


func restore(state: Variant) -> void:
	if bool(state):
		run(true)


func run(now: bool) -> void:
	if now != running or not now:
		running = now
		_start.prompt = "Switch off the vacuum cleaner" if now else "Switch on the vacuum cleaner"
		_light.visible = now
		_lens.material_override = Blocks.material("#fff0c0 g3") if now else null
		set_process(now)
		if now:
			sound("switch", Vector3(0, 0.3, 0), -8.0)
			_motor.play()
			fact("hotel_vacuum")
		elif _motor.playing:
			sound("switch", _body.position, -8.0, 0.9)
			_motor.stop()
		create_tween().tween_property(_bag, "scale", Vector3(1, 1, 1) if now else Vector3(0.75, 0.94, 0.42), 0.7).set_trans(Tween.TRANS_BACK)


func _process(delta: float) -> void:
	if HotelBehindBack.distance(self) > 15.0:
		return
	_time += delta * SPEED
	_body.position.z = sin(_time) * STROKE
	_motor.pitch_scale = 1.0 - 0.06 * cos(_time)
	_bag.scale.x = 1.0 + 0.015 * sin(_time * 31.0)
