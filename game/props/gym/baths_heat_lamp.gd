extends Prop
## A heat lamp on an arm over the massage table, on a timer that ticks.

const SECONDS := 60.0
const HEAD := Vector3(0.05, 1.72, 0.42)

var _glow: MeshInstance3D
var _light: SpotLight3D
var _tick: AudioStreamPlayer3D
var _knob: Node3D
var _left := 0.0
var _handle: Interactable


func _ready() -> void:
	_glow = ball(0.085, HEAD + Vector3(0, -0.02, 0.02), "#5a1c12 r0.3")
	_light = SpotLight3D.new()
	_light.position = HEAD
	_light.rotation = Vector3(-1.25, PI, 0)
	_light.spot_angle = 48.0
	_light.spot_range = 2.6
	_light.light_color = Color(1.0, 0.3, 0.12)
	_light.light_energy = 3.0
	_light.light_bake_mode = Light3D.BAKE_DISABLED
	_light.visible = false
	add_child(_light)
	_tick = loop("loop_hotel_tick", Vector3(0, 1.1, 0), -14.0, 6.0)
	_knob = pivot(Vector3(0, 1.1, 0.05))
	var made := BowlingAssembly.new()
	made.cylinder(0.035, 0.024, Vector3(0, 0, 0.012), GymClub.INK, Vector3(90, 0, 0))
	made.box(Vector3(0.006, 0.03, 0.002), Vector3(0, 0.018, 0.025), GymClub.WHITE)
	part(made.build(), Vector3.ZERO, _knob)
	_handle = handle("Turn on the heat lamp", Vector3(0.18, 0.3, 0.16), Vector3(0, 1.1, 0.04), func(_player: Player) -> void: run(_left <= 0.0))
	set_process(false)


func run(now: bool) -> void:
	_left = SECONDS if now else 0.0
	_light.visible = now
	_glow.material_override = Blocks.material("#ff4a1c g3") if now else null
	_handle.prompt = "Turn off the heat lamp" if now else "Turn on the heat lamp"
	sound("switch", Vector3(0, 1.1, 0), -8.0)
	set_process(now)
	if now:
		_tick.play()
		Captions.say(self, GymBaths.data().says.lamp)
	else:
		_tick.stop()
		_knob.rotation.z = 0.0


func _process(delta: float) -> void:
	_left -= delta
	_knob.rotation.z = -_left / SECONDS * 4.6
	if _left <= 0.0:
		run(false)
		sound("order_bell", Vector3(0, 1.1, 0), -14.0, 1.4)
