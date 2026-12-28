extends Prop
## A walnut credenza with four doors. What is inside exists only while one is open.

const WIDE := 0.594
const HIGH := 0.6
const FACE := 0.241

var _open := 0 # A bit for each door.
var _hinges: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _insides: Array[Node3D] = []
var _taken := {}


func _ready() -> void:
	remember()
	for i: int in 4:
		# The doors open in pairs, away from each other.
		var side := -1.0 if i % 2 == 0 else 1.0
		var hinge := pivot(Vector3(-0.9 + i * 0.6 + side * 0.297, 0.39, FACE - 0.012))
		OfficeItems.add(hinge, OfficeItems.shared("credenza door %d" % (i % 2), _door.bind(-side)))
		_hinges.append(hinge)
		_insides.append(null)
		_handles.append(handle("Open the cabinet", Vector3(WIDE, HIGH, 0.05), Vector3(-side * WIDE / 2.0, 0, 0), func(_player: Player) -> void:
			_swing(i, not is_open(i)), hinge))


func is_open(door: int) -> bool:
	return _open & (1 << door) != 0


func capture() -> Variant:
	return _open


func restore(state: Variant) -> void:
	for i: int in 4:
		_swing(i, int(state) & (1 << i) != 0, true)


func _door(way: float) -> Mesh:
	var panel := Blocks.rounded_mesh(Vector3(WIDE, HIGH, 0.022), 0.003, "wood")
	panel.surface_set_material(0, OfficeItems.moving("wood"))
	var field := Blocks.rounded_mesh(Vector3(WIDE - 0.11, HIGH - 0.11, 0.008), 0.003, "wood")
	field.surface_set_material(0, OfficeItems.moving("wood"))
	var rail := Blocks.rounded_mesh(Vector3(WIDE - 0.09, 0.009, 0.01), 0.003, "wood")
	rail.surface_set_material(0, OfficeItems.moving("#3a2214 r0.45"))
	var stile := Blocks.rounded_mesh(Vector3(0.009, HIGH - 0.09, 0.01), 0.003, "wood")
	stile.surface_set_material(0, OfficeItems.moving("#3a2214 r0.45"))
	return OfficeItems.merge([
		[panel, OfficeItems.at(way * WIDE / 2.0, 0, 0)],
		# A raised field in a moulding
		[field, OfficeItems.at(way * WIDE / 2.0, 0, 0.011)],
		[rail, OfficeItems.at(way * WIDE / 2.0, (HIGH - 0.1) / 2.0, 0.012)],
		[rail, OfficeItems.at(way * WIDE / 2.0, -(HIGH - 0.1) / 2.0, 0.012)],
		[stile, OfficeItems.at(way * 0.05, 0, 0.012)],
		[stile, OfficeItems.at(way * (WIDE - 0.05), 0, 0.012)],
		[Blocks.rounded_mesh(Vector3(0.012, 0.12, 0.018), 0.004, "metal"), OfficeItems.at(way * (WIDE - 0.028), 0.03, 0.022)],
	])


func _swing(door: int, out: bool, instant := false) -> void:
	if out == is_open(door):
		return
	_open ^= 1 << door
	_handles[door].prompt = "Close the cabinet" if out else "Open the cabinet"
	if out and _insides[door] == null:
		_insides[door] = pivot(Vector3(-0.9 + door * 0.6, 0.09, 0))
		_fill(door, _insides[door])
	var turn := (-1.0 if door % 2 == 0 else 1.0) * (deg_to_rad(108 if door == 0 or door == 3 else 86) if out else 0.0)
	if instant:
		_hinges[door].rotation.y = turn
		_tidy(door)
		return
	sound("door_open" if out else "door_close", _hinges[door].position, -16.0, 1.5)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_hinges[door], "rotation:y", turn, 0.4)
	tween.tween_callback(_tidy.bind(door))


func _tidy(door: int) -> void:
	if not is_open(door) and _insides[door] != null:
		_insides[door].queue_free()
		_insides[door] = null


func _fill(door: int, inside: Node3D) -> void:
	match door:
		0:
			OfficeItems.add(inside, OfficeItems.shared("credenza binders", func() -> Mesh:
				var parts: Array = []
				for i: int in 8:
					parts.append([Blocks.rounded_mesh(Vector3(0.055, 0.29, 0.24), 0.004, "#1f3350 r0.6"), OfficeItems.at(-0.22 + i * 0.058, 0.15, 0)])
					parts.append([Blocks.box_mesh(Vector3(0.036, 0.1, 0.002), "#efe8d6 r0.8"), OfficeItems.at(-0.22 + i * 0.058, 0.2, 0.121)])
				return OfficeItems.merge(parts)))
			for i: int in 8:
				words(str(1987 + i * 5), 0.017, Vector3(-0.22 + i * 0.058, 0.2, 0.1235), Color("2a2622"), "typed", inside)
		1:
			_paper("office_machines/annual_report", Vector3(-0.08, 0.02, 0.08), inside)
			OfficeItems.add(inside, OfficeItems.shared("credenza boxes", func() -> Mesh:
				return OfficeItems.merge([
					[Blocks.rounded_mesh(Vector3(0.24, 0.012, 0.3), 0.003, "#1f3350 r0.6"), OfficeItems.at(-0.08, 0.007, 0.06)],
					[Blocks.rounded_mesh(Vector3(0.2, 0.14, 0.3), 0.004, "#8c8f8c r0.8"), OfficeItems.at(0.16, 0.071, 0.02)],
					[Blocks.rounded_mesh(Vector3(0.21, 0.035, 0.31), 0.004, "#1c1d20 r0.7"), OfficeItems.at(0.16, 0.155, 0.02)],
				])))
		2:
			var amber := Blocks.material("#a8641c r0.08 a0.8")
			var clear := Blocks.material("#e4eef2 r0.03 a0.35")
			OfficeItems.add(inside, Blocks.rounded_mesh(Vector3(0.4, 0.012, 0.24), 0.004, "chrome"), OfficeItems.at(0, 0.008, 0.06))
			OfficeItems.add(inside, OfficeItems.model(OfficeItems.FINDS, "Whiskey"), OfficeItems.at(-0.11, 0.014, 0.05)).material_override = amber
			OfficeItems.add(inside, OfficeItems.model(OfficeItems.FINDS, "Decanter"), OfficeItems.at(-0.11, 0.014, 0.05)).material_override = clear
			for i: int in 2:
				_item("whiskey_glass", "glass%d" % i, Vector3(0.03 + i * 0.1, 0.014, 0.07), inside)
		3:
			_item("left_shoe", "shoe", Vector3(-0.1, 0.0, 0.05), inside)
			_paper("office_machines/turned_photo", Vector3(0.14, 0.004, 0.06), inside)


func _item(id: String, key: String, at: Vector3, inside: Node3D) -> void:
	if _taken.has(key):
		return
	var held := OfficeItems.make(id)
	var place := pivot(at, inside)
	place.add_child(held)
	Blocks.light_from_probes(place)
	handle("Take " + held.title.to_lower(), held.size, Vector3(0, held.size.y / 2.0, 0), func(player: Player) -> void:
		_taken[key] = true
		Hands.of(player).take(held)
		place.queue_free(), place)


func _paper(id: String, at: Vector3, inside: Node3D) -> void:
	if _taken.has(id):
		return
	var paper := PrintedForm.new()
	paper.name = "Paper"
	paper.text = id
	paper.position = at
	paper.taken.connect(func() -> void: _taken[id] = true)
	inside.add_child(paper)
