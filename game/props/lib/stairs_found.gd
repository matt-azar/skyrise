class_name LibStairsFound
extends Prop
## The glass case of things found in books. The lid lifts, and what is flat can be
## taken out and read. Whatever isn't put back finds its own way home.

const FOLDER := "res://art/grand_library/stairs/"
const TOP := 0.853
const HINGE := Vector3(0, 0.985, -0.3)
const HOME_AFTER := 60.0
## id: picture or "", width and height in meters, place in the case, turn, name, label
const THINGS: Array[Dictionary] = [
	{"id": "violet", "size": Vector2(0.17, 0.2), "at": Vector2(-0.7, -0.03), "turn": 0.06, "name": "Pressed violet", "label": "PRESSED VIOLET, 1900\nFound in a Latin grammar."},
	{"id": "ticket", "size": Vector2(0.17, 0.104), "at": Vector2(-0.46, -0.13), "turn": -0.1, "name": "Concert ticket", "label": "CONCERT TICKET, 1850\nFound in a hymnal."},
	{"id": "five", "size": Vector2(0.2, 0.0795), "at": Vector2(-0.44, 0.08), "turn": 0.05, "name": "Five-dollar note", "label": "FIVE-DOLLAR NOTE, 1816\nFound in a book on banking."},
	{"id": "readers", "size": Vector2(0.125, 0.19), "at": Vector2(-0.21, -0.05), "turn": -0.04, "name": "Photograph", "label": "PHOTOGRAPH, ABOUT 1885\nFound in a volume\nof sermons."},
	{"id": "letter", "size": Vector2(0.15, 0.2), "at": Vector2(0.0, -0.02), "turn": 0.09, "name": "Letter", "label": "LETTER, UNDATED\nFound in an atlas."},
	{"id": "bacon", "size": Vector2(0.24, 0.06), "at": Vector2(0.24, 0.02), "turn": 0.0, "name": "", "label": "SLICE OF BACON\nFound in a cookbook.\nPreserved in wax."},
	{"id": "sitter", "size": Vector2(0.11, 0.132), "at": Vector2(0.46, -0.05), "turn": -0.05, "name": "Tintype", "label": "TINTYPE, ABOUT 1865\nFound in a railway\ntimetable."},
	{"id": "children", "size": Vector2(0.11, 0.142), "at": Vector2(0.62, -0.06), "turn": 0.07, "name": "Portrait of two children", "label": "DAGUERREOTYPE,\nABOUT 1855\nFound in a school reader."},
	{"id": "hairpin", "size": Vector2(0.08, 0.05), "at": Vector2(0.75, 0.02), "turn": 0.5, "name": "", "label": "HAIRPINS\nFound in four novels."},
]
const LETTER := "Dear Walter,\n\nThank you for your letter of\nMarch 3. I have decided to\naccept. I can leave Boston on\nthe 20th and will bring the\ntwo trunks.\n\nPlease write to my sister\nabout the house.\n\nEleanor"

var is_open := false

static var _paints: Dictionary[String, StandardMaterial3D] = {}

var _lid: Node3D
var _lifter: Interactable
var _glass: Interactable
var _look: PropStation
var _spot := 0
var _lying: Dictionary[String, Node3D] = {}
var _holds: Dictionary[String, Interactable] = {}
var _away: Dictionary[String, Held] = {}
var _alone: Dictionary[String, float] = {}
var _slow := 0.0
var _tween: Tween


func _ready() -> void:
	words("THINGS FOUND IN BOOKS", 0.033, Vector3(0, 0.76, 0.3185), Color("2a2018"), "serif_bold").pixel_size *= 0.86
	# Glass sides, and a lid in a brass frame
	var pane := "#dfeef0 r0.05 a0.12"
	for side: float in [-1.0, 1.0]:
		box(Vector3(1.66, 0.125, 0.004), Vector3(0, 0.907, side * 0.298), pane)
		box(Vector3(0.004, 0.125, 0.59), Vector3(side * 0.838, 0.907, 0), pane)
	_lid = pivot(HINGE)
	box(Vector3(1.66, 0.005, 0.58), Vector3(0, 0, 0.3), pane, _lid)
	var bars: Array[Array] = []
	for side: float in [-1.0, 1.0]:
		bars.append([Ironwork.box(Vector3(1.7, 0.016, 0.02), 0.004, "#b08c46 r0.35 m0.85"), Vector3(0, 0, 0.3 + side * 0.3)])
		bars.append([Ironwork.box(Vector3(0.02, 0.016, 0.6), 0.004, "#b08c46 r0.35 m0.85"), Vector3(side * 0.84, 0, 0.3)])
	bars.append([Ironwork.box(Vector3(0.1, 0.012, 0.03), 0.005, "#b08c46 r0.35 m0.85"), Vector3(0, 0.004, 0.62)])
	part(Ironwork.join(bars), Vector3.ZERO, _lid)
	for thing: Dictionary in THINGS:
		_lay(thing)
	_look = station("Look into the case", "A and D: move along the case", Vector3(1.66, 0.1, 0.5), Vector3(0, 0.94, -0.03), Vector3(0, 1.62, 0.36), Vector3(0, TOP, 0.0))
	_look.began.connect(func() -> void: _face(0))
	_look.pressed.connect(_pressed)
	_lifter = handle("Lift the lid", Vector3(0.6, 0.12, 0.1), Vector3(0, 0.96, 0.34), func(_player: Player) -> void: lift(not is_open))
	FloorManager.when_complete(func() -> void: _reach())


