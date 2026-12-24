class_name RestCellarPress
extends Prop
## The office's little platen press, which prints the menu. The player chooses a title and a
## motto, or sets them letter by letter, then a border and an ornament, inks the type and
## pulls the lever. Every menu in the house follows. The last cards dry on a string.

const PAPER := Vector2(0.17, 0.251)
const KEPT := 3
const LONGEST: Array[int] = [16, 28] ## Letters in a title and in a motto set by hand.
const BED := Vector3(0, 1.0, 0.2)
const NAMES: Array[String] = ["Title", "Motto", "Border", "Ornament"]
const HINT := "[W] [S]  Part      [A] [D]  Other type      [Space] or click  Ink, then pull      [Esc]  Leave"
const BY_HAND := "Type the letters      [Backspace]  Take one out      [Enter]  Done      [Up] [Down]  Part      [Left] [Right]  Other type"

## The place of each part in its tray. In the first two, the one past the end is by hand.
var choice: Array[int] = [0, 0, 0, 0]
var by_hand: Array[String] = ["", ""]
var line := 0
var inked := false
var printed: Array = [] ## The last cards, newest first.

var _station: PropStation
var _views: Array[SubViewport] = []
var _cards: Array[RestCellarCard] = []
var _hung: Array[MeshInstance3D] = []
var _takes: Array[Interactable] = []
var _lever: Node3D
var _platen: Node3D
var _roller: Node3D
var _fresh: MeshInstance3D
var _busy := false


func _ready() -> void:
	remember()
	for i: int in KEPT + 1: # The type on the bed, and the cards on the string.
		var view := SubViewport.new()
		view.size = RestCellarCard.SIZE
		view.disable_3d = true
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(view)
		var card := RestCellarCard.new()
		view.add_child(card)
		_views.append(view)
		_cards.append(card)
	await FloorManager.breathe(self)
	var form := _sheet(_views[0])
	form.rotation.x = -PI / 2.0 + 0.35
	form.position = BED + Vector3(0, 0.016, 0)
	_platen = pivot(BED + Vector3(0, 0.02, -0.17))
	_platen.rotation.x = -0.95
	rounded(Vector3(0.25, 0.022, 0.31), 0.006, Vector3(0, 0.0, 0.155), "#1e1f21 r0.45 m0.5", _platen)
	rounded(Vector3(0.21, 0.004, 0.27), 0.001, Vector3(0, -0.013, 0.155), "#d9ceb0 r0.9", _platen)
	_lever = pivot(Vector3(0.24, 0.98, 0.02))
	tube([Vector3.ZERO, Vector3(0.02, 0.12, 0.0), Vector3(0.02, 0.3, 0.05)] as Array[Vector3], 0.011, "#a9adae r0.3 m0.85", _lever)
	RestCellarThings.turned(_lever, [Vector2(0, 0), Vector2(0.014, 0.004), Vector2(0.019, 0.05), Vector2(0.015, 0.1), Vector2(0, 0.106)], "rest_wood_loose", Vector3(0.02, 0.29, 0.05))
	_lever.rotation.x = -0.5
	_roller = pivot(BED + Vector3(0, 0.11, -0.12))
	cylinder(0.018, 0.21, Vector3.ZERO, "#181614 r0.25", _roller).rotation.z = PI / 2.0
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.11, 0, 0), Vector3(side * 0.125, 0.0, 0), Vector3(side * 0.125, 0.04, -0.1)] as Array[Vector3], 0.005, "#a9adae r0.3 m0.85", _roller)
	_fresh = _sheet(_views[1])
	_fresh.visible = false
	for i: int in KEPT:
		var card := _sheet(_views[i + 1])
		card.position = Vector3((i - 1) * 0.24, 1.86 - 0.012 * (1 - absi(i - 1)), -0.3)
		card.rotation.z = 0.03 * (i - 1)
		_hung.append(card)
		var peg := box(Vector3(0.012, 0.045, 0.018), Vector3(0, PAPER.y / 2.0 + 0.004, 0.004), "#b08a58 r0.8", card)
		peg.visibility_range_end = 8.0
		_takes.append(handle("Take the menu card", Vector3(PAPER.x, PAPER.y, 0.06), card.position, func(player: Player) -> void: _give(player, i)))
	_station = station("Print the menu", HINT, Vector3(0.8, 0.55, 0.6), Vector3(0, 1.1, 0.05), Vector3(0.0, 1.62, 0.72), Vector3(0, 1.06, 0.12))
	_station.field_of_view = 46.0
	_station.began.connect(func() -> void: _select(line))
	_station.finished.connect(func() -> void: _compose(-1))
	_station.pressed.connect(_press)
	_compose(-1)
	_show()


