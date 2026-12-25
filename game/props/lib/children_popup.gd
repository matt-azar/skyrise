class_name LibChildrenPopup
extends Prop
## The giant pop-up book. Every sheet is hinged on the pages and stands up by the
## angle between them, as real paper does: a "v" is folded in the gutter and glued
## to both pages, and a "flap" stands on one of them. Nothing of paper is solid.
##
## The pictures, their places and the tabs are in data/grand_library/children_popup.json,
## which tools/assets/lib_children.py writes with the sheets.

signal turned(spread: int)

const DATA := "res://data/grand_library/children_popup.json"
const ART := "res://art/grand_library/children/popup_%s.webp"
const PAGE := "res://art/grand_library/children/popup_%s_page.webp"
const WIDE := 1.9 ## One page, in meters.
const DEEP := 3.0
const TOP := 0.135 ## The pages lie this high.
const SECONDS := 3.4 ## To turn a page.
const REWIND := 0.75
const SPRING := 5.0
const WINDOW := Vector2(0.673, 0.7) ## The lit window of the paper tower, in its own width and height.

var spread := 0
var goal := 0
## Tabs that are pulled, by spread: {"wood": true}.
var pulled: Dictionary = {}

var _spreads: Array = []
var _stands: Array[Node3D] = [] # One for each spread.
var _pieces: Array[Array] = [] # For each spread: {"fact", "nodes", "sway", "push", "at"}
var _tabs: Array[Interactable] = []
var _pull: Array[float] = [] # Each spread's tab, 0 in and 1 out.
var _page: Array[ShaderMaterial] = []
var _left: MeshInstance3D
var _right: MeshInstance3D
var _leaf: Node3D
var _front: MeshInstance3D
var _behind: MeshInstance3D
var _crank: Node3D
var _on: Interactable
var _back: Interactable
var _window: MeshInstance3D
var _glow: OmniLight3D
var _t := 0.0 # The leaf that is turning, 0 to 1.
var _step := 0 # 1 forward, -1 back, 0 at rest.
var _rewinding := false
var _inside: Area3D
var _reader: Player
var _last := Vector3.INF
var _rustled := 0.0
var _clock := 0.0
var _stood := false # On the pages, since they last turned.


func prepare() -> void:
	if _spreads.is_empty():
		_spreads = (Building.read_json(DATA) as Dictionary).spreads


func _ready() -> void:
	remember()
	prepare()
	for i: int in _spreads.size():
		var id := String(_spreads[i].id)
		var paper := _paper(load(PAGE % id) as Texture2D, 0.0)
		_page.append(paper)
		_pull.append(0.0)
	_left = part(_quad(Vector2(-WIDE, 0), Rect2(0, 0, 0.5, 1)), Vector3(0, TOP, 0))
	_right = part(_quad(Vector2(0, 0), Rect2(0.5, 0, 0.5, 1)), Vector3(0, TOP, 0))
	_leaf = pivot(Vector3(0, TOP + 0.004, 0))
	_front = part(_right.mesh, Vector3(0, 0.003, 0), _leaf)
	_behind = part(_left.mesh, Vector3(0, -0.003, 0), _leaf)
	_behind.rotation.z = PI
	_leaf.visible = false
	for i: int in _spreads.size():
		_build(i)
		await FloorManager.breathe(self)
	_make_crank()
	_back = handle("Turn back a page", Vector3(0.24, 0.16, 0.5), Vector3(-WIDE - 0.12, TOP + 0.02, 0.62), func(_p: Player) -> void: turn(-1))
	for part_of: Array in [[Vector3(0.34, 0.004, 0.09), Vector3(-WIDE - 0.1, TOP + 0.012, 0.62), 0.0], [Vector3(0.24, 0.004, 0.09), Vector3(-WIDE - 0.3, TOP - 0.05, 0.62), 0.42]]:
		box(part_of[0], part_of[1], "#8e2f2a r0.6").rotation.z = part_of[2]
	_inside = Area3D.new()
	_inside.collision_layer = 0
	_inside.collision_mask = 4
	add_child(_inside)
	Blocks.add_shape(_inside, "Shape", Vector3(WIDE * 1.9, 1.8, DEEP * 0.74), Vector3(0, 1.0, -0.1))
	_inside.body_entered.connect(func(body: Node3D) -> void:
		if body is Player:
			_reader = body
			_last = body.global_position
			_welcome())
	_inside.body_exited.connect(func(body: Node3D) -> void:
		if body == _reader:
			_reader = null)
	_glow = lamp(Vector3(0, 1.35, -0.45), Color("ffd2a0"), 0.0, 3.6)
	_settle()


