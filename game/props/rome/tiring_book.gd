class_name RomeTiringBook
extends Prop
## The prompt-book: all of the play, on a desk, with leaves to turn and a ribbon to mark
## the place. Somebody who stands at it too long without turning a page is prompted.
##
## The desk is made in tools/floors/rome_tiring.py. The words are in play.json.

const PAGE := Vector2(0.27, 0.3726)
const MIDDLE := Vector3(0, 1.075, 0.02) ## The spine, halfway down.
const SLOPE := deg_to_rad(28.0)
const TURN_SECONDS := 0.5
const PATIENCE := 11.0
const HINT := "[A] [D]  Turn the page      [W] [S]  Scene      [1]-[5]  Act      [Space]  Lay the ribbon here      [Q]  Go to the ribbon      [Esc]  Step away"
const S := "rome_tiring_"
## Whispers there are recordings of: the start of the line, and its name in data/voices/rome_tiring.json.
const RECORDED: Dictionary[String, String] = {
	"Beware the Ides of March.": "p_ides", "The fault, dear Brutus, is not in our stars,": "p_fault", "Peace! count the clock.": "p_clock", "Cowards die many times before their deaths;": "p_cowards",
	"Speak, hands, for me!": "p_hands", "Friends, Romans, countrymen, lend me your ears;": "p_friends", "I am Cinna the poet, I am Cinna the poet.": "p_cinna", "There is a tide in the affairs of men,": "p_tide",
	"If we do meet again, why, we shall smile;": "p_smile", "This was the noblest Roman of them all.": "p_noblest", "Hence! home, you idle creatures, get you home.": "p_home",
}

## The open pair of pages, counting from 0.
var spread := 0
var ribbon := 0
var whispered := 0 ## For tests.

var _station: PropStation
var _book: Node3D
var _views: Array[SubViewport] = []
var _sheets: Array[RomeTiringPage] = []
var _paint: Array[ShaderMaterial] = [] # The right side, the left side, and the leaf between them.
var _leaf: MeshInstance3D
var _ribbon: MeshInstance3D
var _thick: Array[MeshInstance3D] = []
var _turning: Tween
var _next := -1
var _still := 0.0
var _at_line := 0
var _voice: Voice


func _ready() -> void:
	_book = pivot(MIDDLE)
	_book.rotation.x = SLOPE
	for i: int in 4: # Left, right, and the two sides of the turning leaf.
		var view := SubViewport.new()
		view.size = RomeTiringPage.SIZE
		view.disable_3d = true
		view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(view)
		var sheet := RomeTiringPage.new()
		view.add_child(sheet)
		_views.append(view)
		_sheets.append(sheet)
	for side: float in [-1.0, 1.0]:
		_thick.append(part(Blocks.box_mesh(Vector3(PAGE.x, 0.02, PAGE.y), "#d8c79c r0.9"), Vector3(side * PAGE.x / 2.0, -0.012, 0), _book))
	part(Blocks.box_mesh(Vector3(PAGE.x * 2.06, 0.008, PAGE.y + 0.02), "#4a1c18 r0.6"), Vector3(0, -0.028, 0), _book)
	for i: int in 3:
		_paint.append(_leaf_paint())
	_sheet_mesh(0).position = Vector3(0, 0.0, 0) # The right page lies at 0, the left at 1.
	_sheet_mesh(1)
	_leaf = _sheet_mesh(2)
	_leaf.visible = false
	_paint[0].set_shader_parameter(&"front", _views[1].get_texture())
	_paint[1].set_shader_parameter(&"back", _views[0].get_texture())
	_paint[1].set_shader_parameter(&"turn", 1.0)
	_paint[2].set_shader_parameter(&"front", _views[2].get_texture())
	_paint[2].set_shader_parameter(&"back", _views[3].get_texture())
	_make_tabs()
	_ribbon = part(Blocks.box_mesh(Vector3(0.006, 0.0012, PAGE.y + 0.07), "#a3141c r0.6"), Vector3(0.004, 0.0, 0.03), _book)
	_voice = Voice.add_to(self, Vector3(0.5, 1.5, 0.6), -14.0)
	_voice.earshot = 0.0
	_station = station("Read the prompt-book", HINT, Vector3(0.62, 0.3, 0.42), MIDDLE + Vector3(0, 0.05, 0), Vector3(0, 1.62, 0.66), Vector3(0, 1.1, 0.1))
	_station.field_of_view = 47.0
	var out := Vector3(0, 0, 0.012) + _book.basis.y * 0.45
	_station.view.position = MIDDLE + out - _station.position
	_station.view.basis = Basis(_book.basis.x, -_book.basis.z, _book.basis.y)
	_station.pressed.connect(_press)
	_station.began.connect(func() -> void:
		_still = 0.0
		set_process(true))
	_station.finished.connect(func() -> void:
		set_process(false)
		_voice.stop())
	remember()
	set_process(false)
	_settle()


func capture() -> Dictionary:
	return {"spread": spread, "ribbon": ribbon}


func restore(state: Dictionary) -> void:
	spread = clampi(int(state.get("spread", 0)), 0, spreads() - 1)
	ribbon = clampi(int(state.get("ribbon", 0)), 0, spreads() - 1)
	_settle()


func spreads() -> int:
	return floori(RomeTiringPage.layout().size() / 2.0)


## The scene at the open place.
func scene_now() -> String:
	var pages := RomeTiringPage.layout()
	var here := String(pages[spread * 2 + 1].scene)
	return here if not here.is_empty() else String(pages[spread * 2].scene)


func _leaf_paint() -> ShaderMaterial:
	var paint := ShaderMaterial.new()
	paint.shader = load("res://game/props/rome/tiring_leaf.gdshader") as Shader
	paint.set_shader_parameter(&"wide", PAGE.x)
	return paint