func _sheet(view: SubViewport) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = PAPER
	quad.material = _paper(view)
	return part(quad, Vector3.ZERO)


static func _paper(view: SubViewport) -> StandardMaterial3D:
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = view.get_texture()
	paper.emission_enabled = true
	paper.emission_texture = paper.albedo_texture
	paper.emission_energy_multiplier = 0.14
	paper.roughness = 0.9
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return paper


## What is on the bed now.
func card() -> Dictionary:
	return {"title": _text(0), "motto": _text(1), "border": choice[2], "ornament": choice[3]}


func _tray(which: int) -> Array:
	match which:
		0:
			return RestCellarThings.data().titles
		1:
			return RestCellarThings.data().mottos
		2:
			return RestCellarCard.BORDERS
	return RestCellarCard.ORNAMENTS


func _text(which: int) -> String:
	var tray := _tray(which)
	return by_hand[which] if choice[which] >= tray.size() else String(tray[choice[which]])


## True while the line being set takes letters.
func is_by_hand() -> bool:
	return line < 2 and choice[line] >= _tray(line).size()


func capture() -> Dictionary:
	return {"choice": choice, "by_hand": by_hand, "printed": printed}


func restore(state: Dictionary) -> void:
	var was: Array = state.get("choice", choice)
	for i: int in 4:
		choice[i] = clampi(int(was[i]), 0, _tray(i).size() - (0 if i < 2 else 1))
	var letters: Array = state.get("by_hand", by_hand)
	for i: int in 2:
		by_hand[i] = String(letters[i]).left(LONGEST[i])
	printed = Array(state.get("printed", [])).duplicate(true)
	_compose(-1)
	_show()


func _draw_card(which: int, facts: Dictionary, lit := -1, with_ink := true, caret := false) -> void:
	_cards[which].show_card(facts, lit, with_ink, caret)
	_views[which].render_target_update_mode = SubViewport.UPDATE_ONCE


func _compose(lit: int) -> void:
	_draw_card(0, card(), lit, inked, is_by_hand())


func _show() -> void:
	for i: int in KEPT:
		var there := i < printed.size()
		_hung[i].visible = there
		_takes[i].collision_layer = Interactable.LAYER if there else 0
		if there:
			_draw_card(i + 1, printed[i])


# --- Using it


func _select(which: int) -> void:
	line = posmod(which, 4)
	_station.say_hint(BY_HAND if is_by_hand() else HINT)
	_compose(line)
	var tray := _tray(line)
	Captions.say(self, "%s: %s" % [NAMES[line], "set by hand" if is_by_hand() else String(tray[choice[line]])], 2.5)


func _press(event: InputEvent) -> void:
	if _busy:
		return
	var pressed_key := event as InputEventKey
	if pressed_key != null and pressed_key.pressed and is_by_hand() and _write(pressed_key):
		return
	if event.is_echo():
		return
	if event.is_action_pressed(&"forward") or event.is_action_pressed(&"back"):
		sound("rome_tiring_tick", BED, -14.0)
		_select(line + (1 if event.is_action_pressed(&"back") else -1))
	elif event.is_action_pressed(&"left") or event.is_action_pressed(&"right"):
		var count := _tray(line).size() + (1 if line < 2 else 0)
		choice[line] = posmod(choice[line] + (1 if event.is_action_pressed(&"right") else -1), count)
		inked = false
		sound("rome_tiring_tick", BED, -10.0, 1.2)
		_select(line)
	elif event.is_action_pressed(&"fire") or event.is_action_pressed(&"interact"):
		pull()


