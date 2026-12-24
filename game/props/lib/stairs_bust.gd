extends Prop
## A bust on a pedestal whose top turns, a little at each touch.

const TOP := 1.03
const STEP := PI / 6.0
const BUSTS := {
	"keller": {"scene": "res://art/models/lib_bust_keller/lib_bust_keller.gltf", "words": "HELEN KELLER", "say": "Helen Keller, by Onorio Ruotolo, 1916. She read with her hands and did not wait to be asked what she thought."},
	"lincoln": {"scene": "res://art/models/lib_bust_lincoln/lib_bust_lincoln.gltf", "words": "A. LINCOLN", "say": "Abraham Lincoln, by Leonard Wells Volk, 1860. Walked miles to borrow a book. Returned it."},
	"nobody": {"scene": "res://art/models/marble_bust_01/marble_bust_01.gltf", "words": "A READER", "say": "A reader. The name was on the box, and the box was thrown away."},
	"anonymous": {"scene": "res://art/models/rome_bust/rome_bust.glb", "words": "ANONYMOUS", "say": "Anonymous, author of more books than anybody. The veil was a condition."},
	"reserved": {"scene": "", "words": "RESERVED", "say": "Reserved. Nobody recalls for whom."},
}

@export var who := "keller"

var steps := 0

var _turning: Node3D
var _tween: Tween


func _ready() -> void:
	var about: Dictionary = BUSTS[who]
	_turning = pivot(Vector3(0, TOP, 0))
	if not String(about.scene).is_empty():
		var model := (load(about.scene) as PackedScene).instantiate() as Node3D
		_turning.add_child(model)
		Blocks.light_from_probes(model)
	else: # Only a ring in the dust, where something stood
		part(Shapes.lathe(PackedVector2Array([Vector2(0.105, 0), Vector2(0.112, 0.0015), Vector2(0.119, 0)]), Blocks.material("#d8d0ba r1")), Vector3(0, 0.0005, 0), _turning)
	var plate := words(about.words, 0.03, Vector3(0, 0.735, 0.178), Color("2a2018"), "serif_bold")
	plate.pixel_size = minf(plate.pixel_size, 0.21 / plate.font.get_string_size(about.words, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x)
	plate.visibility_range_end = 8.0
	handle("Turn the bust" if who != "reserved" else "Turn the empty stand", Vector3(0.46, 0.66, 0.46) if who != "reserved" else Vector3(0.44, 0.2, 0.44), Vector3(0, TOP + 0.33 if who != "reserved" else TOP + 0.02, 0), _turn)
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
