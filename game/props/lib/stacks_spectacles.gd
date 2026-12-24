class_name LibStacksSpectacles
extends Prop
## Mr. Pym's spectacles, folded on his desk. They can be borrowed.

const LOOKS: Array[String] = ["Every spine is a little crooked. You can't stop seeing it.", "The label at the end of the row is a quarter inch too low.",
	"There is a comma missing somewhere on this floor.", "Everything is smaller, sharper and slightly wrong."]

var is_here := true

var _shown: Node3D
var _hold: Interactable
var _next := 0


func _ready() -> void:
	remember()
	_shown = pivot(Vector3.ZERO)
	_draw(_shown)
	_hold = handle("Borrow the spectacles", Vector3(0.18, 0.06, 0.14), Vector3(0, 0.03, 0), _use)


func _draw(parent: Node3D) -> void:
	var pieces: Array[Array] = []
	for side: float in [-1.0, 1.0]:
		var ring: Array[Vector3] = []
		for i: int in 17:
			ring.append(Vector3(side * 0.033 + cos(TAU * i / 16.0) * 0.023, 0.021 + sin(TAU * i / 16.0) * 0.02, 0))
		pieces.append([Shapes.tube(PackedVector3Array(ring), 0.0014, Blocks.material("lib_brass_loose"), 5), Vector3.ZERO])
		pieces.append([Shapes.tube(PackedVector3Array([Vector3(side * 0.056, 0.027, 0), Vector3(side * 0.059, 0.025, -0.05), Vector3(side * 0.055, 0.015, -0.1), Vector3(side * 0.05, 0.002, -0.115)]), 0.0012, Blocks.material("lib_brass_loose"), 5), Vector3.ZERO])
	pieces.append([Shapes.tube(PackedVector3Array([Vector3(-0.011, 0.025, 0), Vector3(0, 0.031, 0), Vector3(0.011, 0.025, 0)]), 0.0014, Blocks.material("lib_brass_loose"), 5), Vector3.ZERO])
	part(Ironwork.join(pieces, "lib_stacks_spectacles"), Vector3.ZERO, parent)
	for side: float in [-1.0, 1.0]:
		var glass := cylinder(0.021, 0.001, Vector3(side * 0.033, 0.021, 0), "#dfe9ea r0.05 a0.22", parent)
		glass.rotation.x = PI / 2.0


func _use(player: Player) -> void:
	var held := Hands.of(player).item
	if is_here:
		var pair := Held.new(&"pym_spectacles", "Mr. Pym's spectacles", Vector3(0.14, 0.05, 0.12))
		_draw(pair)
		pair.verb = "Look through them"
		pair.on_use = func(by: Player) -> void:
			Captions.say(by, LOOKS[_next % LOOKS.size()])
			_next += 1
		_show(false)
		Hands.of(player).take(pair)
	elif held != null and held.id == &"pym_spectacles":
		Hands.of(player).discard()
		_show(true)
	else:
		Captions.say(self, "A clean shape in the dust, the size of a pair of spectacles.")


func _show(here: bool) -> void:
	is_here = here
	_shown.visible = here
	_hold.prompt = "Borrow the spectacles" if here else "Mr. Pym's spectacles go here"


## They are always back in the morning.
func capture() -> Variant:
	return _next


func restore(state: Variant) -> void:
	_next = int(state)
