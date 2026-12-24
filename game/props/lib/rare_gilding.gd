class_name LibRareGilding
extends LibRareBench
## The illuminator's desk. Choose an initial from the pattern book, lay size on
## the gold fields, breathe on it, lay leaf, sweep off what is loose, burnish,
## and paint the rest from the shells. The work goes up on the wall outside.

enum Tool { SIZE, BREATH, LEAF, SWEEP, BURNISH, LAPIS, VERMILION, GREEN, ROSE, WHITE }

const SHEET := 0.3 ## Meters a side.
const MOIST := 24.0 ## Seconds that a breath lasts.
const FIRST := Tool.LAPIS
const HINT := "[1]–[0] or [A] [D]  Tools     [Mouse]  Hold to work     [Q]  Hang it up"
const CHOOSING := "[A] [D]  Leaf through the pattern book     [Click]  Take this one"
## Name, how far it reaches in dots, and what Miss Sorrel's card says of it.
const TOOLS: Array[Array] = [
	["Size", 26, "Size: glue, chalk, a little pink so that you can see it. Put it where gold will go."],
	["Breathing tube", 60, "Breathe on the size. It has to be damp to hold anything."],
	["Gold leaf", 52, "Lay a leaf. Don't sneeze."],
	["Soft brush", 44, "Sweep off what doesn't hold. Keep it. It is gold."],
	["Dog's tooth", 22, "Rub, gently and then less gently, until it shines."],
	["Lapis", 19, "Lapis, from one valley in Afghanistan. It cost more than the gold."],
	["Vermilion", 19, "Vermilion. Quicksilver and sulfur. Don't lick the brush."],
	["Verdigris", 19, "Green, off a copper roof, more or less."],
	["Rose", 19, "Rose, from brazilwood. It fades. Everyone knew, and used it anyway."],
	["White lead", 24, "White lines, last of all. They wake the colors up."],
]
const SOUNDS: Array[String] = ["loop_lib_rare_brush", "", "", "loop_lib_rare_brush", "loop_lib_rare_burnish", "loop_lib_rare_brush", "loop_lib_rare_brush", "loop_lib_rare_brush", "loop_lib_rare_brush", "loop_lib_rare_brush"]
const PLACE := Vector3(0, 0.79, 0.03)

var tool := Tool.SIZE
var choosing := true
var page := LibRareInitial.new()
var moist := 0.0

var _look: ShaderMaterial
var _sheet: MeshInstance3D
var _tools: Array[Node3D] = []
var _pattern: ShaderMaterial
var _last := Vector2.ZERO
var _kind := -1
var _told: Dictionary[int, bool] = {}
var _loops: Dictionary[String, AudioStreamPlayer3D] = {}
var _speed := 0.0
var _said_finished := false


func _ready() -> void:
	remember()
	surface = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(8)), PLACE)
	reach = Vector2(0.46, 0.2)
	set_up("Gild a letter", CHOOSING, Vector3(1.36, 0.2, 0.7), Vector3(0, 0.86, 0), Vector3(0, 1.23, 0.21), PLACE + Vector3(0, 0, 0.005), 48.0)
	work_light(Vector3(-0.32, 1.12, -0.08), 0.42)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * SHEET
	_sheet = part(plane, Vector3.ZERO)
	_sheet.transform = surface
	_sheet.visibility_range_end = 0.0
	var book := PlaneMesh.new()
	book.size = Vector2(0.15, 0.15)
	_pattern = ShaderMaterial.new()
	_pattern.shader = load("res://game/props/lib/rare_pattern.gdshader") as Shader
	_pattern.set_shader_parameter(&"models", load("res://art/grand_library/rare/initials/models.jpg"))
	var shown := part(book, Vector3.ZERO)
	shown.material_override = _pattern
	shown.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(8)), over(Vector2(-0.31, -0.09), 0.013))
	_make_tools()
	for id: String in ["loop_lib_rare_brush", "loop_lib_rare_burnish"]:
		_loops[id] = loop(id, PLACE, -60.0, 6.0)
	_show_page()


func capture() -> Dictionary:
	return {"choosing": choosing, "page": page.to_state()} if not choosing else {"letter": page.letter}


func restore(state: Dictionary) -> void:
	choosing = not state.has("page")
	page = LibRareInitial.new(String(state.get("letter", "A")))
	if not choosing:
		page.from_state(state.page, true)
	_show_page()


