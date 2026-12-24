extends Prop
## A wall of brass mailboxes. Those with a key in the lock open, and some hold
## mail. See "mailboxes" in data/lobby.json.
##
## Closed doors are one MultiMesh. A door gets a hinge, and its box gets its
## contents, only while it is open.

const COLUMNS := 14
const ROWS := 6
const PITCH := Vector2(0.28, 0.2567)
const DOOR := Vector3(0.268, 0.244, 0.012)
const FRONT := 0.18
const BOTTOM := 0.33 # Of the lowest row.
const FIRST := 101
const OPEN_ANGLE := deg_to_rad(108.0)

## Boxes the player has emptied, by number.
var taken: Array[int] = []

var _doors: MultiMeshInstance3D
var _keys: MultiMeshInstance3D
var _numbers: MeshInstance3D
var _digits: Dictionary[int, ArrayMesh] = {}
var _boxes: Dictionary[int, Box] = {}
var _keyed: Array[int] = []


class Box:
	var number := 0
	var data: Dictionary = {}
	var hinge: Node3D
	var inside: Node3D
	var handle: Interactable
	var is_open := false
	var tween: Tween


func _ready() -> void:
	remember()
	_doors = _many(_door_mesh(), COLUMNS * ROWS)
	await FloorManager.breathe(self)
	for i: int in COLUMNS * ROWS:
		_doors.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, _center(i)))
	for id: String in Lobby.data().mailboxes:
		var box := Box.new()
		box.number = int(id)
		box.data = Lobby.data().mailboxes[id]
		_boxes[box.number] = box
		_keyed.append(box.number)
		var center := _center(box.number - FIRST)
		box.hinge = pivot(center - Vector3(DOOR.x / 2.0, 0, 0))
		box.handle = handle("", Vector3(DOOR.x, DOOR.y, 0.03), Vector3(DOOR.x / 2.0, 0, 0.01), func(_player: Player) -> void:
			set_open(box.number, not box.is_open), box.hinge)
		_describe(box)
		await FloorManager.breathe(self)
	_keys = _many(_key_mesh(), _keyed.size())
	await FloorManager.breathe(self)
	for i: int in _keyed.size():
		_keys.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, _center(_keyed[i] - FIRST)))
	# One thing to look at, with a shape for each locked door.
	var locked := handle("Try a mailbox", Vector3(DOOR.x, DOOR.y, 0.02), Vector3.ZERO, func(player: Player) -> void:
		sound("mailbox_locked", to_local(player.camera.global_position) * Vector3(1, 1, 0), -8.0, randf_range(0.95, 1.08)))
	locked.get_child(0).free()
	for i: int in COLUMNS * ROWS:
		if not _boxes.has(FIRST + i):
			Blocks.add_shape(locked, "Shape%d" % i, Vector3(DOOR.x, DOOR.y, 0.02), _center(i))
	_numbers = MeshInstance3D.new()
	_numbers.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(_numbers)
	_draw_numbers()


func capture() -> Variant:
	var open: Array[int] = []
	for box: Box in _boxes.values():
		if box.is_open:
			open.append(box.number)
	return {"open": open, "taken": taken}


func restore(state: Variant) -> void:
	taken.assign((state as Dictionary).get("taken", []).map(func(number: float) -> int: return int(number)))
	for number: float in (state as Dictionary).get("open", []):
		if _boxes.has(int(number)):
			set_open(int(number), true, true)


func is_open(number: int) -> bool:
	return _boxes[number].is_open


func set_open(number: int, now: bool, instant := false) -> void:
	var box := _boxes[number]
	if box.is_open == now:
		return
	box.is_open = now
	_describe(box)
	if box.tween != null:
		box.tween.kill()
	if now and box.inside == null:
		_lift_out(box)
	if instant:
		box.hinge.rotation.y = -OPEN_ANGLE if now else 0.0
		return
	sound("mailbox_open" if now else "mailbox_shut", box.hinge.position, -8.0, randf_range(0.95, 1.05))
	box.tween = create_tween()
	box.tween.tween_property(box.hinge, "rotation:y", -OPEN_ANGLE if now else 0.0, 0.4 if now else 0.22) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT if now else Tween.EASE_IN)
	if not now:
		box.tween.tween_callback(_put_back.bind(box))


## Swaps a door in the MultiMesh for one that moves, and fills the box.
func _lift_out(box: Box) -> void:
	var middle := Vector3(DOOR.x / 2.0, 0, 0)
	part(_doors.multimesh.mesh, middle, box.hinge).name = "Door"
	part(_keys.multimesh.mesh, middle, box.hinge).name = "Key"
	words(str(box.number), 0.03, middle + Vector3(0, 0.081, 0.0085), Color("17130b"), "sign", box.hinge).name = "Number"
	_hide_closed(box, true)
	box.inside = pivot(_center(box.number - FIRST) + Vector3(0, -PITCH.y / 2.0 + 0.012, -0.1))
	_fill(box)


