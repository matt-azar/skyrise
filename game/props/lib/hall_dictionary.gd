class_name LibHallDictionary
extends Prop
## The big dictionary on its stand: Webster's Unabridged of 1913, or 18,000 words of it.
## Typing a word turns to it. Numbers follow what it says to see, and when nobody is
## there it lies open at the word of the day.

const PAGES := Vector2i(1840, 1240) ## Both pages, in pixels.
const SIZE := Vector2(0.82, 0.5526)
const SLOPE := 24.0
const MIDDLE := Vector3(0, 1.045, 0.0)
const NEAR := 7.0
const HINT := "Type a word      [↑] [↓]  Next, last      [1]-[5]  See also      [Tab]  Word of the day      [Esc]  Step away"

var typed := ""
var word := ""

var _station: PropStation
var _paper: SubViewport
var _leaf: LibHallDictionaryPage
var _strip: Label3D
var _timer: Timer


func _ready() -> void:
	var tilt := pivot(MIDDLE)
	tilt.rotation.x = deg_to_rad(SLOPE)
	var pieces: Array[Array] = [
		[Ironwork.box(Vector3(SIZE.x + 0.03, 0.012, SIZE.y + 0.03), 0.0, "#22355c r0.5"), Vector3(0, -0.03, 0)],
		[Ironwork.box(Vector3(0.03, 0.03, SIZE.y + 0.03), 0.0, "#22355c r0.5"), Vector3(0, -0.028, 0)],
	]
	for side: float in [-1.0, 1.0]:
		for i: int in 3:
			pieces.append([Ironwork.box(Vector3(SIZE.x / 2.0 - i * 0.004, 0.011, SIZE.y - i * 0.002), 0.0, "#d9ccaa r0.95" if i != 1 else "#cdbf9b r0.95"), Vector3(side * SIZE.x / 4.0, -0.019 + i * 0.0085, 0)])
		for i: int in 9: # The thumb notches
			pieces.append([Ironwork.box(Vector3(0.012, 0.012, 0.014), 0.0, "#1b1a19 r0.6"), Vector3(side * SIZE.x / 2.0, -0.012, (i - 4) * 0.052)])
	pieces.append([Ironwork.box(Vector3(0.012, 0.0015, SIZE.y + 0.12), 0.0, "#22355c r0.5"), Vector3(0.03, 0.0045, 0.05)])
	part(Ironwork.join(pieces), Vector3.ZERO, tilt)
	_paper = SubViewport.new()
	_paper.size = PAGES
	_paper.disable_3d = true
	_paper.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_paper)
	_leaf = LibHallDictionaryPage.new()
	_leaf.size = PAGES
	_paper.add_child(_leaf)
	var paint := StandardMaterial3D.new()
	paint.roughness = 0.9
	paint.albedo_texture = _paper.get_texture()
	paint.emission_enabled = true
	paint.emission_texture = paint.albedo_texture
	paint.emission_energy_multiplier = 0.16
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var sheet := QuadMesh.new()
	sheet.size = SIZE
	sheet.material = paint
	part(sheet, Vector3(0, 0.0042, 0), tilt).rotation.x = -PI / 2.0
	_strip = words("", 0.026, MIDDLE + Vector3(0, 0.155, -0.29), Color("ffe2b0"), "typed")
	_strip.no_depth_test = false
	var normal := tilt.basis.y
	_station = station("Look up a word", HINT, Vector3(0.84, 0.36, 0.5), MIDDLE + Vector3(0, 0.05, 0), MIDDLE + normal * 0.6 + tilt.basis.z * 0.03, MIDDLE)
	_station.field_of_view = 58.0
	_station.began.connect(_open)
	_station.finished.connect(_leave)
	_station.pressed.connect(_on_pressed)
	_timer = Timer.new()
	_timer.wait_time = 0.5
	_timer.autostart = true
	_timer.timeout.connect(_wait_for_reader)
	add_child(_timer)


## Reads the words only when somebody comes near, on another thread.
func _wait_for_reader() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if LibHallWords.is_ready():
		_timer.stop()
		if word.is_empty():
			look_up(LibHallWords.of_today())
	elif player != null and player.global_position.distance_to(global_position) < NEAR:
		LibHallWords.begin()


func _open() -> void:
	typed = ""
	LibHallWords.finish()
	if word.is_empty():
		look_up(LibHallWords.of_today())
	_tell()


func _leave() -> void:
	typed = ""
	_strip.text = ""
	look_up(LibHallWords.of_today())


## Turns to a word, or to the first one after it.
func look_up(wanted: String) -> void:
	var found := LibHallWords.nearest(wanted)
	if found == word:
		return
	word = found
	_leaf.show_word(word, word == LibHallWords.of_today() and typed.is_empty())
	_paper.render_target_update_mode = SubViewport.UPDATE_ONCE
	if _station.in_use():
		sound("page", MIDDLE, -12.0, randf_range(0.85, 1.05))


func _tell() -> void:
	if typed.is_empty():
		_strip.text = ""
	else:
		_strip.text = typed + "_" if word.begins_with(typed) else typed + "_   (not in it)"


func _on_pressed(event: InputEvent) -> void:
	var press := event as InputEventKey
	if press == null or not press.pressed:
		return
	var code := press.keycode if press.keycode != KEY_NONE else press.physical_keycode
	if code >= KEY_A and code <= KEY_Z:
		typed = (typed + String.chr(code).to_lower()).left(24)
	elif code == KEY_MINUS or code == KEY_APOSTROPHE:
		typed += "-" if code == KEY_MINUS else "'"
	elif code == KEY_BACKSPACE:
		typed = typed.left(-1)
	elif code == KEY_ENTER or code == KEY_KP_ENTER or code == KEY_SPACE:
		typed = ""
		_tell()
		return
	elif code == KEY_TAB:
		typed = ""
		look_up(LibHallWords.of_today())
		_tell()
		return
	elif code in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]:
		typed = ""
		look_up(LibHallWords.beside(word, 1 if code in [KEY_DOWN, KEY_RIGHT] else -1))
		_tell()
		return
	elif code >= KEY_1 and code <= KEY_5:
		if code - KEY_1 < _leaf.also.size():
			typed = ""
			look_up(_leaf.also[code - KEY_1])
			_tell()
		return
	else:
		return
	if not typed.is_empty():
		look_up(typed)
	_tell()