func _show_page() -> void:
	_look = page.material(0.2)
	_sheet.material_override = _look
	_pattern.set_shader_parameter(&"which", float(LibRareInitial.LETTERS.find(page.letter)))


# Choosing

func choose(step: int) -> void:
	var letters := LibRareInitial.LETTERS
	page = LibRareInitial.new(letters[posmod(letters.find(page.letter) + step, letters.length())])
	sound("lib_rare_parchment", PLACE, -12.0, 1.3)
	_show_page()
	Captions.say(self, "The letter %s." % page.letter, 2.0)


func take() -> void:
	choosing = false
	_said_finished = false
	page.open_fields()
	pick(Tool.SIZE)


func pick(new_tool: int) -> void:
	tool = posmod(new_tool, TOOLS.size()) as Tool
	for i: int in _tools.size():
		_tools[i].transform = _tools[i].get_meta(&"rest")
	sound("lib_rare_click", PLACE, -20.0, 1.2)
	station_.say_hint("%s     %s" % [TOOLS[tool][0], HINT])
	if not _told.has(tool):
		_told[tool] = true
		Captions.say(self, TOOLS[tool][2], 5.0)


# The hand

func _started() -> void:
	if choosing:
		station_.say_hint(CHOOSING)
		Captions.say(self, "A blank leaf, ruled and pricked. The pattern book is on your left.", 4.0)
	else:
		page.open_fields()
		pick(tool)


func _stopped() -> void:
	for id: String in _loops:
		_loops[id].stop()
	for i: int in _tools.size():
		_tools[i].transform = _tools[i].get_meta(&"rest")


func _key(event: InputEvent) -> void:
	var code := (event as InputEventKey).physical_keycode if event is InputEventKey else KEY_NONE
	if event.is_action_pressed(&"right"):
		if choosing:
			choose(1)
		else:
			pick(tool + 1)
	elif event.is_action_pressed(&"left"):
		if choosing:
			choose(-1)
		else:
			pick(tool - 1)
	elif not choosing and event.is_pressed() and code >= KEY_0 and code <= KEY_9:
		pick(9 if code == KEY_0 else code - KEY_1)
	elif not choosing and event.is_action_pressed(&"extra"):
		hang()


## Where the hand is on the sheet, from 0 to 1.
func _on_sheet() -> Vector2:
	return hand / SHEET + Vector2.ONE * 0.5


func _grip() -> void:
	if choosing:
		take()
		return
	for i: int in _tools.size(): # A tool on the desk?
		var rest: Vector3 = surface.affine_inverse() * (_tools[i].get_meta(&"home") as Vector3)
		if i != tool and hand.distance_to(Vector2(rest.x, rest.z)) < 0.035:
			pick(i)
			return
	_last = _on_sheet()
	_kind = page.kind_at(_last)
	if tool == Tool.LEAF:
		lay(_last)
	elif tool == Tool.BREATH:
		sound("lib_rare_breath", PLACE, -8.0)
	elif tool >= FIRST and tool != Tool.WHITE and _kind == LibRareInitial.GOLD:
		Captions.say(self, "That field is for gold. The brush knows it, even if you don't.", 3.0)
	elif tool < Tool.SWEEP and _kind > LibRareInitial.GOLD:
		_kind = -1


func lay(place: Vector2) -> void:
	var before := page.stuck
	page.lay_leaf(place, TOOLS[Tool.LEAF][1], moist > 0.0)
	page.show_work()
	sound("lib_rare_leaf", PLACE, -8.0, randf_range(0.9, 1.15))
	if page.stuck == before and moist <= 0.0:
		Captions.say(self, "It won't hold. The size is dry. Breathe on it.", 3.0)
	elif page.stuck == before:
		Captions.say(self, "Nothing there to hold it.", 2.0)


## One touch of the tool in hand, for the hand and for tests.
func touch(place: Vector2) -> void:
	var far: int = TOOLS[tool][1]
	match tool:
		Tool.SIZE:
			page.lay_size(place, far)
		Tool.SWEEP:
			page.sweep(place, far)
		Tool.BURNISH:
			page.burnish(place, far, 26)
		Tool.WHITE:
			page.whiten(place, far)
		Tool.LAPIS, Tool.VERMILION, Tool.GREEN, Tool.ROSE:
			if _kind > LibRareInitial.GOLD:
				page.brush(place, far, LibRareInitial.COLORS[tool - FIRST + 1], _kind)