static func paint(id: String) -> StandardMaterial3D:
	if not _paints.has(id):
		var made := StandardMaterial3D.new()
		made.albedo_texture = load(FOLDER + "found_" + id + ".webp") as Texture2D
		made.roughness = 0.6
		made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_paints[id] = made
	return _paints[id]


func _lay(thing: Dictionary) -> void:
	var id: String = thing.id
	var size: Vector2 = thing.size
	var at: Vector2 = thing.at
	var node := pivot(Vector3(at.x, TOP, at.y))
	node.rotation.y = thing.turn
	_lying[id] = node
	match id:
		"bacon":
			_rasher(node)
		"hairpin":
			for i: int in 4:
				var pin := pivot(Vector3(-0.02 + i * 0.014, 0.002, (i % 2) * 0.012), node)
				pin.rotation.y = i * 0.35
				tube([Vector3(-0.004, 0, 0.025), Vector3(-0.004, 0, -0.022), Vector3(0, 0, -0.026), Vector3(0.004, 0, -0.022), Vector3(0.004, 0, 0.025)], 0.0008, "#26221e r0.4 m0.7", pin)
		_:
			_sheet(id, size, node)
	var front := size.y / 2.0 + 0.045 if id != "five" else 0.075
	var card := pivot(Vector3(at.x, TOP + 0.003, minf(at.y + front, 0.245)))
	card.rotation.x = -PI / 2.0
	box(Vector3(0.132 if id != "children" and id != "hairpin" else 0.12, 0.05, 0.002), Vector3.ZERO, "#efe6cc r0.95", card)
	var label := words(thing.label, 0.0105, Vector3(0, 0, 0.0014), Color("2a2018"), "typed", card)
	label.line_spacing = -6.0
	label.visibility_range_end = 3.5
	var wide := label.font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_CENTER, -1, 64).x * label.pixel_size
	label.pixel_size *= minf(1.0, 0.112 / wide)
	if not String(thing.name).is_empty():
		var hold := handle("Take the " + String(thing.name).to_lower(), Vector3(size.x, 0.04, size.y), Vector3(at.x, TOP + 0.02, at.y), func(player: Player) -> void: _take(thing, player))
		hold.collision_layer = 0
		_holds[id] = hold


## A flat thing face up, its head toward -Z.
func _sheet(id: String, size: Vector2, parent: Node3D) -> void:
	var quad := QuadMesh.new()
	quad.size = size
	if id == "letter":
		quad.material = Blocks.material("#ece2c8 r0.95")
	else:
		quad.material = paint(id)
	var face := MeshInstance3D.new()
	face.mesh = quad
	face.rotation.x = -PI / 2.0
	face.position.y = 0.0035
	face.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(face)
	box(Vector3(size.x, 0.0024, size.y), Vector3(0, 0.0016, 0), "#cdbf9f r0.95", parent)
	if id == "letter":
		var hand := words(LETTER, 0.0115, Vector3(0, 0.0005, 0), Color("28304a"), "hand", face)
		hand.position = Vector3(0, 0, 0.0006)
		hand.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		hand.line_spacing = -4.0
		hand.visibility_range_end = 4.0
		var long := hand.font.get_multiline_string_size(LETTER, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * hand.pixel_size
		hand.pixel_size *= minf(1.0, size.x * 0.86 / long)


## One rasher in wax, wavy as it left the pan.
func _rasher(parent: Node3D) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var meat := StandardMaterial3D.new()
	meat.vertex_color_use_as_albedo = true
	meat.roughness = 0.25
	meat.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(meat)
	const LONG := 40
	const WIDE := 10
	var at := func(i: int, j: int) -> Vector3:
		var along := float(i) / LONG
		var across := float(j) / WIDE - 0.5
		return Vector3((along - 0.5) * 0.21, 0.008 + 0.006 * sin(along * 26.0 + across * 2.0), across * (0.036 + 0.004 * sin(along * 17.0)) + 0.006 * sin(along * 7.0))
	var tint := func(i: int, j: int) -> Color:
		var across := float(j) / WIDE + 0.06 * sin(i * 0.45)
		var fat := across < 0.2 or (across > 0.45 and across < 0.6)
		return Color("d9b98a").srgb_to_linear() if fat else Color("7a2c1c").srgb_to_linear()
	for i: int in LONG:
		for j: int in WIDE:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				tool.set_color(tint.call(i + corner.x, j + corner.y))
				tool.add_vertex(at.call(i + corner.x, j + corner.y))
	tool.index()
	tool.generate_normals()
	part(tool.commit(), Vector3.ZERO, parent)
	rounded(Vector3(0.25, 0.004, 0.075), 0.002, Vector3(0, 0.002, 0), "#e9dfb8 r0.3", parent)


func lift(up: bool) -> void:
	is_open = up
	_lifter.prompt = "Lower the lid" if up else "Lift the lid"
	sound("lib_stairs_lid", HINGE, -12.0, 1.0 if up else 0.92)
	_reach()
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_lid, "rotation:x", -1.25 if up else 0.0, 0.6).set_trans(Tween.TRANS_SINE)


