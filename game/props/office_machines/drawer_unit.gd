class_name DrawerUnit
extends Prop
## Furniture with drawers. Subclasses list theirs in `_drawers()`.
##
## While everything is shut, one mesh shared by every copy draws all the fronts.
## A drawer's box and contents exist only while it is open. One drawer in each
## column opens at a time, as in real cabinets that would tip over otherwise.

const SLIDE_SECONDS := 0.42

## A drawer as the subclass describes it. Measures are from the prop's origin.
class Drawer:
	var front := Vector3.ZERO ## Size of the face.
	var at := Vector3.ZERO ## Middle of the face when shut.
	var deep := 0.4
	var travel := 0.36
	var holds := "pens" ## "pens", "files" or "bulk".
	var column := 0
	var part := NodePath() ## The drawer of a downloaded model, if it has one.

	func _init(new_front: Vector3, new_at: Vector3, new_holds: String, new_column := 0) -> void:
		front = new_front
		at = new_at
		holds = new_holds
		column = new_column

var _specs: Array[Drawer] = []
var _sliders: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _insides: Array[Node3D] = []
var _tweens: Array[Tween] = []
var _faces: Array[MeshInstance3D] = []
var _open := 0 # A bit for each drawer.
var _taken := 0 # Finds taken since the floor was loaded.
var _all_shut: MeshInstance3D


## Override: the drawers, top to bottom.
func _drawers() -> Array[Drawer]:
	return []


## Override: what is in a drawer besides the usual, from data/office_machines.json.
func _find_in(_drawer: int) -> String:
	return ""


func _ready() -> void:
	remember()
	_specs = _drawers()
	for i: int in _specs.size():
		var spec := _specs[i]
		var slider := pivot(Vector3.ZERO)
		_sliders.append(slider)
		_insides.append(null)
		_tweens.append(null)
		_handles.append(handle("Open drawer", Vector3(spec.front.x, spec.front.y, 0.05), spec.at + Vector3(0, 0, 0.015),
				func(_player: Player) -> void: slide(i, not is_open(i)), slider))
	if _specs[0].part.is_empty():
		_all_shut = OfficeItems.add(self, OfficeItems.shared("fronts of " + String((get_script() as Script).resource_path), _merged_fronts))


func is_open(drawer: int) -> bool:
	return _open & (1 << drawer) != 0


func capture() -> Variant:
	return _open


func restore(state: Variant) -> void:
	for i: int in _specs.size():
		slide(i, int(state) & (1 << i) != 0, true)


func slide(drawer: int, out: bool, instant := false) -> void:
	if out == is_open(drawer):
		return
	var spec := _specs[drawer]
	if out:
		for other: int in _specs.size():
			if other != drawer and is_open(other) and _specs[other].column == spec.column:
				slide(other, false, instant)
		_open |= 1 << drawer
		_split()
		_fill(drawer)
	else:
		_open &= ~(1 << drawer)
	_handles[drawer].prompt = "Close drawer" if out else "Open drawer"
	if _tweens[drawer] != null:
		_tweens[drawer].kill()
	var goal := spec.travel if out else 0.0
	if instant:
		_move(goal, drawer)
		if not out:
			_empty(drawer)
		return
	sound("drawer_open" if out else "drawer_close", spec.at, -9.0, randf_range(0.94, 1.06) * (1.15 if spec.front.y < 0.2 else 0.95))
	var tween := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT if out else Tween.EASE_IN_OUT)
	tween.tween_method(_move.bind(drawer), _sliders[drawer].position.z, goal, SLIDE_SECONDS)
	if not out:
		tween.tween_callback(_empty.bind(drawer))
	_tweens[drawer] = tween


func _move(along: float, drawer: int) -> void:
	_sliders[drawer].position.z = along
	var spec := _specs[drawer]
	if not spec.part.is_empty():
		(get_node(spec.part) as Node3D).position.z = along


