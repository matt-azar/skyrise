class_name LabFilesPorch
extends Prop
## The porch light. It has been on since 1947, and the switch is in the safe.

signal turned(on: bool)

const GROUP := &"lab_files_porch"

var is_on := true
var _paint: StandardMaterial3D


static func of(node: Node) -> LabFilesPorch:
	return node.get_tree().get_first_node_in_group(GROUP) as LabFilesPorch


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	ready.connect(LabFilesKit.letters.bind(self), CONNECT_ONE_SHOT)
	remember()
	var art := LabFilesArt.new()
	var iron := "#1d1c1a r0.45 m0.3"
	art.tube([Vector3(0, 0.03, 0.02), Vector3(0, 0.1, 0.08), Vector3(0, 0.1, 0.15), Vector3(0, 0.055, 0.16)], 0.009, iron, 8)
	art.lathe([Vector2(0.075, 0.0), Vector2(0.078, 0.006), Vector2(0.03, 0.045), Vector2(0.012, 0.055), Vector2(0.0, 0.055)], Vector3(0, 0.0, 0.16), iron, Vector3.ZERO, 6)
	art.lathe([Vector2(0.0, 0.0), Vector2(0.04, 0.0), Vector2(0.046, 0.012), Vector2(0.0, 0.012)], Vector3(0, -0.175, 0.16), iron, Vector3.ZERO, 6)
	for i: int in 6:
		var a := TAU * i / 6
		art.tube([Vector3(sin(a) * 0.042, -0.165, 0.16 + cos(a) * 0.042), Vector3(sin(a) * 0.066, 0.002, 0.16 + cos(a) * 0.066)], 0.004, iron, 5)
	art.text("THE FIRST ONE.  A.T.", 0.014, Vector3(0, -0.09, 0.0215), "#d9b766 r0.4", "typed")
	part(art.build(), Vector3.ZERO)
	_paint = LabFilesKit.own_paint(ball(0.032, Vector3(0, -0.09, 0.16), "#ffe0a8"), Color("ffd694"), 5.0)
	handle("Touch the lantern", Vector3(0.16, 0.26, 0.16), Vector3(0, -0.06, 0.16), func(_player: Player) -> void:
		Captions.say(self, "Warm. It has been on since 1947." if is_on else "Cold. There is a switch for it somewhere safe.")).name = "Lantern"
	_show()


func turn(on: bool) -> void:
	if on == is_on:
		return
	is_on = on
	_show()
	turned.emit(on)


func _show() -> void:
	_paint.emission_energy_multiplier = 5.0 if is_on else 0.0
	_paint.albedo_color = Color("ffd694") if is_on else Color("6e6a5e")


func capture() -> Variant:
	return is_on


func restore(state: Variant) -> void:
	is_on = bool(state)
	_show()
