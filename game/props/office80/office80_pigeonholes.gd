class_name Office80Pigeonholes
extends Prop
## The mailroom's wall of labeled pigeonholes. Letters can be taken out, read,
## carried off and put in anyone's hole. Its origin is on the ground at the wall.

const WORDS := "res://data/office80/pigeonholes.json"
const ACROSS := 8
const DOWN := 4
const CELL := Vector2(0.195, 0.185)
## Middle of the front of the first hole, top left.
const FIRST := Vector3(-0.6825, 0.92 + 0.185 * 3.5, 0.29)
const TAKES_MAIL := "Ivy"

var letters: Array[Dictionary] = [] # One sheet for each hole, or an empty dictionary.

var _names: Array = []
var _bundles: Dictionary = {}
var _shown: Array[Node3D] = []
var _front: Interactable
var _player: Player
var _pointed := 0
var _answered := false


func _ready() -> void:
	remember()
	var words_read := Building.read_json(WORDS)
	_names = words_read.holes
	_bundles = words_read.bundles
	for i: int in ACROSS * DOWN:
		var id: String = (words_read.letters as Dictionary).get(_names[i], "")
		letters.append({} if id.is_empty() else Document.find("office80_tubes/" + id))
		_shown.append(null)
		_show(i)
		await FloorManager.breathe(self)
	_label_holes()
	await FloorManager.breathe(self)
	_stack_bundles()
	await FloorManager.breathe(self)
	_front = handle("Pigeonholes", Vector3(CELL.x * ACROSS, CELL.y * DOWN, 0.03),
			FIRST + Vector3(CELL.x * (ACROSS - 1) / 2.0, -CELL.y * (DOWN - 1) / 2.0, 0.015), func(player: Player) -> void:
				_look_where(player)
				use_hole(_pointed, player))


