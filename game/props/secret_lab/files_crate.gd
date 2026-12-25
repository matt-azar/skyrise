class_name LabFilesCrate
extends Prop
## A numbered crate that opens. Its front is pried off with a crowbar and hangs down on
## the last of its nails, or its lid goes back. What is in it is a LabFilesInside, from
## files_in_<inside>.gd, made the first time it is opened.

const WOOD := "lab_files_board"
const TRIM := "lab_files_pine_dark"
const THICK := 0.022

@export var number := "47-001"
@export var says := "CRATE"
@export var note := ""
@export var inside := "empty"
@export var wide := 0.86
@export var tall := 0.68
@export var deep := 0.64
## Opens from above.
@export var lid := false
## How far the front comes down.
@export var angle := 174.0

var is_pried := false
var is_open := false
var contents: LabFilesInside

var _hinge: Node3D
var _panel: Interactable
var _guard: CollisionShape3D
var _is_moving := false


func _ready() -> void:
	remember()
	var size := Vector3(wide, tall, deep)
	var art := LabFilesArt.new()
	var back := -deep / 2 + THICK / 2
	art.box(Vector3(wide - 0.02, tall, THICK), Vector3(0, tall / 2, back), WOOD)
	art.box(Vector3(wide - 0.02, THICK, deep - 0.02), Vector3(0, THICK / 2, 0), WOOD)
	if not lid:
		art.box(Vector3(wide - 0.02, THICK, deep - 0.02), Vector3(0, tall - THICK / 2, 0), WOOD)
	for side: float in [-1.0, 1.0]:
		art.box(Vector3(THICK, tall - 0.004, deep - 0.02), Vector3(side * (wide / 2 - THICK / 2 - 0.004), tall / 2, 0), WOOD)
		for y: float in [0.04, tall - 0.04]:
			art.box(Vector3(0.02, 0.075, deep), Vector3(side * (wide / 2 + 0.004), y, 0), TRIM)
	var front := pivot(Vector3(0, 0, deep / 2 - THICK / 2))
	_hinge = pivot(Vector3(0, tall, back)) if lid else front
	var board := LabFilesArt.new()
	_boards(art if lid else board, wide, tall, Vector3(0, tall / 2, deep / 2 - THICK / 2) if lid else Vector3(0, tall / 2, 0), true)
	if lid:
		_boards(board, wide, deep, Vector3(0, 0.005, deep / 2), false)
	part(art.build(), Vector3.ZERO)
	part(board.build(), Vector3.ZERO, _hinge)
	_letter(front)
	# Solid all round, but hollow, with the front of its own
	for wall: Array in [[Vector3(wide, tall, THICK), Vector3(0, tall / 2, back)], [Vector3(wide, THICK, deep), Vector3(0, THICK / 2, 0)], [Vector3(THICK, tall, deep), Vector3(-wide / 2, tall / 2, 0)], [Vector3(THICK, tall, deep), Vector3(wide / 2, tall / 2, 0)],
			[Vector3(wide, tall, THICK), Vector3(0, tall / 2, deep / 2)] if lid else [Vector3(wide, THICK, deep), Vector3(0, tall, 0)]]:
		Blocks.add_shape(self, "Side", wall[0], wall[1])
	Blocks.add_shape(self, "Guard", Vector3(wide, THICK, deep) if lid else Vector3(wide, tall, THICK), Vector3(0, tall, 0) if lid else Vector3(0, tall / 2, deep / 2 - 0.01))
	_guard = get_child(get_child_count() - 1) as CollisionShape3D
	_panel = handle("", Vector3(wide, 0.05, deep) if lid else Vector3(wide, tall, 0.05), Vector3(0, 0.0, deep / 2) if lid else Vector3(0, tall / 2, 0.012), _use, _hinge)
	_panel.name = "Panel"
	_prompt()
	Blocks.light_from_probes(self)
	if size.length() < 1.6:
		fade(self, 16.0)


## Stops drawing the lettering and other small parts from far away.
static func fade(prop: Node, reach: float) -> void:
	for node: Node in prop.find_children("*", "Label3D", true, false):
		(node as Label3D).visibility_range_end = reach




func capture() -> Variant:
	return {"pried": is_pried, "open": is_open, "inside": contents.capture() if contents != null else null}


func restore(state: Variant) -> void:
	is_pried = bool(state.pried)
	is_open = bool(state.open)
	if is_open or state.get("inside") != null:
		_make()
		if state.get("inside") != null:
			contents.restore(state.inside)
	_place(is_open)


## Opens it at once, for tests and pictures.
func open_now() -> void:
	is_pried = true
	is_open = true
	_make()
	_place(true)
	contents.opened()