## Draws each front by itself, so that one can move.
func _split() -> void:
	if _all_shut == null or not _all_shut.visible:
		return
	_all_shut.hide()
	for i: int in _specs.size():
		_faces.append(OfficeItems.add(_sliders[i], OfficeItems.shared("front %s" % _specs[i].front, _front.bind(_specs[i])), Transform3D(Basis.IDENTITY, _specs[i].at)))


func _empty(drawer: int) -> void:
	if _insides[drawer] != null:
		_insides[drawer].queue_free()
		_insides[drawer] = null
	if _open == 0 and _all_shut != null and _insides.all(func(inside: Node3D) -> bool: return inside == null):
		for face: MeshInstance3D in _faces:
			face.queue_free()
		_faces.clear()
		_all_shut.show()


func _merged_fronts() -> Mesh:
	var parts: Array = []
	for spec: Drawer in _specs:
		parts.append([_front(spec), Transform3D(Basis.IDENTITY, spec.at)])
	return OfficeItems.merge(parts)


## A steel face with a bar handle and, on file drawers, a card in a holder.
func _front(spec: Drawer) -> Mesh:
	var parts: Array = [
		[Blocks.rounded_mesh(spec.front, minf(0.006, spec.front.z * 0.45), "painted_steel"), Transform3D.IDENTITY],
	]
	var wide := minf(spec.front.x * 0.34, 0.2)
	var high := spec.front.y / 2.0 - 0.055
	parts.append([Blocks.rounded_mesh(Vector3(wide, 0.012, 0.012), 0.005, "chrome"), OfficeItems.at(0, high, spec.front.z / 2.0 + 0.02)])
	for side: float in [-1.0, 1.0]:
		parts.append([Blocks.box_mesh(Vector3(0.01, 0.01, 0.02), "chrome"), OfficeItems.at(side * (wide / 2.0 - 0.012), high, spec.front.z / 2.0 + 0.009)])
	if spec.holds == "files":
		parts.append([Blocks.box_mesh(Vector3(0.085, 0.038, 0.002), "chrome"), OfficeItems.at(0, high - 0.06, spec.front.z / 2.0 + 0.001)])
		parts.append([Blocks.box_mesh(Vector3(0.076, 0.029, 0.002), "#efe8d6 r0.8"), OfficeItems.at(0, high - 0.06, spec.front.z / 2.0 + 0.002)])
	return OfficeItems.merge(parts)


## Makes the box behind a front and what is in it.
func _fill(drawer: int) -> void:
	if _insides[drawer] != null:
		return
	var spec := _specs[drawer]
	var inside := pivot(Vector3(spec.at.x, spec.at.y - spec.front.y / 2.0 + 0.016, spec.at.z - spec.front.z / 2.0 - spec.deep / 2.0), _sliders[drawer])
	_insides[drawer] = inside
	var room := Vector3(spec.front.x - 0.035, spec.front.y - 0.05, spec.deep)
	if spec.part.is_empty():
		OfficeItems.add(inside, OfficeItems.shared("tray %s" % room, _tray.bind(room)))
		# The dark hole it came out of. It stays behind while the drawer moves.
		var hole := OfficeItems.add(self, Blocks.box_mesh(Vector3(spec.front.x - 0.01, spec.front.y - 0.01, 0.001), "#0b0b0c r1"),
				Transform3D(Basis.IDENTITY, spec.at - Vector3(0, 0, spec.front.z / 2.0 - 0.001)))
		inside.tree_exited.connect(hole.queue_free)
	else:
		room.y = spec.front.y - 0.04
	match spec.holds:
		"pens":
			_pens(inside, room, drawer)
		"files":
			_files(inside, room, drawer)
		_:
			_bulk(inside, room, drawer)
	var id := _find_in(drawer)
	if id.is_empty() or _taken & (1 << drawer) != 0:
		return
	if OfficeItems.has_item(id):
		if not Hands.has(self, id):
			_lay_item(id, inside, room, drawer)
	else:
		_lay_paper(id, inside, room, drawer)