func _paper(sheet: Texture2D, lantern: float) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = load("res://game/props/lib/children_paper.gdshader") as Shader
	made.set_shader_parameter(&"sheet", sheet)
	made.set_shader_parameter(&"lantern", lantern)
	return made


## Half of a spread, flat, from its edge at `corner.x`.
func _quad(corner: Vector2, uv: Rect2) -> ArrayMesh:
	return _sheet([Vector3(corner.x, 0, -DEEP / 2), Vector3(corner.x + WIDE, 0, -DEEP / 2), Vector3(corner.x + WIDE, 0, DEEP / 2), Vector3(corner.x, 0, DEEP / 2)], uv, Vector3.UP, null)


## Four corners from the top left, clockwise as seen from the front.
func _sheet(corners: Array[Vector3], uv: Rect2, normal: Vector3, material: Material) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	var ups: Array[Vector2] = [uv.position, uv.position + Vector2(uv.size.x, 0), uv.end, uv.position + Vector2(0, uv.size.y)]
	for i: int in [0, 1, 2, 0, 2, 3]:
		tool.set_normal(normal)
		tool.set_uv(ups[i])
		tool.add_vertex(corners[i])
	return tool.commit()


func _build(index: int) -> void:
	var facts: Dictionary = _spreads[index]
	var stand := pivot(Vector3(0, TOP + 0.006, 0))
	stand.name = String(facts.id).capitalize()
	_stands.append(stand)
	var picture := load(ART % facts.id) as Texture2D
	var plain := _paper(picture, 0.0)
	var shining := _paper(picture, 0.75)
	var whole := Vector2(facts.sheet[0], facts.sheet[1])
	var made: Array[Dictionary] = []
	for fact: Dictionary in facts.pieces:
		var material := shining if fact.has("glow") else plain
		var size := Vector2(fact.size[0], fact.size[1])
		var uv := Rect2(Vector2(fact.rect[0], fact.rect[1]) / whole, Vector2(fact.rect[2], fact.rect[3]) / whole)
		var nodes: Array[Node3D] = []
		for half: int in ([-1, 1] if fact.kind == "v" else [0]):
			var from := -size.x / 2 if half <= 0 else 0.0
			var to := size.x / 2 if half >= 0 else 0.0
			var cut := Rect2(uv.position + Vector2(uv.size.x * (from / size.x + 0.5), 0), Vector2(uv.size.x * (to - from) / size.x, uv.size.y))
			var node := part(_sheet([Vector3(from, size.y, 0), Vector3(to, size.y, 0), Vector3(to, 0, 0), Vector3(from, 0, 0)], cut, Vector3.BACK, material), Vector3.ZERO, stand)
			node.visibility_range_end = 0.0
			nodes.append(node)
		made.append({"fact": fact, "nodes": nodes, "sway": 0.0, "speed": 0.0, "at": Vector2(0, fact.z) if fact.kind == "v" else Vector2(fact.at[0], fact.at[1])})
		if fact.has("tab"):
			_make_tab(index, fact)
		if fact.id == "tower":
			_window = part(_sheet([Vector3(-0.017, 0.03, 0), Vector3(0.017, 0.03, 0), Vector3(0.017, -0.03, 0), Vector3(-0.017, -0.03, 0)], Rect2(0, 0, 1, 1), Vector3.BACK, Blocks.material("#ffc56e g4")), Vector3((WINDOW.x - 0.5) * size.x, (1.0 - WINDOW.y) * size.y, 0.006), nodes[0])
			_window.visibility_range_end = 0.0
			_window.visible = false
	_pieces.append(made)


