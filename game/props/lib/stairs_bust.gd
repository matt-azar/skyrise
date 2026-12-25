extends Prop
## A bust on a pedestal whose top turns, a little at each touch.

const TOP := 1.03
const STEP := PI / 6.0
const BUSTS := {
	"keller": {"scene": "res://art/models/lib_bust_keller/lib_bust_keller.gltf", "words": "HELEN KELLER", "say": "Helen Keller. Onorio Ruotolo, 1916."},
	"lincoln": {"scene": "res://art/models/lib_bust_lincoln/lib_bust_lincoln.gltf", "words": "A. LINCOLN", "say": "Life mask of Abraham Lincoln. Leonard Wells Volk, 1860."},
	"unknown": {"scene": "res://art/models/marble_bust_01/marble_bust_01.gltf", "words": "PORTRAIT BUST", "say": "Portrait bust in marble. The sculptor is not known."},
}

@export var who := "keller"

var steps := 0

var _turning: Node3D
var _tween: Tween


func _ready() -> void:
	var about: Dictionary = BUSTS[who]
	_turning = pivot(Vector3(0, TOP, 0))
	var model := (load(about.scene) as PackedScene).instantiate() as Node3D
	_turning.add_child(model)
	Blocks.light_from_probes(model)
	if who == "keller": # The scan has no color of its own.
		for mesh: Node in model.find_children("*", "MeshInstance3D", true, false):
			(mesh as MeshInstance3D).material_override = Blocks.material("#b9ab8c r0.75")
	if who == "lincoln": # The scan lies on its back.
		model.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0).scaled(Vector3.ONE * 0.5), Vector3(0, 0.25, -0.1))
		rounded(Vector3(0.16, 0.1, 0.14), 0.012, Vector3(0, 0.05, 0), "#cbbf9f r0.7", _turning)
	var plate := words(about.words, 0.03, Vector3(0, 0.735, 0.178), Color("2a2018"), "serif_bold")
	plate.pixel_size = minf(plate.pixel_size, 0.21 / plate.font.get_string_size(about.words, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x)
	plate.visibility_range_end = 8.0
	handle("Turn the bust", Vector3(0.46, 0.66, 0.46), Vector3(0, TOP + 0.33, 0), _turn)
	handle("Read the plate", Vector3(0.34, 0.2, 0.08), Vector3(0, 0.73, 0.18), func(_player: Player) -> void: Captions.say(self, about.say, 5.0))
	remember()


func _turn(_player: Player) -> void:
	steps = (steps + 1) % 12
	sound("lib_stairs_grind", Vector3(0, TOP, 0), -14.0, randf_range(0.92, 1.05))
	if _tween != null:
		_tween.kill()
	var to := steps * STEP
	if to < _turning.rotation.y - 0.01:
		_turning.rotation.y -= TAU
	_tween = create_tween()
	_tween.tween_property(_turning, "rotation:y", to, 0.7).set_trans(Tween.TRANS_SINE)


func capture() -> Dictionary:
	return {"steps": steps}


func restore(state: Variant) -> void:
	steps = int((state as Dictionary).get("steps", 0)) % 12
	_turning.rotation.y = steps * STEP
