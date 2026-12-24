extends Prop
## The alert board: a lever and four lamps. Every notch but one is a color.

const STATES: Array[Array] = [["ALL CLEAR", "#eaf2ea", "All clear. It has been for years."], ["YELLOW", "#ffc83c", "Yellow. Wash your hands and find your aunt."], ["RED", "#ff4a30", "Red. Shut the door."], ["NOBODY", "#5a7cff", "This lamp was not on the drawing."]]

var state := 0

var _lever: Node3D
var _lamps: Array[MeshInstance3D] = []
var _light: OmniLight3D


func _ready() -> void:
	remember()
	rounded(Vector3(0.7, 0.9, 0.08), 0.015, Vector3(0, 0, 0.04), "#6d7a6c r0.45 m0.2")
	box(Vector3(0.6, 0.09, 0.004), Vector3(0, 0.37, 0.082), "#e2b834 r0.6")
	box(Vector3(0.05, 0.6, 0.01), Vector3(-0.22, -0.05, 0.081), "#16171a r0.6")
	BarMesh.merge(self)
	words("ALERT", 0.07, Vector3(0, 0.37, 0.086), Color("1c1e1e"), "sign")
	for i: int in 4:
		var y := 0.2 - i * 0.165
		var bulb := cylinder(0.045, 0.03, Vector3(0.0, y, 0.09), "%s r0.3 g2.2" % STATES[i][1])
		bulb.rotation.x = PI / 2.0
		_lamps.append(bulb)
		var label := words(STATES[i][0], 0.04, Vector3(0.075, y, 0.083), Color("f0ead2"), "sign")
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_lever = pivot(Vector3(-0.22, 0, 0.08))
	box(Vector3(0.03, 0.03, 0.12), Vector3(0, 0, 0.06), "steel", _lever)
	ball(0.03, Vector3(0, 0, 0.13), "#c23a2c r0.35", _lever)
	_light = lamp(Vector3(0, 0, 0.6), Color.WHITE, 0.7, 4.0)
	handle("Throw the lever", Vector3(0.7, 0.9, 0.2), Vector3(0, 0, 0.1), func(_player: Player) -> void:
		state = (state + 1) % 4
		sound("alarm_lever", _lever.position, -8.0)
		sound("vault_chime", Vector3(0, 0.4, 0.1), -10.0, [1.0, 1.1, 0.8, 0.5][state])
		Captions.say(self, String(STATES[state][2]))
		_show())
	Basement.of(self).power_changed.connect(func(_on: bool) -> void: _show())
	_show()


func capture() -> Variant:
	return state


func restore(saved: Variant) -> void:
	state = int(saved) % 4
	_show()


func _show() -> void:
	var on := Basement.of(self).power()
	for i: int in 4:
		_lamps[i].material_override = null if on and i == state else Blocks.material("#3a3d38 r0.4")
	_light.visible = on
	_light.light_color = Color(String(STATES[state][1]))
	_lever.position.y = 0.2 - state * 0.165
