class_name LibChildrenStory
extends Prop
## Story hour. The bell starts a recording of the tale that stands in front. Its pictures
## show on the magic lantern's screen, and the voice comes from the speaker below it.
##
## The tales are in data/grand_library/children_tales.json and data/voices/lib_children.json.

signal ended(tale: String, whole: bool)

const DATA := "res://data/grand_library/children_tales.json"
const SLIDE := "res://art/grand_library/children/story_%s_%d.webp"
const CHAIR := Vector3(0.95, 0, -0.85)
const FACING := -48.0 ## The chair and the screen look at the rug.
const SCREEN := Vector3(1.86, 1.98, -1.72)
const WIDE := 1.3
const NEAR := 5.5 ## Leaving this far behind isn't staying for the story.
const BREATH := 0.55
const CLOTHS: Array[String] = ["#5c7f73 r0.75", "#a33a2c r0.75", "#22355c r0.75", "#8a6a3a r0.75"]

var chosen := 0
var heard: Dictionary = {}

var _tales: Array = []
var _roll: Node3D
var _seat: Seat
var _voice: Voice
var _screen: ShaderMaterial
var _lens: OmniLight3D
var _title: Label3D
var _bell: Node3D
var _ring: Interactable
var _books: Array[Node3D] = []
var _tale := -1 # Being read.
var _line := 0
var _wait := 0.0
var _speaking := false
var _stayed := true
var _picture := -1
var _turn := 1.0
var _light := 0.0
var _swing := 0.0
var _phase := 0.0
var _clock := 0.0
var _bell_swing := 0.0


func prepare() -> void:
	if _tales.is_empty():
		_tales = (Building.read_json(DATA) as Dictionary).tales


func _ready() -> void:
	remember()
	prepare()
	var facing := Basis(Vector3.UP, deg_to_rad(FACING))
	_roll = pivot(CHAIR)
	_roll.basis = facing
	for child: Node in get_children():
		if child is Seat or String(child.name).begins_with("Rockingchair"):
			child.reparent(_roll, false)
			(child as Node3D).position = Vector3(0, -0.1, 0) if not child is Seat else Vector3(0, 0.45, 0.02)
			(child as Node3D).rotation = Vector3.ZERO
			if child is Seat:
				_seat = child
	_make_screen(facing)
	await FloorManager.breathe(self)
	_make_lantern()
	_make_table()
	_make_books()
	_voice = Voice.add_to(self, Vector3(SCREEN.x, 0.6, SCREEN.z), 1.0)
	_voice.earshot = 7.0
	_voice.said.connect(func(_id: String) -> void:
		_speaking = false
		_wait = BREATH
		_line += 1)
	_choose(chosen)


func _make_screen(facing: Basis) -> void:
	var stand := pivot(Vector3(SCREEN.x, 0, SCREEN.z))
	stand.basis = facing
	var middle := Vector3(0, SCREEN.y, 0)
	for x: float in [-1.0, 1.0]:
		tube([Vector3(x * 0.3, 0.02, 0.2), Vector3(x * 0.72, 0.5, 0), Vector3(x * 0.72, SCREEN.y + 0.74, 0)], 0.016, "lib_oak_loose", stand)
		ball(0.032, Vector3(x * 0.72, SCREEN.y + 0.76, 0), "lib_brass_loose", stand)
	for y: float in [-0.69, 0.7]:
		tube([Vector3(-0.72, SCREEN.y + y, 0), Vector3(0.72, SCREEN.y + y, 0)], 0.018, "lib_oak_loose", stand)
	box(Vector3(WIDE + 0.07, WIDE + 0.07, 0.006), middle + Vector3(0, 0, -0.006), "#22355c r0.9", stand)
	rounded(Vector3(0.44, 0.5, 0.24), 0.02, Vector3(0, 0.25, -0.02), "lib_oak_dark_loose", stand)
	box(Vector3(0.34, 0.36, 0.004), Vector3(0, 0.27, 0.102), "#a8916a r1", stand)
	for x: float in [-0.11, 0.0, 0.11]:
		box(Vector3(0.014, 0.38, 0.012), Vector3(x, 0.27, 0.106), "lib_oak_loose", stand)
	_screen = ShaderMaterial.new()
	_screen.shader = load("res://game/props/lib/children_slide.gdshader") as Shader
	var sheet := QuadMesh.new()
	sheet.size = Vector2.ONE * WIDE
	sheet.material = _screen
	part(sheet, middle, stand).name = "Screen"
	var card := box(Vector3(0.86, 0.13, 0.008), Vector3(0, SCREEN.y - 0.8, 0.016), "#d9c9a0 r0.95", stand)
	card.name = "Card"
	_title = words("", 0.045, Vector3(0, SCREEN.y - 0.8, 0.022), Color("2c211a"), "serif", stand)