func _put_back(box: Box) -> void:
	for id: String in ["Door", "Key", "Number"]:
		box.hinge.get_node(id).free()
	box.inside.queue_free()
	box.inside = null
	_hide_closed(box, false)


func _hide_closed(box: Box, hidden: bool) -> void:
	var place := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (0.0001 if hidden else 1.0)), _center(box.number - FIRST))
	_doors.multimesh.set_instance_transform(box.number - FIRST, place)
	_keys.multimesh.set_instance_transform(_keyed.find(box.number), place)
	_draw_numbers()


func _fill(box: Box) -> void:
	if box.number in taken:
		return
	if box.data.has("needs") and not Facts.has(box.data.needs):
		return
	if box.data.has("text"):
		var letter := Document.new()
		letter.text = box.data.text
		letter.lying = false
		var shape: Array = Document.find(letter.text).get("size", [0.21, 0.28])
		var scale_down := minf(1.0, minf(0.2 / float(shape[1]), 0.225 / float(shape[0])))
		letter.scale = Vector3.ONE * scale_down
		letter.position = Vector3(0, float(shape[1]) * scale_down / 2.0 + 0.004, 0.0)
		letter.rotation = Vector3(-0.2, 0, 0.03)
		box.inside.add_child(letter)
	elif box.data.has("parcel"):
		var size: Array = box.data.size
		var parcel := Lobby.parcel(self, box.data.parcel, Vector3(size[0], size[1], size[2]), float(box.data.kilos), box.data.address)
		_offer(box, parcel, "Take parcel", "Shake", func(by: Player) -> void:
			Sounds.play(by, "carton_open", Vector3(0, 1.4, 0), -20.0, 1.8)
			var item := Hands.of(by).item
			var shake := by.create_tween()
			for i: int in 5:
				shake.tween_property(item, "rotation:z", 0.09 * (1 if i % 2 == 0 else -1), 0.05)
			shake.tween_property(item, "rotation:z", 0.0, 0.05)
			Captions.say(by, box.data.shake))
	elif box.data.has("thing"):
		_offer(box, _thing(box.data), "Take " + String(box.data.thing).to_lower(), "Look closer", func(by: Player) -> void:
			Captions.say(by, box.data.about))


func _offer(box: Box, held: Held, prompt: String, verb: String, use: Callable) -> void:
	held.verb = verb
	held.on_use = use
	box.inside.add_child(held)
	held.position.z = -0.01
	handle(prompt, held.size.max(Vector3(0.12, 0.1, 0.1)), Vector3(0, maxf(held.size.y, 0.1) / 2.0, 0), _take_out.bind(box, held), box.inside).name = "Hold"


func _take_out(player: Player, box: Box, held: Held) -> void:
	taken.append(box.number)
	sound("page", box.hinge.position, -14.0, 0.8)
	box.inside.get_node(^"Hold").queue_free()
	Hands.of(player).take(held)


func _thing(data: Dictionary) -> Held:
	var held := Held.new(StringName("lobby_" + String(data.look)), data.thing, Vector3(0.08, 0.02, 0.05))
	held.mass = float(data.get("kilos", 0.05))
	match String(data.look):
		"key":
			var ring := lathe([Vector2(0.009, 0), Vector2(0.015, 0), Vector2(0.015, 0.004), Vector2(0.009, 0.004), Vector2(0.009, 0)], Vector3(-0.03, 0.002, 0), Lobby.BRASS, held)
			ring.name = "Ring"
			box(Vector3(0.05, 0.004, 0.005), Vector3(0.008, 0.004, 0), Lobby.BRASS, held)
			for i: int in 3:
				box(Vector3(0.005, 0.003, 0.006 + 0.003 * (i % 2)), Vector3(0.016 + i * 0.007, 0.004, 0.005), Lobby.BRASS, held)
		"button":
			lathe([Vector2(0, 0), Vector2(0.018, 0), Vector2(0.018, 0.006), Vector2(0.015, 0.009), Vector2(0, 0.009)], Vector3.ZERO, Lobby.STEEL, held)
			words("13", 0.016, Vector3(0, 0.0095, 0), Color("1c1c1c"), "sign", held).rotation.x = -PI / 2.0
		_:
			for i: int in 5: # A paper crown, folded flat.
				var point := part(Shapes.prism(PackedVector2Array([Vector2(-0.014, 0), Vector2(0.014, 0), Vector2(0.014, 0.025), Vector2(0, 0.05), Vector2(-0.014, 0.025)]), 0.002, Blocks.material("#c8a030 r0.6")), Vector3(-0.056 + i * 0.028, 0.004, 0.02), held)
				point.rotation.x = -PI / 2.0
	held.pose = Transform3D(Basis(Vector3.RIGHT, 1.0), Vector3(0.05, -0.08, -0.25))
	return held