func _use(_player: Player) -> void:
	if _is_moving:
		return
	if not is_pried and not Hands.has(self, LabFilesCrowbar.ID):
		sound("freight_knock_wood", Vector3(0, tall / 2, deep / 2), -10.0)
		Captions.say(self, "The crate is nailed shut. There is a crowbar by the door.")
		return
	_is_moving = true
	var first := not is_pried
	is_pried = true
	is_open = not is_open
	_make()
	contents.show()
	var tween := create_tween()
	if first:
		sound("lab_files_pry", Vector3(0, tall, deep / 2), -5.0, randf_range(0.93, 1.07))
		for i: int in 4: # In four pulls
			tween.tween_property(_hinge, "rotation:x", (-1.0 if lid else 1.0) * 0.05 * (i + 1), 0.12).set_trans(Tween.TRANS_BACK)
			tween.tween_interval(0.16)
	var to := _turned(is_open)
	tween.tween_property(_hinge, "rotation:x", to, 0.75 if is_open else 0.6).set_trans(Tween.TRANS_BOUNCE if is_open else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT if is_open else Tween.EASE_IN_OUT)
	tween.parallel().tween_callback(func() -> void: sound("lab_files_panel" if is_open else "lab_files_shut", Vector3(0, 0.1, deep / 2), -8.0)).set_delay(0.3 if is_open else 0.55)
	await tween.finished
	_is_moving = false
	_place(is_open)
	if is_open:
		contents.opened()
	else:
		contents.shut()


func _turned(on: bool) -> float:
	return 0.0 if not on else -deg_to_rad(112.0) if lid else deg_to_rad(angle)


func _place(on: bool) -> void:
	_hinge.rotation.x = _turned(on)
	_guard.disabled = on
	if contents != null:
		contents.visible = on
		contents.reach(on)
	_prompt()


func _prompt() -> void:
	_panel.prompt = "Close the crate" if is_open else "Open the crate" if is_pried else "Pry open %s" % number


func _make() -> void:
	if contents != null:
		return
	contents = (load("res://game/props/secret_lab/files_in_%s.gd" % inside) as GDScript).new() as LabFilesInside
	contents.name = "Inside"
	contents.crate = self
	contents.space = Vector3(wide - 0.06, tall - 0.05, deep - 0.05)
	contents.position = Vector3(0, THICK, 0)
	add_child(contents)
	contents.fill()
	LabFilesKit.letters(contents)
	Blocks.light_from_probes(contents)
	contents.hide()


## Upright boards, rails and a brace, facing +Z, or up if it is a lid.
func _boards(art: LabFilesArt, across: float, up: float, middle: Vector3, stands: bool) -> void:
	var count := roundi(across / 0.15)
	var each := across / count
	var lay := func(size: Vector2, at: Vector2, out: float, thick: float, wood: String, turn := 0.0) -> void:
		if stands:
			art.box(Vector3(size.x, size.y, thick), middle + Vector3(at.x, at.y, out), wood, Vector3(0, 0, turn))
		else:
			art.box(Vector3(size.x, thick, size.y), middle + Vector3(at.x, out, at.y), wood, Vector3(0, turn, 0))
	for i: int in count:
		lay.call(Vector2(each - 0.005, up - 0.006), Vector2((i + 0.5) * each - across / 2, 0), 0.0, THICK * 0.7, WOOD)
	for side: float in [-1.0, 1.0]:
		lay.call(Vector2(across, 0.08), Vector2(0, side * (up / 2 - 0.04)), 0.014, 0.018, TRIM)
		for i: int in 2: # Nail heads
			lay.call(Vector2(0.009, 0.009), Vector2((i - 0.5) * across * 0.8, side * (up / 2 - 0.04)), 0.0235, 0.002, "#6b6a66 r0.5 m0.6")


## The number, what it says is inside, and a warning. On a crate with a lid they stay on the front.
func _letter(front: Node3D) -> void:
	var out := THICK / 2 + 0.0105
	var ink := Color("2a231d")
	var top := tall / 2 + minf(tall * 0.16, 0.12)
	var lines: Array = [[number, 0.1, top, "sign"], [says, 0.062, top - 0.105, "sign"]]
	if not note.is_empty():
		lines.append([note, 0.042, top - 0.175, "sign_light"])
	for line: Array in lines:
		var label := words(line[0], line[1], Vector3(0, line[2], out), ink, line[3], front)
		var across := Lettering.font(line[3]).get_string_size(line[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * label.pixel_size
		label.pixel_size *= minf(1.0, (wide - 0.1) / across)
		label.shaded = true