## A tongue of card at the front edge of the book.
func _make_tab(index: int, fact: Dictionary) -> void:
	var x := clampf(fact.at[0] if fact.has("at") else 0.32, -1.2, 1.2)
	var slider := pivot(Vector3(x, 0.002, DEEP / 2), _stands[index])
	slider.name = "Tab"
	box(Vector3(0.24, 0.006, 0.3), Vector3(0, 0, 0.0), "#efe3c4 r0.9", slider)
	box(Vector3(0.24, 0.004, 0.035), Vector3(0, 0.003, 0.12), "#9c342c r0.8", slider)
	words("PULL", 0.062, Vector3(0, 0.005, 0.045), Color("3a2a1e"), "typed", slider).rotation.x = -PI / 2
	var hold := handle(fact.tab.words[0], Vector3(0.42, 0.2, 0.42), Vector3(0, 0.06, 0.05), func(_p: Player) -> void: pull(index), slider)
	_tabs.append(hold)


func _make_crank() -> void:
	var post := Vector3(2.16, 0.07, 1.12)
	lathe([Vector2(0.17, 0), Vector2(0.17, 0.03), Vector2(0.12, 0.05), Vector2(0.045, 0.09), Vector2(0.035, 0.3), Vector2(0.05, 0.34), Vector2(0.035, 0.38), Vector2(0.035, 0.78), Vector2(0.06, 0.82), Vector2(0.075, 0.88), Vector2(0.06, 0.94), Vector2(0.0, 0.97)], post, "lib_brass_loose")
	_crank = pivot(post + Vector3(0, 0.88, 0.09))
	cylinder(0.022, 0.1, Vector3(0, 0, -0.02), "lib_brass_loose", _crank).rotation.x = PI / 2
	box(Vector3(0.03, 0.24, 0.014), Vector3(0, 0.1, 0.03), "lib_brass_loose", _crank)
	var knob := cylinder(0.024, 0.11, Vector3(0, 0.2, 0.09), "#7c2a22 r0.35", _crank)
	knob.rotation.x = PI / 2
	Blocks.add_shape(self, "Post", Vector3(0.12, 0.95, 0.12), post + Vector3(0, 0.475, 0))
	_on = handle("Turn the page", Vector3(0.4, 0.62, 0.4), post + Vector3(0, 0.88, 0.06), func(_p: Player) -> void: turn(1))


## Turns one page, or all of them back after the last.
func turn(way: int) -> void:
	if _step != 0:
		return
	if way > 0 and spread == _spreads.size() - 1:
		_rewinding = true
		goal = 0
	else:
		goal = clampi(spread + way, 0, _spreads.size() - 1)
	if goal != spread:
		_begin(signi(goal - spread))


func _begin(step: int) -> void:
	_step = step
	_t = 0.0
	var low := spread if step > 0 else spread - 1 # The spread before the leaf.
	_leaf.visible = true
	_front.material_override = _page[low]
	_behind.material_override = _page[low + 1]
	_left.material_override = _page[low]
	_right.material_override = _page[low + 1]
	sound("lib_children_page", Vector3(0, 0.6, 0), -3.0, 1.35 if _rewinding else 1.0)
	if not _rewinding:
		sound("lib_children_crank", _crank.position, -9.0)
	_on.enabled = false
	_back.enabled = false
	_pose()


func _process(delta: float) -> void:
	_clock += delta
	if _step != 0:
		_t += delta / (REWIND if _rewinding else SECONDS)
		_crank.rotation.z -= delta * (9.0 if _rewinding else 4.4) * _step
		if _t >= 1.0:
			spread += _step
			_step = 0
			if spread != goal:
				_begin(signi(goal - spread))
			else:
				_rewinding = false
				_settle()
				sound("lib_children_rustle", Vector3(0, 0.6, 0), -10.0, 0.8)
				turned.emit(spread)
				_welcome()
		_pose()
	var moving := _step != 0
	for i: int in _pull.size():
		var to := 1.0 if pulled.get(_spreads[i].id, false) else 0.0
		if _pull[i] != to:
			_pull[i] = move_toward(_pull[i], to, delta * 1.4)
			moving = moving or i == spread
	moving = _brush(delta) or moving
	if moving and _step == 0:
		_pose()


