class_name HospitalSurgeryCabinet
extends Prop
## A glazed instrument cabinet. Its doors open, and everything in it has a name and a
## few words to say for itself. `holds` names what is in it, four to a shelf.

const SHELVES: Array[float] = [1.56, 1.27, 0.98]

@export var holds := "retractor,towel_clip,needle_holder,mallet"

var is_open := false

var _doors: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _things: Array[Interactable] = []


func _ready() -> void:
	var still := pivot(Vector3.ZERO)
	var ids := holds.split(",")
	for i: int in ids.size():
		var id := ids[i]
		var shelf := i / 4
		var x := -0.36 + (i % 4) * 0.24
		var tool := HospitalSurgeryTools.make(id)
		tool.position = Vector3(x, SHELVES[shelf] + 0.024, -0.035)
		tool.rotation = Vector3(0.42, 0.0, 0.0) if id not in ["kidney", "funnel"] else Vector3(0, 0.3, 0)
		if id not in ["kidney", "funnel"]:
			tool.rotation = Vector3(0.0, 0.0, 0.0)
			tool.basis = Basis(Vector3.RIGHT, 0.95) * Basis(Vector3.UP, 0.5)
			tool.position.y += 0.03
		still.add_child(tool)
		HospitalSurgery.cut(still, [Vector2(-0.075, 0), Vector2(0.075, 0), Vector2(0.075, 0.022), Vector2(-0.075, 0.022)], 0.002, HospitalSurgery.PAPER, Vector3(x, SHELVES[shelf] + 0.002, 0.116))
		words(HospitalSurgeryTools.title(id), 0.0125, Vector3(x, SHELVES[shelf] + 0.013, 0.1182), HospitalSurgery.INK, "typed")
		_things.append(handle(HospitalSurgeryTools.title(id), Vector3(0.21, 0.2, 0.2), Vector3(x, SHELVES[shelf] + 0.09, 0.0), func(_player: Player) -> void:
			sound("clink", Vector3(x, SHELVES[shelf], 0), -18.0, 1.3)
			Captions.say(self, String(HospitalSurgeryTools.ABOUT[id][1]))))
	HospitalSurgery.weld(still)
	for side: float in [-1.0, 1.0]:
		var door := pivot(Vector3(side * 0.51, 1.35, 0.155))
		var frame := pivot(Vector3.ZERO, door)
		var way := -side
		for edge: float in [0.018, 0.487]:
			rounded(Vector3(0.03, 0.9, 0.022), 0.005, Vector3(way * edge, 0, 0), HospitalSurgery.ENAMEL, frame)
		for end: float in [-0.435, 0.435]:
			rounded(Vector3(0.5, 0.03, 0.022), 0.005, Vector3(way * 0.253, end, 0), HospitalSurgery.ENAMEL, frame)
		HospitalSurgery.bar(frame, [Vector3(way * 0.482, -0.06, 0.014), Vector3(way * 0.482, -0.055, 0.036), Vector3(way * 0.482, 0.055, 0.036), Vector3(way * 0.482, 0.06, 0.014)], 0.005, HospitalSurgery.STEEL)
		for end: float in [-0.35, 0.35]:
			HospitalSurgery.add(frame, Blocks.cylinder_mesh(Vector3(0.014, 0.07, 0.014), HospitalSurgery.STEEL), Vector3(0, end, 0.004))
		HospitalSurgery.weld(frame)
		box(Vector3(0.45, 0.85, 0.004), Vector3(way * 0.253, 0, 0), "glass", door)
		_doors.append(door)
		_handles.append(handle("", Vector3(0.5, 0.9, 0.05), Vector3(way * 0.253, 0, 0), func(_player: Player) -> void: swing(not is_open), door))
	HospitalSurgery.small_print(self)
	remember()
	swing(false, true)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	swing(bool(state), true)


func swing(now: bool, at_once := false) -> void:
	is_open = now
	for i: int in 2:
		var turned := (1.0 if i == 0 else -1.0) * (-1.95 if now else 0.0)
		_handles[i].prompt = "Close the cabinet" if now else "Open the cabinet"
		if at_once:
			_doors[i].rotation.y = turned
		else:
			create_tween().tween_property(_doors[i], "rotation:y", turned, 0.55).set_trans(Tween.TRANS_SINE)
	for thing: Interactable in _things:
		thing.collision_layer = Interactable.LAYER if now else 0
	if not at_once:
		sound("bowling_glass_door", Vector3(0, 1.3, 0.2), -10.0)