func _process(_delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group(&"player") as Player
	elif _player.target == _front:
		_look_where(_player)
		var held := Hands.carried(self)
		var there := not letters[_pointed].is_empty()
		if _bundles.has(_names[_pointed]):
			_front.prompt = "%s: look through the bundle" % _names[_pointed]
			return
		_front.prompt = "%s: take the %s" % [_names[_pointed], letters[_pointed].name] if there \
				else "%s: leave the %s" % [_names[_pointed], held.title.to_lower()] if not OfficePaper.sheet_of(held).is_empty() \
				else "%s: empty" % _names[_pointed]


## Finds the hole in the middle of the player's view.
func _look_where(player: Player) -> void:
	var eye := to_local(player.camera.global_position)
	var ahead := global_basis.inverse() * -player.camera.global_basis.z
	if absf(ahead.z) < 0.001:
		return
	var at := eye + ahead * (FIRST.z - eye.z) / ahead.z - FIRST
	_pointed = clampi(roundi(at.x / CELL.x), 0, ACROSS - 1) + ACROSS * clampi(roundi(-at.y / CELL.y), 0, DOWN - 1)


func use_hole(hole: int, player: Player) -> void:
	if _bundles.has(_names[hole]):
		sound("page", _corner(hole), -8.0, 0.8)
		Captions.say(self, _bundles[_names[hole]])
		return
	var hands := Hands.of(player)
	var sheet := OfficePaper.sheet_of(hands.item)
	if not letters[hole].is_empty():
		var letter := letters[hole]
		letters[hole] = {}
		hands.take(Office80Sheets.hold(letter))
	elif not sheet.is_empty():
		hands.discard()
		letters[hole] = sheet
		if _names[hole] == TAKES_MAIL and not _answered:
			_wait_for_ivy(hole)
	else:
		return
	sound("page", _corner(hole), -6.0, 0.9)
	_show(hole)


## Mail left for Ivy is collected, once nobody is looking.
func _wait_for_ivy(hole: int) -> void:
	_answered = true
	var timer := Timer.new()
	timer.wait_time = 12.0
	timer.autostart = true
	add_child(timer)
	timer.timeout.connect(func() -> void:
		if _player != null and _player.global_position.distance_to(global_position) < 5.0:
			return
		timer.queue_free()
		if not letters[hole].is_empty():
			letters[hole] = Document.find("office80_tubes/ivy_reply")
			_show(hole))


## A letter leaning in its hole, close enough to make out the writing.
func _show(hole: int) -> void:
	if _shown[hole] != null:
		_shown[hole].queue_free()
		_shown[hole] = null
	if letters[hole].is_empty():
		return
	var shape := OfficePaper.size_of(letters[hole])
	var fit := minf(1.0, minf(0.15 / shape.x, 0.24 / shape.y))
	var holder := pivot(_corner(hole) + Vector3(0, 0.006, -0.02))
	var quad := QuadMesh.new()
	quad.size = shape * fit
	quad.material = Office80Sheets.page_material(holder, letters[hole])
	var sheet := part(quad, Vector3(0.006 * (hole % 3 - 1), 0.012, -quad.size.y / 2.0), holder)
	sheet.rotation = Vector3(-PI / 2.0 + 0.09, 0.05 * (hole % 5 - 2), 0)
	holder.position.y += 0.012


## The middle of a hole's front edge.
func _corner(hole: int) -> Vector3:
	return FIRST + Vector3(CELL.x * (hole % ACROSS), -CELL.y * (hole / ACROSS) - CELL.y / 2.0, 0)


## Tied stacks of dull mail in the holes nobody's letters go to.
func _stack_bundles() -> void:
	var weld := Office80Weld.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = 1017
	var papers: Array[String] = ["#ece6d4 r0.9", "#e2d3a6 r0.9", "#d9c08a r0.9", "#d8dfe0 r0.9"]
	for hole: int in _names.size():
		if not _bundles.has(_names[hole]):
			continue
		var high := 0.008
		for i: int in dice.randi_range(9, 16):
			var tall := dice.randf_range(0.0025, 0.006)
			weld.box(Vector3(0.105, tall, 0.2), _corner(hole) + Vector3(dice.randf_range(-0.004, 0.004), high + tall / 2.0, -0.125 + dice.randf_range(-0.006, 0.006)),
					papers[dice.randi() % 4], Vector3(0, dice.randf_range(-3, 3), 0))
			high += tall
		weld.box(Vector3(0.114, high - 0.004, 0.006), _corner(hole) + Vector3(0, high / 2.0 + 0.004, -0.12), "#8a3a22 r0.8")
	part(weld.done(), Vector3.ZERO)


## All the name cards are one mesh over one drawing.
func _label_holes() -> void:
	const WIDE := 176
	const TALL := 44
	var drawing := SubViewport.new()
	drawing.size = Vector2i(WIDE * ACROSS, TALL * DOWN)
	drawing.disable_3d = true
	drawing.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(drawing)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.BACK)
	for i: int in ACROSS * DOWN:
		var cell := Vector2(i % ACROSS, i / ACROSS)
		var back := ColorRect.new()
		back.color = Color("e9dfc0") if i % 3 != 1 else Color("ddd0aa")
		back.position = cell * Vector2(WIDE, TALL)
		back.size = Vector2(WIDE, TALL)
		drawing.add_child(back)
		var label := Label.new()
		label.text = String(_names[i]).to_upper()
		label.size = back.size
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		# The one name nobody typed is written by hand.
		Lettering.apply(label, "hand" if _names[i] == TAKES_MAIL else "typed", 38 if _names[i] == TAKES_MAIL else 25, Color("2a2622"))
		back.add_child(label)
		var middle := FIRST + Vector3(CELL.x * cell.x, -CELL.y * cell.y - CELL.y / 2.0 + 0.005, 0.0065)
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			tool.set_uv((cell + corner) / Vector2(ACROSS, DOWN))
			tool.add_vertex(middle + Vector3((corner.x - 0.5) * 0.112, (0.5 - corner.y) * 0.028, 0))
	var paper := StandardMaterial3D.new()
	paper.roughness = 0.8
	paper.albedo_texture = drawing.get_texture()
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	tool.set_material(paper)
	part(tool.commit(), Vector3.ZERO)
	var frames := Office80Weld.new()
	for i: int in ACROSS * DOWN:
		var at := _corner(i) + Vector3(0, 0.005, 0.003)
		frames.box(Vector3(0.122, 0.036, 0.005), at, Office80Capsule.BRASS)
	part(frames.done(), Vector3.ZERO)
	words("MAIL", 0.05, Vector3(0, 0.92 + 0.76 + 0.06, 0.047), Color("d8b878"), "deco")


func capture() -> Dictionary:
	return {"letters": letters.duplicate(true), "answered": _answered}


func restore(state: Dictionary) -> void:
	_answered = state.get("answered", false)
	var saved: Array = state.get("letters", [])
	for i: int in mini(saved.size(), letters.size()):
		letters[i] = saved[i]
		_show(i)
		if _answered and _names[i] == TAKES_MAIL and not letters[i].is_empty() and letters[i].name != "note from Ivy's box" and letters[i].name != "time card":
			_wait_for_ivy(i)