func _lay_item(id: String, inside: Node3D, room: Vector3, drawer: int) -> void:
	var held := OfficeItems.make(id)
	var place := pivot(Vector3(0.05, 0.004 + _floor_height(drawer), room.z / 2.0 - 0.11), inside)
	place.rotation.y = 0.3 - (OfficeItems.number_of(self) % 5) * 0.15
	place.add_child(held)
	Blocks.light_from_probes(place)
	handle("Take " + held.title.to_lower(), held.size.max(Vector3(0.09, 0.06, 0.09)), Vector3(0, held.size.y / 2.0, 0), func(player: Player) -> void:
		_taken |= 1 << drawer
		sound("click", Vector3.ZERO, -18.0, 0.7)
		Hands.of(player).take(held)
		place.queue_free(), place)


func _lay_paper(id: String, inside: Node3D, room: Vector3, drawer: int) -> void:
	var paper := PrintedForm.new()
	paper.name = "Paper"
	paper.text = id
	inside.add_child(paper)
	var shape := paper.size()
	paper.position = Vector3(0, _floor_height(drawer) + 0.006, room.z / 2.0 - minf(shape.y / 2.0, room.z / 2.0) - 0.012)
	paper.rotation.y = 0.05 - (OfficeItems.number_of(self) % 3) * 0.05
	paper.taken.connect(func() -> void: _taken |= 1 << drawer)


## How high finds lie: on the floor of the drawer, or on top of the folders.
func _floor_height(drawer: int) -> float:
	return _specs[drawer].front.y - 0.038 if _specs[drawer].holds == "files" and not OfficeItems.has_item(_find_in(drawer)) else 0.004


func _tray(room: Vector3) -> Mesh:
	const STEEL := "#585b5c r0.5"
	return OfficeItems.merge([
		[Blocks.box_mesh(Vector3(room.x, 0.004, room.z), STEEL), Transform3D.IDENTITY],
		[Blocks.box_mesh(Vector3(0.004, room.y, room.z), STEEL), OfficeItems.at(-room.x / 2.0, room.y / 2.0, 0)],
		[Blocks.box_mesh(Vector3(0.004, room.y, room.z), STEEL), OfficeItems.at(room.x / 2.0, room.y / 2.0, 0)],
		[Blocks.box_mesh(Vector3(room.x, room.y, 0.004), STEEL), OfficeItems.at(0, room.y / 2.0, -room.z / 2.0)],
	])


## Pencils, tape and a pad whose sheets can be taken.
func _pens(inside: Node3D, room: Vector3, drawer: int) -> void:
	var number := OfficeItems.number_of(self) + drawer
	var tray_z := -room.z / 2.0 + 0.17
	OfficeItems.add(inside, OfficeItems.shared("pen tray", func() -> Mesh:
		return OfficeItems.merge([
			[Blocks.rounded_mesh(Vector3(0.29, 0.006, 0.11), 0.002, "plastic_black"), OfficeItems.at(0, 0.004, 0)],
			[Blocks.box_mesh(Vector3(0.29, 0.022, 0.004), "plastic_black"), OfficeItems.at(0, 0.012, 0.055)],
			[Blocks.box_mesh(Vector3(0.29, 0.022, 0.004), "plastic_black"), OfficeItems.at(0, 0.012, 0.0)],
			[Blocks.box_mesh(Vector3(0.004, 0.022, 0.11), "plastic_black"), OfficeItems.at(0.145, 0.012, 0)],
			[Blocks.box_mesh(Vector3(0.004, 0.022, 0.11), "plastic_black"), OfficeItems.at(-0.145, 0.012, 0)],
		])), OfficeItems.at(0, 0, tray_z))
	var pens: Array[String] = ["pencil_new_a", "pen_blue", "pencil_used", "pen_red", "pencil_old", "pen_fancy"]
	for i: int in 3 + number % 2:
		OfficeItems.add(inside, OfficeItems.model(OfficeItems.STATIONERY, "stationery_supplies_" + pens[(number + i) % pens.size()]),
				OfficeItems.at(-0.04 + 0.03 * (i % 3), 0.012, tray_z + 0.014 + 0.011 * i, 0.05 * (i - 1)))
	OfficeItems.add(inside, OfficeItems.model(OfficeItems.STATIONERY, "stationery_supplies_eraser"), OfficeItems.at(0.11, 0.013, tray_z + 0.027))
	OfficeItems.add(inside, OfficeItems.model(OfficeItems.NOTEPADS, "office_notepads_sticky_stack"), OfficeItems.at(-0.1, 0.005, room.z / 2.0 - 0.05, 0.2))
	if _find_in(drawer).is_empty() or _taken & (1 << drawer) != 0:
		var place := Vector3(0.04, 0.005, room.z / 2.0 - 0.075)
		OfficeItems.add(inside, OfficeItems.model(OfficeItems.NOTEPADS, "office_notepads_note_stack"), Transform3D(Basis(Vector3.UP, 0.08), place))
		handle("Take a sheet of paper", Vector3(0.2, 0.05, 0.12), place, func(player: Player) -> void:
			sound("page", Vector3.ZERO, -10.0, 1.2)
			Hands.of(player).take(OfficeSheet.blank()), inside)