func _sheet_mesh(which: int) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = PAGE
	plane.subdivide_width = 20
	plane.material = _paint[which]
	var made := part(plane, Vector3.ZERO, _book)
	made.custom_aabb = AABB(Vector3(-0.3, -0.05, -0.2), Vector3(0.6, 0.4, 0.4))
	return made


func _make_tabs() -> void:
	for i: int in 5:
		var at := Vector3(PAGE.x + 0.012, -0.006 - i * 0.0015, -0.15 + i * 0.066)
		part(Blocks.box_mesh(Vector3(0.036, 0.002, 0.05), ["#a3141c r0.8", "#2f5a48 r0.8", "#a8792a r0.8", "#2f4a78 r0.8", "#5b3a66 r0.8"][i]), at, _book)
		var numeral := words(RomeTiringPage.ACTS[i], 0.022, at + Vector3(0.004, 0.002, 0), Color("f3e6c4"), "serif_bold", _book)
		numeral.rotation.x = -PI / 2.0


func _press(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed(&"right"):
		turn_to(spread + 1)
	elif event.is_action_pressed(&"left"):
		turn_to(spread - 1)
	elif event.is_action_pressed(&"back"):
		_go_scene(1)
	elif event.is_action_pressed(&"forward"):
		_go_scene(-1)
	elif event.is_action_pressed(&"extra"):
		turn_to(ribbon)
	elif event.is_action_pressed(&"fire"):
		ribbon = spread
		_still = 0.0
		sound(S + "cloth", MIDDLE, -16.0, 1.4)
		_place_ribbon()
		Captions.say(self, "The ribbon lies at Act %s, scene %s." % [scene_now()[0], scene_now()[2]] if not scene_now().is_empty() else "The ribbon lies at the front.", 2.5)
	elif event is InputEventMouseButton and event.is_pressed():
		match (event as InputEventMouseButton).button_index:
			MOUSE_BUTTON_LEFT, MOUSE_BUTTON_WHEEL_DOWN:
				turn_to(spread + 1)
			MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_WHEEL_UP:
				turn_to(spread - 1)
	else:
		var act := Captions.picked(event)
		if act >= 0 and act < 5:
			open_at("%d.1" % (act + 1))


func open_at(scene: String) -> void:
	turn_to(floori(RomeTiringPage.start_of(scene) / 2.0))


func _go_scene(step: int) -> void:
	var ids := Rome.SCENES.keys()
	var now := ids.find(scene_now())
	if step < 0 and now >= 0 and floori(RomeTiringPage.start_of(ids[now]) / 2.0) < spread:
		step = 0
	open_at(ids[clampi(now + step, 0, ids.size() - 1)])


func turn_to(to: int) -> void:
	to = clampi(to, 0, spreads() - 1)
	_still = 0.0
	_at_line = 0
	if _turning != null and _turning.is_running():
		_turning.kill()
		_settle()
	if to == spread:
		return
	var ahead := to > spread
	var low := mini(spread, to)
	var high := maxi(spread, to)
	_draw_page(0, low * 2)
	_draw_page(1, high * 2 + 1)
	_draw_page(2, low * 2 + 1)
	_draw_page(3, high * 2)
	spread = to
	_leaf.visible = true
	_ribbon.visible = false
	sound("page", MIDDLE, -8.0, randf_range(0.85, 0.95))
	_turning = create_tween()
	_turning.tween_method(func(amount: float) -> void: _paint[2].set_shader_parameter(&"turn", amount), 0.0 if ahead else 1.0, 1.0 if ahead else 0.0, TURN_SECONDS).set_trans(Tween.TRANS_SINE)
	_turning.tween_callback(_settle)


func _draw_page(which: int, page: int, mark := -1) -> void:
	_sheets[which].show_page(page, mark)
	_views[which].render_target_update_mode = SubViewport.UPDATE_ONCE


func _settle() -> void:
	_draw_page(0, spread * 2)
	_draw_page(1, spread * 2 + 1)
	_leaf.visible = false
	var share := float(spread) / spreads()
	_thick[0].scale.y = 0.25 + share
	_thick[1].scale.y = 1.25 - share
	for i: int in 2:
		_thick[i].position.y = -0.024 + _thick[i].scale.y * 0.01
	_place_ribbon()


func _place_ribbon() -> void:
	_ribbon.visible = true
	_ribbon.position.y = 0.012 if ribbon == spread else -0.014


## A whisper of the next line on the open pages.
func _process(delta: float) -> void:
	_still += delta
	if _still < PATIENCE:
		return
	_still = PATIENCE - 7.0
	var found: Array = []
	for side: int in 2:
		var lines: Array = RomeTiringPage.layout()[spread * 2 + side].lines
		for i: int in lines.size():
			if lines[i].kind == "verse" and not String(lines[i].say).is_empty():
				found.append([side, i, String(lines[i].say)])
	if found.is_empty():
		return
	var pick: Array = found[_at_line % found.size()]
	for ahead: Array in found.slice(_at_line, _at_line + 14): # Better a line she can really be heard to say.
		if RECORDED.has(ahead[2]):
			pick = ahead
			break
	_at_line = found.find(pick) + 1
	whispered += 1
	for side: int in 2:
		_draw_page(side, spread * 2 + side, int(pick[1]) if side == pick[0] else -1)
	if RECORDED.has(pick[2]):
		_voice.speak("rome_tiring/" + RECORDED[pick[2]])
	else:
		sound(S + "whisper_%d" % randi_range(0, 2), Vector3(0.5, 1.5, 0.6), -18.0)
	Captions.say(self, "(whispered)  " + String(pick[2]), 3.6)
