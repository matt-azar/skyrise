class_name LibRareFrames
extends Prop
## Eight small frames for the initials made at the illuminator's desk. What hangs
## in them is Lanthorn.memory.gilded: a list with an entry, or null, for each.
## The front of the frames is +Z.

const GROUP := &"lib_rare_frames"
const FRAMES := 8
const SIDE := 0.26
const STEP := Vector2(0.38, 0.4)

var _sheets: Array[MeshInstance3D] = []
var _holds: Array[Interactable] = []


func _ready() -> void:
	add_to_group(GROUP)
	for i: int in FRAMES:
		var at := place(i)
		var plane := PlaneMesh.new()
		plane.size = Vector2.ONE * SIDE
		plane.orientation = PlaneMesh.FACE_Z
		var sheet := part(plane, at + Vector3(0, 0, 0.022))
		sheet.visibility_range_end = 0.0
		sheet.visible = false
		_sheets.append(sheet)
		_holds.append(handle("An empty frame", Vector3(SIDE + 0.06, SIDE + 0.06, 0.05), at + Vector3(0, 0, 0.02), _use.bind(i)))
	FloorManager.when_complete(refresh)
	var library := Lanthorn.of(self)
	if library != null:
		library.restored.connect(refresh)


func place(i: int) -> Vector3:
	return Vector3((i % 4 - 1.5) * STEP.x, (0.5 - i / 4) * STEP.y, 0)


## What hangs here, from the first frame to the last.
func hung() -> Array:
	var library := Lanthorn.of(self)
	if library == null:
		return []
	var list: Array = library.memory.get_or_add("gilded", [])
	while list.size() < FRAMES:
		list.append(null)
	return list


## Hangs an initial in the first empty frame. When all are full, the first one goes.
func add(state: Dictionary) -> int:
	var list := hung()
	if list.is_empty():
		return -1
	var spot := list.find(null)
	if spot < 0:
		list.pop_front()
		list.append(state)
		spot = FRAMES - 1
		Captions.say(self, "It hangs in the last frame. The oldest has gone to the drawer, where Miss Sorrel looks at it.", 5.0)
	else:
		list[spot] = state
		Captions.say(self, "It hangs by the light table, behind glass that isn't there.", 4.0)
	refresh()
	return spot


func refresh() -> void:
	if not is_inside_tree():
		return
	var list := hung()
	for i: int in FRAMES:
		var state: Variant = list[i] if i < list.size() else null
		_sheets[i].visible = state != null
		_holds[i].prompt = "An empty frame" if state == null else "Take down the %s" % (state as Dictionary).letter
		if state != null:
			var initial := LibRareInitial.new()
			initial.from_state(state)
			_sheets[i].material_override = initial.material(0.18)


func _use(player: Player, i: int) -> void:
	var list := hung()
	var hands := Hands.of(player)
	var carries := hands.item != null and hands.item.id == &"rare_initial"
	if list[i] == null:
		if carries:
			list[i] = hands.item.data.state
			hands.discard()
			sound("lib_rare_click", place(i), -12.0)
			refresh()
		else:
			Captions.say(self, "It is waiting for a letter. The desk is under the middle window.", 3.0)
		return
	var state: Dictionary = list[i]
	list[i] = hands.item.data.state if carries else null
	if carries:
		hands.discard()
	hands.take(sheet(state))
	sound("lib_rare_parchment", place(i), -10.0, 1.2)
	refresh()


## An initial to carry about and look at.
func sheet(state: Dictionary) -> Held:
	var held := Held.new(&"rare_initial", "The letter %s" % state.letter, Vector3(SIDE, 0.004, SIDE))
	held.data = {"state": state}
	held.pose = Transform3D(Basis.from_euler(Vector3(deg_to_rad(62), deg_to_rad(-8), 0)), Vector3(0.17, -0.13, -0.42))
	var initial := LibRareInitial.new()
	initial.from_state(state)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * SIDE
	var front := MeshInstance3D.new()
	front.mesh = plane
	front.material_override = initial.material(0.2)
	front.position.y = 0.002
	held.add_child(front)
	var back := MeshInstance3D.new()
	back.mesh = Blocks.box_mesh(Vector3(SIDE, 0.002, SIDE), "#ddd1b0 r0.95")
	held.add_child(back)
	return held