## The magic lantern: japanned tin, a brass lens and a chimney, on a stool.
func _make_lantern() -> void:
	var stand := pivot(Vector3(-1.5, 0, -0.3))
	var way := SCREEN - (stand.position + Vector3(0, 0.98, 0))
	stand.rotation.y = atan2(way.x, way.z)
	for i: int in 3:
		var a := TAU * i / 3.0
		tube([Vector3(sin(a) * 0.2, 0, cos(a) * 0.2), Vector3(sin(a) * 0.1, 0.72, cos(a) * 0.1)], 0.015, "lib_oak_loose", stand)
	cylinder(0.17, 0.03, Vector3(0, 0.735, 0), "lib_oak_loose", stand)
	var body := pivot(Vector3(0, 0.75, 0), stand)
	body.rotation.x = -atan2(way.y, Vector2(way.x, way.z).length()) * 0.9
	rounded(Vector3(0.17, 0.2, 0.22), 0.012, Vector3(0, 0.13, -0.02), "#1d2740 r0.35 m0.3", body)
	box(Vector3(0.18, 0.008, 0.23), Vector3(0, 0.035, -0.02), "lib_brass_loose", body)
	for one: Array in [[0.052, 0.09, 0.13], [0.043, 0.09, 0.2], [0.05, 0.02, 0.25]]:
		cylinder(one[0], one[1], Vector3(0, 0.13, one[2]), "lib_brass_loose", body).rotation.x = PI / 2
	cylinder(0.04, 0.004, Vector3(0, 0.13, 0.262), "#ffe6b8 g2.2", body).rotation.x = PI / 2
	lathe([Vector2(0.05, 0), Vector2(0.05, 0.03), Vector2(0.032, 0.05), Vector2(0.032, 0.13), Vector2(0.06, 0.15), Vector2(0.03, 0.18), Vector2(0, 0.185)], Vector3(0, 0.225, -0.03), "#1d2740 r0.35 m0.3", body)
	Blocks.add_shape(self, "Lantern", Vector3(0.3, 1.0, 0.3), stand.position + Vector3(0, 0.5, 0))
	_lens = lamp(CHAIR + Vector3(0.1, 1.9, 0.0), Color("ffdba8"), 0.0, 3.4)


