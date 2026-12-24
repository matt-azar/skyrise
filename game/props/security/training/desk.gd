extends Prop
## A pupil's desk with a lid, and whatever its last owner left inside.

const LEFT: Array[String] = [
	"A comic: THE INVISIBLE GUARD, number 1. Every page is an empty hallway.",
	"Half a sandwich, labeled EVIDENCE.",
	"A note, folded small: he moved the chair again. pass it on",
	"A marble with a green eye in it. It rolls to face you.",
	"A mug. Nineteen inches of string are tied to the handle. One short.",
	"Carved in the wood: IVY WILL SIT HERE.",
]

@export var inside := 0

var is_open := false

var _lid: Node3D
var _handle: Interactable
var _look: Interactable


func _ready() -> void:
	remember()
	_lid = pivot(Vector3(0, 0.742, 0.23))
	rounded(Vector3(0.66, 0.022, 0.46), 0.005, Vector3(0, 0.011, -0.23), "#8a6038 r0.4", _lid)
	_thing()
	_look = handle("Look inside", Vector3(0.5, 0.1, 0.34), Vector3(0, 0.7, 0), func(_player: Player) -> void:
		Captions.say(self, LEFT[inside % LEFT.size()]))
	_handle = handle("", Vector3(0.66, 0.05, 0.46), Vector3(0, 0.025, -0.23), func(_player: Player) -> void:
		is_open = not is_open
		sound("security_training_lid", Vector3(0, 0.75, 0), -8.0, 1.1 if is_open else 0.9)
		_show(0.35), _lid)
	_show()


func _thing() -> void:
	var at := Vector3(0.05, 0.668, 0.0)
	match inside % LEFT.size():
		0:
			box(Vector3(0.17, 0.004, 0.24), at, "#b84a34 r0.7").rotation.y = 0.2
			box(Vector3(0.13, 0.001, 0.07), at + Vector3(0, 0.003, 0.06), "#e8dcb8 r0.7").rotation.y = 0.2
		1:
			var bread := part(Shapes.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.11, 0), Vector2(0, 0.11)]), 0.035, Blocks.material("#d8b478 r0.95")), at + Vector3(0, 0.016, 0.05))
			bread.rotation.x = -PI / 2.0
			box(Vector3(0.05, 0.001, 0.03), at + Vector3(0.09, 0, 0.09), "#e8e0c6 r0.8")
		2:
			box(Vector3(0.05, 0.008, 0.04), at, "#e8e0c6 r0.8").rotation.y = 0.5
		3:
			ball(0.015, at + Vector3(0, 0.014, 0), "#cfe4dc r0.05 m0.1")
			ball(0.007, at + Vector3(0, 0.018, -0.009), "#2f7a5a r0.1")
		4:
			lathe([Vector2(0.03, 0), Vector2(0.034, 0.003), Vector2(0.034, 0.066), Vector2(0.03, 0.066), Vector2(0.03, 0.005), Vector2(0, 0.005)], at, "#3f6b5c r0.25")
			tube([at + Vector3(0.04, 0.003, 0), at + Vector3(0.1, 0.002, 0.06), at + Vector3(0.02, 0.002, 0.1), at + Vector3(-0.1, 0.002, 0.05), at + Vector3(-0.16, 0.002, -0.08)], 0.0015, "#c9b890 r0.9")
		5:
			var carved := words("IVY WILL SIT HERE", 0.045, Vector3(0, 0.668, 0.0), Color("3a2414"), "hand")
			carved.rotation = Vector3(-PI / 2.0, PI, 0)


func _show(seconds := 0.0) -> void:
	_handle.prompt = "Shut the desk" if is_open else "Open the desk"
	_look.enabled = is_open
	var turn := deg_to_rad(68.0) if is_open else 0.0
	if seconds > 0.0:
		create_tween().tween_property(_lid, "rotation:x", turn, seconds).set_trans(Tween.TRANS_SINE)
	else:
		_lid.rotation.x = turn


func capture() -> bool:
	return is_open


func restore(state: Variant) -> void:
	is_open = bool(state)
	_show()