func _describe(box: Box) -> void:
	box.handle.prompt = "%s box %d" % ["Close" if box.is_open else "Open", box.number]


## Where the middle of a door is, counting along each row from the top.
func _center(index: int) -> Vector3:
	var column := index % COLUMNS
	var row := index / COLUMNS
	return Vector3((column - (COLUMNS - 1) / 2.0) * PITCH.x, BOTTOM + (ROWS - row - 0.5) * PITCH.y, FRONT)


func _many(mesh: Mesh, count: int) -> MultiMeshInstance3D:
	var node := MultiMeshInstance3D.new()
	node.multimesh = MultiMesh.new()
	node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	node.multimesh.mesh = mesh
	node.multimesh.instance_count = count
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)
	return node


func _door_mesh() -> ArrayMesh:
	var build := Node3D.new()
	box(DOOR, Vector3.ZERO, Lobby.BRASS, build)
	var face := DOOR.z / 2.0
	for side: float in [-1.0, 1.0]: # A raised border.
		box(Vector3(0.008, DOOR.y - 0.012, 0.004), Vector3(side * (DOOR.x / 2.0 - 0.012), 0, face + 0.002), Lobby.BRASS, build)
		box(Vector3(DOOR.x - 0.032, 0.008, 0.004), Vector3(0, side * (DOOR.y / 2.0 - 0.012), face + 0.002), Lobby.BRASS, build)
	box(Vector3(0.09, 0.038, 0.003), Vector3(0, 0.081, face + 0.0005), "#d0bd98 r0.35 m1", build)
	box(Vector3(0.15, 0.05, 0.002), Vector3(0, 0.012, face + 0.0005), "#0c0f0e r0.08", build) # The little window.
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.158, 0.005, 0.005), Vector3(0, 0.012 + side * 0.0275, face + 0.001), Lobby.BRASS_DARK, build)
		box(Vector3(0.005, 0.06, 0.005), Vector3(side * 0.0775, 0.012, face + 0.001), Lobby.BRASS_DARK, build)
	var lock := part(Shapes.lathe(PackedVector2Array([Vector2(0.014, 0), Vector2(0.013, 0.004), Vector2(0, 0.005)]), Blocks.material(Lobby.STEEL), 12), Vector3(0, -0.055, face), build)
	lock.rotation.x = PI / 2.0
	box(Vector3(0.0025, 0.01, 0.001), Vector3(0, -0.055, face + 0.0055), Lobby.BLACK, build)
	var mesh := Lobby.merged_mesh(build)
	build.free()
	return mesh


## A key with a green tag, left in the lock.
func _key_mesh() -> ArrayMesh:
	var build := Node3D.new()
	var face := DOOR.z / 2.0 + 0.005
	box(Vector3(0.003, 0.007, 0.018), Vector3(0, -0.055, face + 0.009), Lobby.STEEL, build)
	box(Vector3(0.003, 0.022, 0.016), Vector3(0, -0.055, face + 0.024), Lobby.STEEL, build)
	box(Vector3(0.0015, 0.03, 0.0015), Vector3(0.001, -0.078, face + 0.028), Lobby.STEEL, build)
	rounded(Vector3(0.026, 0.042, 0.004), 0.0018, Vector3(0, -0.108, face + 0.028), "#1d6b4a r0.3", build)
	var mesh := Lobby.merged_mesh(build)
	build.free()
	return mesh


## Every closed door's number, as one flat mesh.
func _draw_numbers() -> void:
	if _numbers == null:
		return
	var tools: Dictionary[Material, SurfaceTool] = {}
	for i: int in COLUMNS * ROWS:
		var number := FIRST + i
		if _boxes.has(number) and _boxes[number].inside != null:
			continue
		if not _digits.has(number):
			var text := TextMesh.new()
			text.text = str(number)
			text.font = Lettering.font("sign")
			text.font_size = 32
			text.pixel_size = 0.03 / 32.0
			text.depth = 0.0
			text.curve_step = 4.0
			text.material = Blocks.material("#17130b r0.6")
			var plain := ArrayMesh.new()
			var arrays := Shapes.arrays_of(text)
			plain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			Shapes.know(plain, arrays)
			plain.surface_set_material(0, text.material)
			_digits[number] = plain
		Lobby.add_to(tools, _digits[number], Transform3D(Basis.IDENTITY, _center(i) + Vector3(0, 0.081, 0.0085)))
	var mesh := ArrayMesh.new()
	for material: Material in tools:
		tools[material].commit(mesh)
	_numbers.mesh = mesh