func _make_table() -> void:
	var at := Vector3(1.62, 0, 0.1)
	lathe([Vector2(0.15, 0), Vector2(0.15, 0.025), Vector2(0.05, 0.05), Vector2(0.028, 0.12), Vector2(0.035, 0.3), Vector2(0.025, 0.5), Vector2(0.06, 0.55), Vector2(0.21, 0.565), Vector2(0.22, 0.585), Vector2(0, 0.587)], at, "lib_oak_loose")
	Blocks.add_shape(self, "Table", Vector3(0.36, 0.59, 0.36), at + Vector3(0, 0.295, 0))
	_bell = pivot(at + Vector3(-0.1, 0.588, 0.09))
	lathe([Vector2(0.045, 0), Vector2(0.036, 0.02), Vector2(0.028, 0.05), Vector2(0.012, 0.065), Vector2(0, 0.066)], Vector3.ZERO, "lib_brass_loose", _bell)
	lathe([Vector2(0.008, 0.06), Vector2(0.014, 0.09), Vector2(0.009, 0.12), Vector2(0.013, 0.14), Vector2(0, 0.148)], Vector3.ZERO, "#4a3220 r0.5", _bell)
	_ring = handle("Ring the bell", Vector3(0.2, 0.26, 0.2), _bell.position + Vector3(0, 0.1, 0), func(_p: Player) -> void: ring())
	# Her lamp, her glasses and what is left of her tea.
	var foot := at + Vector3(0.07, 0.587, -0.07)
	lathe([Vector2(0.06, 0), Vector2(0.055, 0.012), Vector2(0.014, 0.03), Vector2(0.012, 0.17), Vector2(0, 0.172)], foot, "lib_brass_loose")
	ball(0.075, foot + Vector3(0, 0.23, 0), "#ffe2b0 r0.6 g1.4")
	lathe([Vector2(0.02, 0), Vector2(0.032, 0.02), Vector2(0.036, 0.055), Vector2(0.032, 0.054), Vector2(0.027, 0.02), Vector2(0, 0.016)], at + Vector3(0.09, 0.587, 0.12), "#e9e2d2 r0.3")
	cylinder(0.03, 0.002, at + Vector3(0.09, 0.625, 0.12), "#5a3216 r0.2")


## The four tales on a low bench under the window. The one that will be read stands forward.
func _make_books() -> void:
	var bench := Vector3(-0.35, 0, -2.42)
	box(Vector3(1.24, 0.035, 0.32), bench + Vector3(0, 0.34, 0), "lib_oak_loose")
	for x: float in [-0.52, 0.52]:
		box(Vector3(0.04, 0.325, 0.28), bench + Vector3(x, 0.1625, 0), "lib_oak_loose")
	Blocks.add_shape(self, "Bench", Vector3(1.24, 0.36, 0.32), bench + Vector3(0, 0.18, 0))
	for i: int in _tales.size():
		var tale: Dictionary = _tales[i]
		var book := pivot(bench + Vector3((i - 1.5) * 0.29, 0.359, -0.04))
		book.rotation.x = -0.24
		box(Vector3(0.23, 0.3, 0.022), Vector3(0, 0.15, 0), CLOTHS[i % CLOTHS.size()], book)
		box(Vector3(0.222, 0.29, 0.016), Vector3(0.006, 0.15, -0.001), "#e4d9bd r0.95", book)
		var picture := load(SLIDE % [tale.id, 0]) as Texture2D
		var shape := float(picture.get_width()) / picture.get_height()
		var quad := QuadMesh.new()
		quad.size = Vector2(0.18, 0.18 / shape) if shape > 0.9 else Vector2(0.2 * shape, 0.2)
		var paint := StandardMaterial3D.new()
		paint.albedo_texture = picture
		paint.roughness = 0.8
		quad.material = paint
		part(quad, Vector3(0, 0.125, 0.0116), book)
		var label := words(String(tale.title), 0.019, Vector3(0, 0.265, 0.0118), Color("f0e2bd"), "serif_bold", book)
		label.width = 0.21 / label.pixel_size
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.line_spacing = -14
		handle("Choose %s" % tale.title, Vector3(0.25, 0.32, 0.1), Vector3(0, 0.15, 0.02), func(_p: Player) -> void: _choose(i, true), book)
		_books.append(book)


func _choose(index: int, by_hand := false) -> void:
	chosen = clampi(index, 0, _tales.size() - 1)
	for i: int in _books.size():
		_books[i].position.z = -2.46 + (0.09 if i == chosen else 0.0)
	if by_hand:
		sound("lib_children_block", _books[chosen].position, -8.0, 0.8)
		if _tale >= 0 and _tale != chosen:
			stop()
	if _tale < 0:
		_ring.prompt = "Start the story"
		_title.text = _tales[chosen].title


## Begins the tale in front, or ends the one being read.
func ring() -> void:
	sound("lib_children_bell", _bell.position, -3.0)
	_bell_swing = 1.0
	if _tale >= 0:
		stop()
		return
	_tale = chosen
	_line = 0
	_wait = 2.2
	_speaking = false
	_stayed = true
	_picture = -1
	_ring.prompt = "Stop the story"
	_title.text = "%s · %s" % [_tales[_tale].title, _tales[_tale].by]
	_show(0)