## Paper gives way to whoever pushes past it, and trembles after.
func _brush(delta: float) -> bool:
	var busy := false
	var pace := 0.0
	var here := Vector3.INF
	if _reader != null and is_instance_valid(_reader):
		if _step == 0 and not _stood:
			_welcome()
		pace = (_reader.global_position - _last).length() / maxf(delta, 0.001)
		here = to_local(_reader.global_position)
		_last = _reader.global_position
		if pace > 0.4 and pace < 12.0:
			_rustled -= delta
	for piece: Dictionary in _pieces[spread]:
		var push := 0.0
		if here != Vector3.INF and pace > 0.3 and pace < 12.0:
			var at: Vector2 = piece.at
			var near := absf(here.z - at.y) if piece.fact.kind == "v" else Vector2(here.x, here.z).distance_to(at)
			if near < 0.62:
				push = (0.62 - near) * 0.9 * signf(at.y - here.z)
				if _rustled <= 0.0:
					_rustled = 0.55
					sound("lib_children_rustle", Vector3(here.x, 0.8, here.z), -13.0, randf_range(0.9, 1.25))
		if push == 0.0 and absf(piece.sway) < 0.001 and absf(piece.speed) < 0.004:
			piece.sway = 0.0
			piece.speed = 0.0
			continue
		busy = true
		piece.speed = (float(piece.speed) + (push * 60.0 - float(piece.sway) * 95.0) * minf(delta, 0.03)) * exp(-4.2 * delta)
		piece.sway = clampf(float(piece.sway) + float(piece.speed) * minf(delta, 0.03), -0.35, 0.35)
	return busy


## Everything as it is with no page turning.
func _settle() -> void:
	_stood = false
	if _window != null:
		_window.visible = pulled.get("city", false)
	_leaf.visible = false
	_left.material_override = _page[spread]
	_right.material_override = _page[spread]
	_on.enabled = true
	_on.prompt = "Turn back to the first page" if spread == _spreads.size() - 1 else "Turn the page"
	_back.enabled = spread > 0
	_back.collision_layer = Interactable.LAYER if spread > 0 else 0
	for i: int in _tabs.size():
		_tabs[i].enabled = i == spread
		_tabs[i].collision_layer = Interactable.LAYER if i == spread else 0
		_tabs[i].prompt = _tab_of(i).tab.words[1 if pulled.get(_spreads[i].id, false) else 0]
	_pose()


func _tab_of(index: int) -> Dictionary:
	for fact: Dictionary in _spreads[index].pieces:
		if fact.has("tab"):
			return fact
	return {}


func _pose() -> void:
	var angle := 0.0
	var low := spread
	if _step != 0:
		low = spread if _step > 0 else spread - 1
		var eased := smoothstep(0.0, 1.0, _t)
		angle = PI * (eased if _step > 0 else 1.0 - eased)
		_leaf.rotation.z = angle
	for i: int in _stands.size():
		var open := 0.0
		var lean := 0.0
		if _step == 0:
			open = PI if i == spread else 0.0
		elif i == low:
			open = PI - angle
			lean = angle / 2.0
		elif i == low + 1:
			open = angle
			lean = angle / 2.0 - PI / 2.0
		_stands[i].visible = open > 0.03
		if open > 0.03:
			_stands[i].rotation.z = lean
			_unfold(i, open)
	_glow.light_energy = 0.55 if _step == 0 else 0.55 * absf(cos(angle))


## Stands the pieces of a spread up for the angle between its pages.
func _unfold(index: int, open: float) -> void:
	var h := open / 2.0
	var tab := smoothstep(0.0, 1.0, _pull[index])
	(_stands[index].get_node(^"Tab") as Node3D).position.z = DEEP / 2 + tab * 0.13
	(_stands[index].get_node(^"Tab") as Node3D).visible = open > 3.0
	for piece: Dictionary in _pieces[index]:
		var fact: Dictionary = piece.fact
		var pull_by := tab if fact.has("tab") else 0.0
		var move := String(fact.tab.move) if fact.has("tab") else ""
		var nodes: Array[Node3D] = piece.nodes
		var sway := float(piece.sway) * smoothstep(0.6, 1.0, h / (PI / 2))
		if fact.kind == "v":
			_fold(nodes, h, float(fact.z), deg_to_rad(float(fact.lean)), sway, move, pull_by)
		else:
			_stand_flap(nodes[0], fact, h, sway, move, pull_by)
	if index == _spreads.size() - 1 and _window != null:
		_window.visible = tab > 0.6


