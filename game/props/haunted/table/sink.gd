extends Prop
## The stone sink. The water comes a long way up, and fills what is held under it.

var running := false

var _stream: MeshInstance3D
var _hiss: AudioStreamPlayer3D
var _handle: Interactable
var _paint := StandardMaterial3D.new()
var _ran := 0.0


func _ready() -> void:
	_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_paint.roughness = 0.05
	_stream = cylinder(0.007, 0.28, Vector3(0, 0.82, 0.25), "#ffffff a0.5")
	_stream.material_override = _paint
	_stream.hide()
	_hiss = loop("loop_water_tap", Vector3(0, 0.8, 0.25), -12.0, 12.0)
	_handle = handle("Turn on the tap", Vector3(0.3, 0.34, 0.34), Vector3(0, 0.98, 0.2), _use)
	handle("Wash your hands", Vector3(0.14, 0.1, 0.12), Vector3(0.46, 0.92, 0.3), func(_by: Player) -> void:
		sound("hotel_splash" if running else "hotel_wipe", Vector3(0.4, 0.9, 0.3), -14.0)
		Captions.say(self, "Clean. The soap is shaped like a lily." if running else "Turn on the tap first."))
	set_process(false)


func _use(player: Player) -> void:
	var held := Hands.carried(self)
	if held != null and held.data.has("water"):
		held.data["water"] = 1.0
		held.data["filled"] = true
		Hands.of(player).describe()
		_run(true)
		create_tween().tween_callback(_run.bind(false)).set_delay(1.6)
		Captions.say(self, "Filled to the top.")
		return
	_run(not running)


func _run(now: bool) -> void:
	running = now
	_ran = 0.0
	_stream.visible = now
	set_process(now)
	_handle.prompt = "Turn off the tap" if now else "Turn on the tap"
	sound("hotel_tap_squeak", Vector3(0, 1, 0.1), -14.0)
	if now:
		_hiss.play()
	else:
		_hiss.stop()


## Rust first, then clear.
func _process(delta: float) -> void:
	_ran += delta
	_paint.albedo_color = Color(0.3, 0.09, 0.03, 0.85).lerp(Color(0.8, 0.9, 0.95, 0.4), smoothstep(1.0, 4.0, _ran))
	_stream.scale = Vector3(1.0 + 0.1 * sin(_ran * 31.0), 1.0, 1.0 + 0.1 * cos(_ran * 27.0))
