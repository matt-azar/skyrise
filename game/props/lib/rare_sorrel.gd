extends Prop
## Miss Sorrel's desk: a drawer of white gloves, a bell that makes no sound, and
## what she thinks of both.

const TOP := 0.77
const RINGS: Array[String] = [
	"The bell makes no sound at all.",
	"Nothing. Though somewhere behind the cases, a chair has been pushed back.",
	"A card has been turned over beside it: “Once is enough. I heard you before you rang.”",
]

var open := false
var worn := false
var rung := 0

var _drawer: Node3D
var _drawer_handle: Interactable
var _gloves: Node3D
var _gloves_handle: Interactable
var _bell: Node3D
var _knob: Node3D
var _card: Label3D


func _ready() -> void:
	remember()
	_drawer = pivot(Vector3(0.36, 0.64, 0.02))
	var wood := "lib_oak_loose"
	part(Ironwork.join([[Ironwork.box(Vector3(0.4, 0.13, 0.02), 0.003, wood), Vector3(0, 0, 0.27)], [Ironwork.box(Vector3(0.37, 0.01, 0.46), 0.0, "#22355c r0.9"), Vector3(0, -0.05, 0.03)], [Ironwork.box(Vector3(0.01, 0.09, 0.46), 0.0, wood), Vector3(-0.18, -0.01, 0.03)],
		[Ironwork.box(Vector3(0.01, 0.09, 0.46), 0.0, wood), Vector3(0.18, -0.01, 0.03)], [Shapes.sphere(Vector3(0.03, 0.03, 0.03), Blocks.material("lib_brass_loose"), 12), Vector3(0, 0, 0.292)]]), Vector3.ZERO, _drawer)
	_drawer_handle = handle("Open the drawer", Vector3(0.4, 0.13, 0.05), Vector3(0, 0, 0.28), _pull, _drawer)
	_gloves = pivot(Vector3(0, -0.043, 0.12), _drawer)
	part(_pair(), Vector3.ZERO, _gloves)
	_gloves_handle = handle("Put on the white gloves", Vector3(0.28, 0.05, 0.22), Vector3(0, 0.03, 0), _wear, _gloves)
	# The bell
	var brass := "lib_brass_loose"
	_bell = pivot(Vector3(-0.3, TOP, 0.12))
	part(Ironwork.join([[Ironwork.spun([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.045, 0.012), Vector2(0, 0.012)], "#1b1a19 r0.4"), Vector3.ZERO], [Ironwork.spun([Vector2(0.041, 0.016), Vector2(0.042, 0.019), Vector2(0.036, 0.036), Vector2(0.02, 0.05), Vector2(0, 0.054)], brass, 28), Vector3.ZERO]]), Vector3.ZERO, _bell)
	_knob = pivot(Vector3(0, 0.054, 0), _bell)
	part(Ironwork.join([[Ironwork.rod(Vector3(0, -0.004, 0), Vector3(0, 0.012, 0), 0.003, brass), Vector3.ZERO], [Shapes.sphere(Vector3(0.017, 0.01, 0.017), Blocks.material(brass), 12), Vector3(0, 0.014, 0)]]), Vector3.ZERO, _knob)
	handle("Ring for Miss Sorrel", Vector3(0.12, 0.1, 0.12), Vector3(0, 0.04, 0), _ring, _bell)
	var stand := pivot(Vector3(-0.12, TOP + 0.05, 0.1))
	stand.rotation.x = deg_to_rad(-14)
	part(Ironwork.box(Vector3(0.15, 0.1, 0.003), 0.0, "#e4d9bd r0.95 g0.05"), Vector3.ZERO, stand)
	_card = words("", 0.0125, Vector3(0, 0, 0.0025), Color("2a2018"), "serif_italic", stand)
	_card.width = 0.135 / _card.pixel_size
	_card.autowrap_mode = TextServer.AUTOWRAP_WORD
	_card.visibility_range_end = 5.0
	_show()


func capture() -> Dictionary:
	return {"open": open, "worn": worn, "rung": rung}


func restore(state: Dictionary) -> void:
	open = bool(state.get("open", false))
	worn = bool(state.get("worn", false))
	rung = int(state.get("rung", 0))
	_show()


func _show() -> void:
	_drawer.position.z = 0.02 + (0.27 if open else 0.0)
	_drawer_handle.prompt = "Close the drawer" if open else "Open the drawer"
	_gloves.visible = not worn
	_gloves_handle.prompt = "Put on the white gloves" if not worn else "Put the gloves back"
	_card.text = "Please ring. I shall hear it." if rung < RINGS.size() else "Once is enough. I heard you before you rang."


func _pull(_player: Player) -> void:
	open = not open
	sound("lib_rare_drawer", _drawer.position, -8.0, 1.0 if open else 0.9)
	var slide := create_tween().set_trans(Tween.TRANS_SINE)
	slide.tween_property(_drawer, "position:z", 0.02 + (0.27 if open else 0.0), 0.45)
	_drawer_handle.prompt = "Close the drawer" if open else "Open the drawer"


func _wear(_player: Player) -> void:
	worn = not worn
	sound("lib_rare_parchment", _drawer.position, -18.0, 0.7)
	Captions.say(self, "A note under them: “Clean dry hands are better. Gloves can't feel a tear coming. I keep these for photographers.”" if worn else "Off again. Now wash your hands, dry them, and touch things as if they were asleep.", 6.0)
	_show()


func _ring(_player: Player) -> void:
	rung += 1
	var press := create_tween()
	press.tween_property(_knob, "position:y", 0.049, 0.05)
	press.tween_property(_knob, "position:y", 0.054, 0.12)
	Captions.say(self, RINGS[mini(rung, RINGS.size()) - 1], 4.0)
	_show()


## Two cotton gloves, flat, one on the other.
func _pair() -> ArrayMesh:
	var white := "#eeeae0 r0.95"
	var pieces: Array[Array] = []
	for side: int in [-1, 1]:
		var place := Transform3D(Basis(Vector3.UP, side * 0.25), Vector3(side * 0.055, 0.006, 0))
		pieces.append([Shapes.sphere(Vector3(0.082, 0.014, 0.1), Blocks.material(white), 14), place])
		pieces.append([Ironwork.box(Vector3(0.064, 0.012, 0.07), 0.004, white), place * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.06))])
		for i: int in 4:
			var x := (i - 1.5) * 0.0195
			var long: float = [0.055, 0.07, 0.074, 0.06][i if side > 0 else 3 - i]
			pieces.append([Ironwork.rod(Vector3(x, 0, -0.03), Vector3(x * 1.15, 0, -0.045 - long), 0.0078, white), place])
		pieces.append([Ironwork.rod(Vector3(-side * 0.03, 0, 0.01), Vector3(-side * 0.066, 0, -0.035), 0.0085, white), place])
	return Ironwork.join(pieces)
