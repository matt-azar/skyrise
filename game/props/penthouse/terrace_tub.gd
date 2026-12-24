extends PenthouseTerraceProp
## A hot plunge pool on two steps. There is room for two, and it is kept warm.

const SURFACE := 0.74
const BUTTON := Vector3(0.95, 0.85, -0.95)

var jets := false

var _water: ShaderMaterial
var _light: OmniLight3D
var _bubbles: AudioStreamPlayer3D
var _button: Interactable
var _froth := 0.0


func _ready() -> void:
	remember()
	_water = shaded("water", {&"clear": 0.4, &"ripple": 0.5, &"froth": 0.0, &"glow": 0.5})
	water(1.21, Vector3(0, SURFACE, 0), _water)
	steam(Vector3(0, SURFACE + 0.12, 0), 0.75, 0.3, 16, 0.85, 0.085)
	_light = lamp(Vector3(0, SURFACE + 0.35, 0), Color("7ad8c8"), 0.45, 3.2)
	_bubbles = loop("loop_penthouse_terrace_tub", Vector3(0, SURFACE, 0), -3.0, 13.0)
	cylinder(0.035, 0.02, BUTTON, "pent_brass")
	cylinder(0.022, 0.03, BUTTON, "#efe6d0 r0.3")
	_button = handle("", Vector3(0.16, 0.12, 0.16), BUTTON, func(_player: Player) -> void: _run(not jets))
	# Two places under the water, both with a view over the edge.
	for spot: Array in [[Vector3(0.5, 0.34, -0.42), -140.0], [Vector3(0.62, 0.34, 0.45), -60.0]]:
		var place := Seat.new()
		place.name = "Water%d" % (get_child_count())
		place.position = spot[0]
		place.rotation.y = deg_to_rad(spot[1])
		place.size = Vector3(1.0, 1.0, 1.0)
		add_child(place)
		place.prompt = "Get in the water"
		place.used.connect(func(_player: Player) -> void:
			sound("penthouse_terrace_plop", Vector3(0, SURFACE, 0), 0.0, 0.5)
			sound("penthouse_terrace_pour", Vector3(0, SURFACE, 0), -6.0, 0.7)
			fact("terrace_tub"))
	_run(false, true)


func capture() -> Variant:
	return jets


func restore(state: Variant) -> void:
	_run(bool(state), true)


func _run(now: bool, instant := false) -> void:
	jets = now
	_button.prompt = "Stop the jets" if now else "Start the jets"
	if now:
		_bubbles.play()
	else:
		_bubbles.stop()
	if instant:
		_froth = 1.0 if now else 0.0
	else:
		sound("button", BUTTON, -8.0)
	set_process(true)


func _process(delta: float) -> void:
	_froth = move_toward(_froth, 1.0 if jets else 0.0, delta * 0.8)
	_water.set_shader_parameter(&"froth", _froth)
	_water.set_shader_parameter(&"glow", 0.5 + _froth * 0.5)
	if _froth == (1.0 if jets else 0.0):
		set_process(false)