func stop(whole := false) -> void:
	if _tale < 0:
		return
	var id := String(_tales[_tale].id)
	_voice.quiet()
	_tale = -1
	_speaking = false
	if whole:
		heard[id] = int(heard.get(id, 0)) + 1
		chosen = (chosen + 1) % _tales.size()
		if _stayed:
			Lanthorn.stamp(self, "story")
	_choose(chosen)
	ended.emit(id, whole)


func is_reading() -> bool:
	return _tale >= 0


## The slide on the screen now, for tests.
func picture() -> int:
	return _picture


func _show(index: int) -> void:
	if index == _picture:
		return
	var slide := load(SLIDE % [_tales[_tale].id, index]) as Texture2D
	if _picture >= 0:
		sound("lib_children_slide", Vector3(-1.5, 0.9, -0.3), -16.0, 1.3)
		_screen.set_shader_parameter(&"now", _screen.get_shader_parameter(&"next"))
		_screen.set_shader_parameter(&"now_shape", _screen.get_shader_parameter(&"next_shape"))
	else:
		_screen.set_shader_parameter(&"now", slide)
		_screen.set_shader_parameter(&"now_shape", float(slide.get_width()) / slide.get_height())
	_screen.set_shader_parameter(&"next", slide)
	_screen.set_shader_parameter(&"next_shape", float(slide.get_width()) / slide.get_height())
	_picture = index
	_turn = 0.0


func _process(delta: float) -> void:
	_clock += delta
	if _tale >= 0 and not _speaking:
		_wait -= delta
		if _wait <= 0.0:
			_read()
	var goal := 1.0 if _tale >= 0 else 0.0
	if _light != goal or _light > 0.0:
		_light = move_toward(_light, goal, delta * 0.7)
		_turn = minf(_turn + delta * 1.6, 1.0)
		_screen.set_shader_parameter(&"lamp", _light)
		_screen.set_shader_parameter(&"turn", smoothstep(0.0, 1.0, _turn))
		_screen.set_shader_parameter(&"clock", _clock)
		_lens.light_energy = 0.7 * _light
	if _bell_swing > 0.0:
		_bell_swing = maxf(_bell_swing - delta * 0.9, 0.0)
		_bell.rotation.z = sin(_clock * 26.0) * 0.35 * _bell_swing
	_rock(delta)


func _read() -> void:
	var tale: Dictionary = _tales[_tale]
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and player.global_position.distance_to(global_position) > NEAR:
		_stayed = false
	if _line >= (tale.lines as Array).size():
		stop(true)
		return
	var line: Dictionary = tale.lines[_line]
	_show(int(line.picture))
	_speaking = true
	_voice.speak("lib_children/" + String(line.line))


## The chair rocks while the player sits in it.
func _rock(delta: float) -> void:
	var rest := 0.07 if _seat.sitter != null else 0.0
	if rest == 0.0 and _swing < 0.002:
		return
	var before := sin(_phase)
	_phase += delta * 2.3
	if before < 0.0 and sin(_phase) >= 0.0 and _swing > 0.03:
		sound("lib_children_creak", CHAIR + Vector3(0, 0.1, 0), -24.0, randf_range(0.9, 1.05))
	_swing = lerpf(_swing, rest, 1.0 - exp(-delta * (0.8 if rest > 0.0 else 0.22)))
	var angle := sin(_phase) * _swing
	_roll.basis = Basis(Vector3.UP, deg_to_rad(FACING)) * Basis(Vector3.RIGHT, angle)
	_roll.position = CHAIR + Vector3(0, 0.9 * (1.0 - cos(angle)), 0)


func capture() -> Variant:
	return {"chosen": chosen, "heard": heard}


func restore(state: Variant) -> void:
	heard = ((state as Dictionary).get("heard", {}) as Dictionary).duplicate()
	stop()
	_choose(int((state as Dictionary).get("chosen", 0)))