## Hanging folders, front to back.
func _files(inside: Node3D, room: Vector3, drawer: int) -> void:
	var front_space := 0.13 if OfficeItems.has_item(_find_in(drawer)) else 0.03
	var look := (OfficeItems.number_of(self) + drawer) % 3
	OfficeItems.add(inside, OfficeItems.shared("folders %s %.2f %d" % [room, front_space, look], func() -> Mesh:
		var parts: Array = []
		var paints: Array[String] = ["#c9ac74 r0.9", "#c9ac74 r0.9", "#2e4460 r0.85", "#c9ac74 r0.9", "#8c8f8c r0.85", "#c8862a r0.85"]
		var wide := minf(room.x - 0.03, 0.36)
		var columns := 2 if room.x > 0.7 else 1
		var high := room.y - 0.025
		for column: int in columns:
			var x := (column - (columns - 1) / 2.0) * (wide + 0.03)
			var z := room.z / 2.0 - front_space
			var i := column * 2 + look
			while z > -room.z / 2.0 + 0.02:
				var lean := Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(x, high / 2.0 + 0.006, z))
				parts.append([Blocks.box_mesh(Vector3(wide, high, 0.003), paints[i % paints.size()]), lean])
				parts.append([Blocks.box_mesh(Vector3(wide - 0.02, high - 0.012, 0.006), "#efe9da r0.9"), lean * OfficeItems.at(0, -0.004, -0.006)])
				parts.append([Blocks.box_mesh(Vector3(0.07, 0.018, 0.002), "#f4f1e6 r0.7"), lean * OfficeItems.at(((i % 4) - 1.5) * wide * 0.22, high / 2.0 + 0.006, 0)])
				z -= 0.021 + 0.004 * (i % 3)
				i += 1
		return OfficeItems.merge(parts)))


## Binders, a box and other things nobody sorted.
func _bulk(inside: Node3D, room: Vector3, drawer: int) -> void:
	var look := (OfficeItems.number_of(self) + drawer) % 3
	var spare := _find_in(drawer).is_empty() # Room for a box where nothing else lies.
	OfficeItems.add(inside, OfficeItems.shared("bulk %s %d %s" % [room, look, spare], func() -> Mesh:
		var parts: Array = []
		var tall := minf(room.y, 0.19)
		var x := -room.x / 2.0 + 0.03
		for i: int in 3 + look:
			var thick := 0.03 + 0.012 * ((i + look) % 3)
			parts.append([Blocks.rounded_mesh(Vector3(thick, tall, 0.2), 0.003, ["#2e4460 r0.7", "#1c1d20 r0.6", "#efe8d6 r0.8", "#8c8f8c r0.7"][(i + look) % 4]),
					OfficeItems.at(x + thick / 2.0, tall / 2.0 + 0.003, -room.z / 2.0 + 0.12)])
			x += thick + 0.003
		if spare:
			parts.append([Blocks.rounded_mesh(Vector3(0.11, 0.045, 0.09), 0.003, "#c9ac74 r0.9"), OfficeItems.at(-room.x / 2.0 + 0.075, 0.025, room.z / 2.0 - 0.08, 0.15)])
		return OfficeItems.merge(parts)))