func _fold(halves: Array[Node3D], h: float, z: float, lean: float, sway: float, move: String, by: float) -> void:
	var a := absf(lean)
	var way := signf(lean)
	var phi := atan(-sin(a) * cos(h) / (way * cos(a)))
	var crease := Vector3(0, cos(phi), sin(phi))
	for side: int in 2:
		var x := -1.0 if side == 0 else 1.0
		var g := Vector3(x * sin(a) * sin(h), sin(a) * cos(h), way * cos(a))
		var along := g * x
		var stand := Basis(along, crease, along.cross(crease).normalized())
		var at := Vector3(0, 0, z)
		stand = stand * Basis(Vector3.RIGHT, sway)
		match move:
			"rise": # The whole pack lifts off the page and tips forward.
				at += crease * 0.34 * by
				stand = stand * Basis(Vector3.RIGHT, 0.16 * by)
			"part": # Each half of the hedge swings back on the gutter, and lies down.
				stand = Basis(Vector3.UP, x * 0.95 * by) * stand * Basis(Vector3.RIGHT, 0.55 * by)
				at += Vector3(x * 0.75 * by, -0.02 * by, 0)
			"dive": # The tail starts below the page.
				at += crease * (-0.62 * (1.0 - by) + 0.05 * sin(_clock * 2.0) * by) * sin(h)
		halves[side].transform = Transform3D(stand, at)


func _stand_flap(node: Node3D, fact: Dictionary, h: float, sway: float, move: String, by: float) -> void:
	var x := float(fact.at[0])
	var across := Vector3(sin(h), cos(h), 0) if x > 0.0 else Vector3(sin(h), -cos(h), 0)
	var up := Vector3(-cos(h), sin(h), 0) if x > 0.0 else Vector3(cos(h), sin(h), 0)
	var page := Basis(across, up, Vector3.BACK)
	var lay := PI / 2 * atan(SPRING * cos(h)) / atan(SPRING)
	var tip := float(fact.fold) * lay + sway
	if move == "bow": # The wolf makes a bow, which is a lean over the hinge.
		tip += 0.42 * by
	node.transform = Transform3D(page * Basis(Vector3.UP, deg_to_rad(float(fact.turn))) * Basis(Vector3.RIGHT, tip), across * x + Vector3(0, 0, float(fact.at[1])))


## Pulls the tab of a spread, or pushes it back.
func pull(index: int) -> void:
	if index != spread or _step != 0:
		return
	var id := String(_spreads[index].id)
	pulled[id] = not pulled.get(id, false)
	var fact := _tab_of(index)
	_tabs[index].prompt = fact.tab.words[1 if pulled[id] else 0]
	sound("lib_children_slide", Vector3(0, 0.2, 1.5), -8.0)
	if pulled[id]:
		sound("lib_children_" + String(fact.tab.sound), Vector3(0, 0.9, -0.2), -5.0)


func _welcome() -> void:
	if _reader != null and _step == 0 and to_local(_reader.global_position).z < 0.9:
		_stood = true
		Lanthorn.stamp(self, "popup")


## True while a page is on its way over.
func is_turning() -> bool:
	return _step != 0


func capture() -> Variant:
	return {"spread": goal, "pulled": pulled}


func restore(state: Variant) -> void:
	spread = clampi(int((state as Dictionary).get("spread", 0)), 0, _spreads.size() - 1)
	goal = spread
	_step = 0
	_rewinding = false
	pulled = ((state as Dictionary).get("pulled", {}) as Dictionary).duplicate()
	for i: int in _pull.size():
		_pull[i] = 1.0 if pulled.get(_spreads[i].id, false) else 0.0
	_settle()
