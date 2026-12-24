class_name MobyBowerMeasures
extends Prop
## The places on the skeleton where the green rod can be laid, and what it says.
## Every figure and sentence is Ishmael's.

## A figure was taken.
signal taken(id: String)

const GROUP := &"moby_bower_measures"
const ROD := "moby_bower_rod"
const ENOUGH := 5 ## Figures before the log has it.
## Where, what to call it, what goes on the arm and the book's own words.
const PLACES: Dictionary[String, Array] = {
	"length": [Vector3(-6.85, 1.28, 0.32), "the whole length", "Length 72 ft.", "“In length, the Sperm Whale’s skeleton at Tranque measured seventy-two feet”"],
	"skull": [Vector3(-4.75, 1.2, 1.12), "the skull", "Skull & jaw 20 ft.", "“his skull and jaw comprised some twenty feet, leaving some fifty feet of plain back-bone”"],
	"first": [Vector3(-2.2, 1.55, 0.72), "the first rib", "1st rib 6 ft., nearly", "“The first, to begin from the neck, was nearly six feet long”"],
	"fifth": [Vector3(-0.52, 1.45, 1.18), "the fifth rib", "5th rib 8 ft. & some in.", "“the climax of the fifth, or one of the middle ribs, which measured eight feet and some inches”"],
	"tenth": [Vector3(1.55, 1.75, 0.86), "the tenth rib", "10th rib 5 ft. & some in.", "“the tenth and last only spanned five feet and some inches”"],
	"ribs": [Vector3(0.5, 1.4, -1.12), "the ribs, by counting", "Ribs 10 a side", "“The ribs were ten on a side.”"],
	"spine": [Vector3(3.35, 2.2, 0.05), "the back-bone, by counting", "Vertebrae 40 & odd", "“There are forty and odd vertebræ in all, which in the skeleton are not locked together.”"],
	"largest": [Vector3(2.35, 2.45, 0.0), "the largest vertebra", "Largest 3 ft. x 4", "“The largest, a middle one, is in width something less than three feet, and in depth more than four.”"],
	"smallest": [Vector3(7.25, 0.98, 0.95), "the smallest vertebra", "Smallest 2 in.", "“only two inches in width, and looks something like a white billiard-ball”"],
	"flukes": [Vector3(6.15, 1.45, 0.52), "where the flukes were", "Flukes: blank", "“and in place of the weighty and majestic, but boneless flukes, an utter blank!”"],
}

var found: Array[String] = []

var _rod: MeshInstance3D
var _priests: Voice


static func of(node: Node) -> MobyBowerMeasures:
	return node.get_tree().get_first_node_in_group(GROUP) as MobyBowerMeasures if node.is_inside_tree() else null


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	remember()
	for id: String in PLACES:
		var size := Vector3(0.34, 0.5, 0.34)
		if id == "spine" or id == "largest":
			size = Vector3(0.5, 0.45, 0.6)
		handle("Measure " + String(PLACES[id][1]), size, PLACES[id][0], _measure.bind(id)).name = id.to_pascal_case()
	_rod = MobyBower.add(self, "green/rod", MobyBower.sunny("leaf", self, {"glow": 1.6}))
	_rod.hide()
	_priests = Voice.add_to(self, Vector3(-4.0, 2.2, 0.0), -2.0)
	_priests.earshot = 14.0


func _measure(player: Player, id: String) -> void:
	if not Hands.has(self, ROD):
		sound("click", PLACES[id][0], -22.0, 0.7)
		Captions.say(self, "You will want something to measure with. There are green rods growing by the west door.", 4.0)
		return
	var at: Vector3 = PLACES[id][0]
	_lay(at, to_local(player.global_position))
	sound("moby_bower_rod", at, -8.0, randf_range(0.95, 1.05))
	Captions.say(self, PLACES[id][3], 6.0)
	if id in found:
		return
	found.append(id)
	taken.emit(id)
	fact("moby_bower_" + id)
	if found.size() == 1:
		get_tree().create_timer(6.5).timeout.connect(_object)
	elif found.size() == ENOUGH:
		get_tree().create_timer(6.5).timeout.connect(func() -> void: Pequod.enter(self, "bower"))


## Lays the rod along the bone for a moment.
func _lay(at: Vector3, from: Vector3) -> void:
	_rod.show()
	var side := (from - at) * Vector3(1, 0, 1)
	side = side.normalized() * 0.1 if side.length() > 0.01 else Vector3(0, 0, 0.1)
	var upright := at.y < 1.9 and absf(at.x) < 3.0
	_rod.rotation = Vector3(0, 0, 0.12) if upright else Vector3(0, 0, PI / 2.0)
	_rod.position = Vector3(at.x, 0.35, at.z) + side if upright else at + side + Vector3(0.9, 0, 0)
	var slide := create_tween()
	slide.tween_property(_rod, "position", _rod.position + (Vector3(0, 0.35, 0) if upright else Vector3(-0.35, 0, 0)), 0.9).set_trans(Tween.TRANS_SINE)
	slide.tween_interval(3.5)
	slide.tween_callback(_rod.hide)


## The priests, whom nobody sees, object from their arrow-slit in the skull.
func _object() -> void:
	if not is_inside_tree() or MobyBower.away(self) > 14.0:
		return
	for id: String in ["priests", "quarrel_1", "quarrel_2", "quarrel_3"]:
		if id != "priests":
			sound("moby_bower_yardsticks", Vector3(-4.0, 1.9, 0), -7.0, randf_range(0.9, 1.1))
		_priests.speak("moby_bower/" + id)
		await get_tree().create_timer(_priests._left + 0.5).timeout
		if not is_inside_tree():
			return


func capture() -> Dictionary:
	return {"found": found.duplicate()}


func restore(state: Dictionary) -> void:
	found.assign((state.get("found", []) as Array).filter(func(id: Variant) -> bool: return PLACES.has(String(id))))
	taken.emit("")