func _work(delta: float, held: bool) -> void:
	if moist > 0.0:
		moist = maxf(moist - delta, 0.0)
		_look.set_shader_parameter(&"moist", minf(moist / 4.0, 1.0))
	if choosing:
		return
	var now := _on_sheet()
	_speed = lerpf(_speed, now.distance_to(_last) / maxf(delta, 0.001) if held else 0.0, 1.0 - exp(-10.0 * delta))
	if held:
		if tool == Tool.BREATH:
			moist = minf(moist + delta * 18.0, MOIST)
		elif tool != Tool.LEAF:
			if _kind < 0:
				_kind = page.kind_at(now)
			var spacing: float = TOOLS[tool][1] * 0.6 / LibRareInitial.GRID
			var steps := clampi(ceili(now.distance_to(_last) / spacing), 1, 7)
			if now.distance_to(_last) > 0.001 or tool == Tool.BURNISH or tool == Tool.SIZE:
				for i: int in steps:
					touch(_last.lerp(now, float(i + 1) / steps))
				page.show_work()
			_last = now
	else:
		_last = now
	for id: String in _loops:
		var on := held and id == SOUNDS[tool]
		var wanted := linear_to_db(clampf(_speed * 0.8, 0.0, 1.0) + 0.0001) - 8.0 if on else -60.0
		_loops[id].volume_db = lerpf(_loops[id].volume_db, maxf(wanted, -60.0), 1.0 - exp(-14.0 * delta))
		if on and not _loops[id].playing:
			_loops[id].play()
		elif not on and _loops[id].volume_db < -55.0:
			_loops[id].stop()
	var held_tool := _tools[tool]
	held_tool.position = held_tool.position.lerp(over(hand, 0.004 if held else 0.022), 1.0 - exp(-26.0 * delta))
	held_tool.basis = surface.basis * (Basis.IDENTITY if tool == Tool.LEAF else Basis.from_euler(Vector3(deg_to_rad(38), deg_to_rad(-40), 0)))
	if page.is_gilded():
		Lanthorn.stamp(self, "gilded")
	if not _said_finished and page.is_finished():
		_said_finished = true
		Captions.say(self, "That will do. That will do very well. There is a frame for it on the wall.", 5.0)


## Puts the work on the wall and a new leaf on the desk.
func hang() -> void:
	if page.stuck + page.painted < 400:
		Captions.say(self, "There is nothing on it yet to hang.", 2.5)
		return
	var wall := get_tree().get_first_node_in_group(LibRareFrames.GROUP) as LibRareFrames
	if wall == null:
		return
	wall.add(page.to_state())
	sound("lib_rare_parchment", PLACE, -8.0)
	page = LibRareInitial.new(page.letter)
	choosing = true
	moist = 0.0
	_show_page()
	_stopped()
	station_.say_hint(CHOOSING)


# Things on the desk

func _rest(node: Node3D, spot: Vector2, turn: float, flat := true) -> void:
	node.position = over(spot, 0.006)
	node.basis = surface.basis * Basis.from_euler(Vector3(deg_to_rad(88) if flat else 0.0, deg_to_rad(turn), 0), EULER_ORDER_YXZ)
	node.set_meta(&"rest", node.transform)
	node.set_meta(&"home", node.position)