## Takes a letter for the line set by hand. False if the key means something else.
func _write(event: InputEventKey) -> bool:
	var code := event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
	if code in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
		return false
	if code == KEY_ENTER or code == KEY_KP_ENTER:
		_select(line + 1)
		return true
	if code == KEY_BACKSPACE:
		by_hand[line] = by_hand[line].left(-1)
	else:
		var letter := String.chr(event.unicode) if event.unicode >= 32 else ""
		if letter.is_empty() and (code == KEY_SPACE or code >= KEY_0 and code <= KEY_9 or code >= KEY_A and code <= KEY_Z):
			letter = String.chr(code).to_lower()
		if letter.is_empty():
			return true
		if by_hand[line].is_empty():
			letter = letter.to_upper()
		if by_hand[line].length() >= LONGEST[line]:
			Captions.say(self, "The stick is full.", 1.5)
			return true
		by_hand[line] += letter
	inked = false
	sound("greenhouse_type", BED, -14.0, randf_range(1.0, 1.2))
	_compose(line)
	return true


## Inks the type, and the next time pulls the lever.
func pull() -> void:
	if _busy:
		return
	_busy = true
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	if not inked:
		sound("rome_tiring_ink", BED, -6.0)
		for z: float in [0.13, -0.12, 0.13, -0.12]:
			tween.tween_property(_roller, ^"position", BED + Vector3(0, 0.036 - z * 0.36, z), 0.28)
		tween.tween_property(_roller, ^"position", BED + Vector3(0, 0.11, -0.12), 0.2)
		tween.tween_callback(func() -> void:
			inked = true
			_busy = false
			_compose(-1)
			Captions.say(self, "Inked. Now the lever.", 2.0))
		return
	tween.tween_property(_lever, ^"rotation:x", 0.9, 0.55)
	tween.parallel().tween_property(_platen, ^"rotation:x", 0.31, 0.55)
	tween.tween_callback(sound.bind("rome_tiring_press", BED, -2.0))
	tween.tween_interval(0.3)
	tween.tween_property(_lever, ^"rotation:x", -0.5, 0.5)
	tween.parallel().tween_property(_platen, ^"rotation:x", -0.95, 0.5)
	tween.tween_callback(_come_out)


func _come_out() -> void:
	printed.push_front(card())
	if printed.size() > KEPT:
		printed.resize(KEPT)
	var newest: Dictionary = printed[0]
	_draw_card(1, newest)
	_fresh.visible = true
	_hung[0].visible = false
	sound("page", BED, -4.0)
	var from := Transform3D(Basis(Vector3.RIGHT, -PI / 2.0 + 0.35), BED + Vector3(0, 0.03, 0))
	var near := Transform3D(Basis(Vector3.RIGHT, -0.75), Vector3(0, 1.3, 0.34)) # Held up to be read.
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_method(func(t: float) -> void: _fresh.transform = from.interpolate_with(near, t), 0.0, 1.0, 0.45)
	tween.tween_interval(1.3)
	tween.tween_method(func(t: float) -> void: _fresh.transform = near.interpolate_with(_hung[0].transform, t), 0.0, 1.0, 0.5)
	tween.tween_callback(func() -> void:
		_fresh.visible = false
		_busy = false
		inked = false
		_show()
		_compose(line if _station.in_use() else -1))
	fact("restaurant_menu")
	var home := Personne.of(self)
	if home != null:
		home.memory["menu"] = newest.duplicate()
		home.tell(&"menu", {"title": newest.title, "motto": newest.motto})
	Captions.say(self, "“%s.” Every menu in the house will say so by supper." % String(newest.title).trim_suffix("."), 3.5)


func _give(player: Player, which: int) -> void:
	if _busy or which >= printed.size():
		return
	var facts: Dictionary = printed[which]
	printed.remove_at(which)
	var held := Held.new(&"menu_card", "Menu card", Vector3(0.17, 0.01, 0.25))
	var view := SubViewport.new()
	view.size = RestCellarCard.SIZE
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	held.add_child(view)
	var page := RestCellarCard.new()
	view.add_child(page)
	page.show_card(facts)
	var quad := QuadMesh.new()
	quad.size = PAPER
	quad.material = _paper(view)
	RestCellarThings.meshed(held, quad, Vector3(0, 0.004, 0)).rotation.x = -PI / 2.0
	held.pose = Transform3D(Basis(Vector3.RIGHT, 1.3), Vector3(0.16, -0.12, -0.42))
	held.data = facts.duplicate()
	held.verb = "Read it aloud"
	held.on_use = func(_by: Player) -> void: Captions.say(held, "“%s. %s” Seven courses, at eight o'clock." % [facts.title, facts.motto], 4.0)
	sound("page", _hung[which].position, -8.0)
	Hands.of(player).take(held)
	_show()