## Only an open case can be reached into. The lid's edge follows it up.
func _reach() -> void:
	var layer := _lifter.collision_layer
	_look.collision_layer = 0 if is_open else layer
	for id: String in _holds:
		_holds[id].collision_layer = layer if is_open else 0


func _pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"right"):
		_face(mini(_spot + 1, THINGS.size() - 1))
	elif event.is_action_pressed(&"left"):
		_face(maxi(_spot - 1, 0))


## Brings the eye over one of the things.
func _face(which: int) -> void:
	_spot = which
	var thing: Dictionary = THINGS[which]
	var at := Vector3((thing.at as Vector2).x, TOP, (thing.at as Vector2).y + 0.04)
	var eye := at + Vector3(0, 0.36, 0.13)
	_look.aim(global_transform * Transform3D(Basis.looking_at(at - eye, Vector3.UP), eye))
	_look.say_hint("A and D: move along     %s" % String(thing.label).get_slice("\n", 0).capitalize())


func _take(thing: Dictionary, player: Player) -> void:
	var id: String = thing.id
	var held := Hands.carried(self)
	if _away.has(id): # Its place is empty.
		if held != null and held == _away[id]:
			Hands.of(player).discard()
			_home(id)
			sound("page", _lying[id].position, -14.0, 1.2)
		return
	if held != null:
		Captions.say(self, "You are already carrying something.")
		return
	var item := Held.new(StringName("found:" + id), thing.name, Vector3((thing.size as Vector2).x, 0.01, (thing.size as Vector2).y))
	_sheet(id, thing.size, item)
	item.verb = "Read closer" if id == "letter" else "Look closer"
	var low := Transform3D(Basis(Vector3.RIGHT, 1.1), Vector3(0.12, -0.14, -0.4))
	var near := Transform3D(Basis(Vector3.RIGHT, 1.5), Vector3(0, 0, -0.2 if (thing.size as Vector2).y > 0.15 else -0.17))
	item.pose = low
	item.on_use = func(_who: Player) -> void:
		item.pose = near if item.pose == low else low
		item.transform = item.pose
	_away[id] = item
	_alone[id] = 0.0
	_lying[id].hide()
	_holds[id].prompt = "Put it back"
	Hands.of(player).take(item)
	sound("page", _lying[id].position, -14.0, 1.1)


func is_home(id: String) -> bool:
	return not _away.has(id)


func _home(id: String) -> void:
	_away.erase(id)
	_lying[id].show()
	_holds[id].prompt = "Take the " + String(THINGS.filter(func(thing: Dictionary) -> bool: return thing.id == id)[0].name).to_lower()


func _process(delta: float) -> void:
	_slow -= delta
	if _slow > 0.0 or _away.is_empty():
		return
	_slow = 1.0
	for id: String in _away.keys():
		var item: Variant = _away[id]
		if not is_instance_valid(item):
			_home(id)
		elif not (item as Held).get_parent() is Hands:
			_alone[id] += 1.0
			var library := Lanthorn.of(self)
			if _alone[id] > HOME_AFTER and (library == null or not library.is_any_watched([(item as Held).global_position, _lying[id].global_position] as Array[Vector3])):
				var lying := (item as Held).get_parent()
				(lying if lying is RigidBody3D else item as Node).queue_free()
				_home(id)