func _make_tools() -> void:
	var ivory := "#e4dcc4 r0.4"
	var wood := "#6b4327 r0.5"
	var still: Array[Array] = []
	for i: int in TOOLS.size():
		var pieces: Array[Array] = []
		match i:
			Tool.BREATH:
				pieces = [[Ironwork.rod(Vector3(0, 0.006, 0), Vector3(0, 0.15, 0), 0.004, "#c9b47a r0.4"), Vector3.ZERO]]
			Tool.LEAF:
				pieces = [[Ironwork.box(Vector3(0.06, 0.0006, 0.06), 0.0, "#e2b04a r0.25 m0.9 g0.12"), Vector3.ZERO]]
			Tool.BURNISH:
				pieces = [[Ironwork.rod(Vector3(0, 0.022, 0), Vector3(0, 0.14, 0), 0.0055, wood), Vector3.ZERO], [Ironwork.rod(Vector3(0, 0.02, 0), Vector3(0, 0.032, 0), 0.0062, "#b8924a r0.3 m0.9"), Vector3.ZERO],
					[Shapes.tube(PackedVector3Array([Vector3(0, 0.022, 0), Vector3(0, 0.012, 0.001), Vector3(0, 0.004, 0.004), Vector3(0, 0.0, 0.01)]), 0.0042, Blocks.material(ivory), 8), Vector3.ZERO]]
			_:
				var wide := 0.009 if i == Tool.SWEEP else 0.005 if i == Tool.SIZE else 0.0032
				var hair := "#c23a22 r0.8" if i == Tool.VERMILION else "#1c3f9c r0.8" if i == Tool.LAPIS else "#3d7d54 r0.8" if i == Tool.GREEN else "#b85468 r0.8" if i == Tool.ROSE else "#efeadd r0.8" if i == Tool.WHITE else "#3a2a1c r0.9"
				pieces = [[Ironwork.rod(Vector3(0, 0.024, 0), Vector3(0, 0.16, 0), wide * 0.75, wood), Vector3.ZERO], [Ironwork.rod(Vector3(0, 0.016, 0), Vector3(0, 0.03, 0), wide * 0.85, "#b8924a r0.3 m0.9"), Vector3.ZERO],
					[Ironwork.spun([Vector2(0, 0), Vector2(wide * 0.55, 0.006), Vector2(wide, 0.013), Vector2(wide * 0.8, 0.018), Vector2(0, 0.018)], hair, 10), Vector3.ZERO]]
		var node := pivot(Vector3.ZERO)
		part(Ironwork.join(pieces), Vector3.ZERO, node)
		_tools.append(node)
		if i < FIRST:
			_rest(node, [Vector2(-0.2, 0.03), Vector2(-0.235, 0.03), Vector2(-0.33, 0.09), Vector2(-0.27, 0.03), Vector2(-0.3, 0.02)][i], 180.0 if i != Tool.LEAF else 0.0, i != Tool.LEAF)
		else: # Leaning in its shell
			var spot := Vector2(0.235 + (i - FIRST) % 2 * 0.085, -0.13 + (i - FIRST) / 2 * 0.085)
			_rest(node, spot, 200.0)
			var color := LibRareInitial.COLORS[i - FIRST + 1] if i != Tool.WHITE else Color("efeadd")
			var down := surface * Transform3D(Basis.IDENTITY, Vector3(spot.x, 0.001, spot.y))
			# A mussel shell, half full
			still.append([Shapes.sphere(Vector3(0.066, 0.016, 0.044), Blocks.material("#3c4658 r0.35"), 16), down])
			still.append([Shapes.sphere(Vector3(0.058, 0.0165, 0.037), Blocks.material("#cfd2d6 r0.25"), 16), down.translated(Vector3(0, 0.0006, 0))])
			still.append([Shapes.sphere(Vector3(0.044, 0.017, 0.027), Blocks.material("#%s r0.35" % color.to_html(false)), 16), down.translated(Vector3(0, 0.001, 0))])
	var level := surface * Transform3D(Basis.IDENTITY, Vector3(-0.31, 0.0, -0.09))
	still.append([Ironwork.box(Vector3(0.175, 0.012, 0.185), 0.003, "#5a2a1f r0.6"), level])
	still.append([Ironwork.box(Vector3(0.165, 0.002, 0.175), 0.0, "#ddd1b0 r0.95"), level.translated_local(Vector3(0, 0.0065, 0))])
	# The book of leaf, and a pot of size
	still.append([Ironwork.box(Vector3(0.085, 0.008, 0.085), 0.002, "#7c2f22 r0.7"), surface * Transform3D(Basis.IDENTITY, Vector3(-0.33, 0.002, 0.09))])
	still.append([Ironwork.spun([Vector2(0, 0), Vector2(0.02, 0), Vector2(0.024, 0.01), Vector2(0.022, 0.03), Vector2(0.018, 0.03), Vector2(0.018, 0.022), Vector2(0, 0.022)], "#d8cdb2 r0.4"), surface * Transform3D(Basis.IDENTITY, Vector3(-0.2, 0, -0.17))])
	still.append([Ironwork.spun([Vector2(0, 0), Vector2(0.018, 0)], "#c9806e r0.3", 14), surface * Transform3D(Basis.IDENTITY, Vector3(-0.2, 0.024, -0.17))])
	part(Ironwork.join(still), Vector3.ZERO).visibility_range_end = 9.0
