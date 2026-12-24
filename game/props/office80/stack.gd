extends Prop
## Double-sided archive shelving, 3 m long, with three bays on each side. Any box
## on it can be pulled out, and ledgers and files give up a page.
##
## Bays go left to right along the front (+Z), then along the back. Boxes are
## numbered from the top left, three to a shelf, so 4-C-12 is really there.

const OLIVE := "#6f7a66 r0.45"

@export var aisle := 1
## The first of its six bays: A, G, M or S.
@export var bay := "A"
## Which ends carry a sign: "both", "left" (-X), "right" (+X) or "none".
@export var signs := "both"

var first := 0
var variant := 0

var _goods: MeshInstance3D
var _boxed: Array[Vector2i] = []
var _pulled: Dictionary[Vector2i, Node3D] = {}
var _faces: Array[Interactable] = []
var _notes: Dictionary[Vector2i, Label3D] = {}
var _slot := Vector2i.ZERO
var _player: Player


func _ready() -> void:
	first = maxi(Office80Records.LETTERS.find(bay), 0) / 6 * 6
	variant = Office80Goods.variant_at(aisle, first)
	_boxed = Office80Records.written_slots(aisle, first)
	_goods = part(null, Vector3.ZERO)
	_goods.name = "Goods"
	_goods.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stock()
	await FloorManager.breathe(self)
	for slot: Vector2i in _boxed:
		var note: String = Office80Records.data().boxes[code_at(slot)].note
		var at := Office80Goods.slot_place(slot.x, slot.y) * Transform3D(Basis.IDENTITY, Vector3(0.028, 0.095, -0.005))
		_notes[slot] = _written(note, 0.03 if note.length() < 14 else 0.022, at, "hand", Color("26304a"), 5.0)
		await FloorManager.breathe(self)
	for side: int in 2:
		var turn := Transform3D(Basis(Vector3.UP, PI * side), Vector3.ZERO)
		for i: int in 3:
			_written("%d-%s" % [aisle, Office80Records.LETTERS[first + side * 3 + i]], 0.045,
					turn * Transform3D(Basis.IDENTITY, Vector3(i - 1.0, 2.37, 0.4045)), "bold", Color("2a2622"), 9.0)
		var face := handle("", Vector3(2.96, 2.3, 0.05), Vector3(0, 1.17, 0.4 - side * 0.8), _use)
		_faces.append(face)
		if signs == "both" or signs == ("left" if side == 1 else "right"):
			var end := Transform3D(Basis(Vector3.UP, PI / 2.0 + PI * side), Vector3(1.513 - side * 3.026, 1.72, 0))
			_written("AISLE", 0.055, end * Transform3D(Basis.IDENTITY, Vector3(0, 0.125, 0)), "bold", Color("7a2a22"), 16.0)
			_written(str(aisle), 0.25, end * Transform3D(Basis.IDENTITY, Vector3(0, 0.0, 0)), "bold", Color("2a2622"), 45.0)
			_written("BAYS %s-%s" % [Office80Records.LETTERS[first], Office80Records.LETTERS[first + 5]], 0.05,
					end * Transform3D(Basis.IDENTITY, Vector3(0, -0.13, 0)), "bold", Color("2a2622"), 14.0)
		await FloorManager.breathe(self)


func code_at(slot: Vector2i) -> String:
	return Office80Records.code_of(aisle, first + slot.x, slot.y)


func kind(slot: Vector2i) -> Office80Goods.Kind:
	return Office80Goods.Kind.BOX if slot in _boxed else Office80Goods.kind_at(variant, slot.x, slot.y)


## Pulls a box off the shelf and opens it. Returns the box.
func pull(slot: Vector2i, player: Player) -> Node3D:
	if not _pulled.has(slot):
		var look := Office80Goods.box_look(variant, slot.x, slot.y)
		var box := Office80FileBox.new()
		box.code = code_at(slot)
		box.design = look.x
		box.label = -1 if slot in _boxed else look.y
		box.shelf_height = Office80Goods.slot_place(slot.x, slot.y).origin.y
		add_child(box)
		box.transform = Office80Goods.slot_place(slot.x, slot.y) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -Office80Goods.BOX.z / 2.0 - 0.015))
		_pulled[slot] = box
		if _notes.has(slot):
			_notes[slot].queue_free()
			_notes.erase(slot)
		_stock()
	(_pulled[slot] as Office80FileBox).open(player)
	return _pulled[slot]


func _process(_delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group(&"player") as Player
	elif _player.target != null and _player.target in _faces:
		_point_at(_player)


## Works out which slot the player looks at and says what can be done there.
func _point_at(player: Player) -> void:
	var from := to_local(player.camera.global_position)
	var way := global_basis.inverse() * -player.camera.global_basis.z
	var front := 0.4 if player.target == _faces[0] else -0.4
	if absf(way.z) < 0.001:
		return
	var point := from + way * ((front - from.z) / way.z)
	_slot = Office80Goods.slot_near(point)
	var words := "Take a file from "
	match kind(_slot):
		Office80Goods.Kind.BOX:
			words = "Pull out "
		Office80Goods.Kind.LEDGERS, Office80Goods.Kind.SPARSE:
			words = "Open a ledger, "
	if aisle == 9 and kind(_slot) != Office80Goods.Kind.BOX:
		player.target.prompt = "Take the umbrella"
	else:
		player.target.prompt = words + code_at(_slot)


func _use(player: Player) -> void:
	_point_at(player)
	if _slot.y == 0:
		return
	var what := kind(_slot)
	if what == Office80Goods.Kind.BOX:
		pull(_slot, player)
		return
	if aisle == 9:
		Hands.of(player).take(Office80Umbrella.make())
		return
	var code := code_at(_slot)
	var sheet := Office80Records.ledger_sheet(code) if what != Office80Goods.Kind.FOLDERS and what != Office80Goods.Kind.CASES \
			else Office80Records.folders(code)[0].sheet as Dictionary
	var held := Office80Sheets.hold(sheet)
	Hands.of(player).take(held)
	Sounds.play(player, "page", Vector3.ZERO, -10.0)
	held.on_use.call(player) # Straight up to the eyes.


func _stock() -> void:
	var bare: Array[Vector2i] = []
	bare.assign(_pulled.keys())
	_goods.mesh = Office80Goods.unit_mesh(variant, _boxed, bare, aisle == 9)


func _written(text: String, height: float, at: Transform3D, font: String, color: Color, reach: float) -> Label3D:
	var label := words(text, height, Vector3.ZERO, color, font)
	label.transform = at
	label.shaded = true
	label.double_sided = false
	label.visibility_range_end = reach
	return label
