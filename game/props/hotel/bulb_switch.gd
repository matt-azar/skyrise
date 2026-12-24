extends Prop
## Bulbs with one switch, such as around a dressing mirror, or the ghost light.

@export_enum("vanity", "ghost") var sort := "vanity"

const FINDS: Array[Array] = [
	["#c03040 r0.3", "Lipstick, worn down to the metal."],
	["#e8e0d0 r0.8", "False eyelashes, blinking a little in the draft."],
	["", "Empty, and very clean."],
	["#c8a050 r0.3 m0.7", "A stopwatch. It is running."],
	["#2a3a6a r0.6", "A telegram: BREAK A LEG. It doesn't say whose."],
	["#f0e8d8 r0.5", "Spare bulbs. One is warm."],
	["#5a8a6a r0.6", "Someone's lucky charm. They went on without it."],
]

var is_on := true

var _glass: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _switch: Interactable


func _ready() -> void:
	remember()
	var ghost := sort == "ghost"
	if ghost:
		_glass.append(ball(0.05, Vector3(0, 1.72, 0), "#fff0c8"))
	else:
		for i: int in 5:
			for x: float in [-0.44, 0.44]:
				_glass.append(ball(0.034, Vector3(x, 0.92 + i * 0.2, -0.17), "#fff0c8"))
		for x: float in [-0.22, 0.0, 0.22]:
			_glass.append(ball(0.034, Vector3(x, 1.79, -0.17), "#fff0c8"))
	var switch_at := Vector3(0, 1.25, 0) if ghost else Vector3(0.6, 0.95, -0.17)
	_light = lamp(Vector3(0, 1.72, 0) if ghost else Vector3(0, 1.5, 0.15), Color(1, 0.83, 0.6), 1.1, 3.8 if ghost else 2.6)
	_switch = handle("", Vector3(0.16, 0.5, 0.16) if ghost else Vector3(0.12, 0.14, 0.1), switch_at, func(_player: Player) -> void:
		is_on = not is_on
		sound("switch", switch_at, -8.0)
		_show())
	if not ghost:
		for i: int in 6:
			_add_drawer(i)
	_show()


func capture() -> Variant:
	return is_on


func restore(state: Variant) -> void:
	is_on = bool(state)
	_show()


func _show() -> void:
	_light.visible = is_on
	_switch.prompt = ("Turn off " if is_on else "Turn on ") + ("the ghost light" if sort == "ghost" else "the mirror lights")
	for bulb: MeshInstance3D in _glass:
		bulb.material_override = Blocks.material("#ffe2a8 g2.4" if is_on else "#dcd4c0 r0.2")


func _add_drawer(which: int) -> void:
	var home := Vector3(-0.45 if which < 3 else 0.45, 0.235 + (which % 3) * 0.195, 0.21)
	var drawer := pivot(home)
	box(Vector3(0.3, 0.17, 0.02), Vector3(0, 0, 0.012), "#6a4226 r0.4", drawer)
	box(Vector3(0.27, 0.008, 0.3), Vector3(0, -0.07, -0.145), "hotel_velvet_red", drawer)
	for x: float in [-0.135, 0.135]:
		box(Vector3(0.008, 0.1, 0.3), Vector3(x, -0.02, -0.145), "#4a2a18 r0.5", drawer)
	ball(0.013, Vector3(0, 0, 0.03), "hotel_gold", drawer)
	var find: Array = FINDS[(which + absi(hash(name))) % FINDS.size()]
	if not String(find[0]).is_empty():
		rounded(Vector3(0.09, 0.03, 0.06), 0.012, Vector3(0.02, -0.05, -0.1), find[0], drawer)
	var pull := Interactable.new()
	drawer.add_child(pull)
	pull.prompt = "Open the drawer"
	Blocks.add_shape(pull, "Shape", Vector3(0.3, 0.17, 0.06), Vector3(0, 0, 0.02))
	pull.used.connect(func(_player: Player) -> void:
		var opening := drawer.position.z < home.z + 0.1
		pull.prompt = "Close the drawer" if opening else "Open the drawer"
		sound("click", home, -10.0, 0.6)
		create_tween().tween_property(drawer, "position:z", home.z + (0.24 if opening else 0.0), 0.35).set_trans(Tween.TRANS_SINE)
		if opening:
			Captions.say(self, find[1]))
