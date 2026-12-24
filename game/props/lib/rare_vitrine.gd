extends LibRareBench
## A glass case with three printed things and a lens that slides along it: a leaf
## of the first printed Bible, a title page, and a book the size of a thumbnail.

const FOLDER := "res://art/grand_library/rare/"
const LENS := 0.055
const TOP := 0.985 ## Of the glass.
const BIBLE := Rect2(-0.92, -0.2, 0.28, 0.401) ## Where each lies, in meters: left, back, wide, tall.
const FOLIO := Rect2(-0.24, -0.17, 0.215, 0.342)
const LEAF := 0.86
const TINY := Vector2(0.62, 0.03)
## What the lens finds: which leaf, where from 0 to 1, how near, and what to say.
const FINDS: Array[Array] = [
	[0, Vector2(0.19, 0.17), 0.05, "The gold and the blue were put in by hand. The press left a hole for them."],
	[0, Vector2(0.32, 0.45), 0.09, "The ink stands up from the page. It is more varnish than ink, and as black as the day it dried, in 1455."],
	[0, Vector2(0.52, 0.56), 0.05, "One red letter, by somebody paid by the hundred."],
	[1, Vector2(0.45, 0.38), 0.07, "Two left sides to one coat. His friend wrote, on the page across from it: look not on his picture, but his book."],
	[1, Vector2(0.2, 0.86), 0.05, "London, 1623. About 750 were printed, and about 235 are left."],
]
const POEM: Array[String] = ["There is no frigate like a book", "To take us lands away,", "Nor any coursers like a page", "Of prancing poetry.", "This traverse may the poorest take", "Without oppress of toll;", "How frugal is the chariot", "That bears a human soul!"]

var page := 0
var _glass: Node3D
var _look: ShaderMaterial
var _prints: Array[Texture2D] = []
var _at := Vector2(-0.78, 0.0)
var _found: Dictionary[int, bool] = {}
var _rest := 0.0
var _on := -1
var _line: Label3D
var _large: Node3D
var _told := false


func _ready() -> void:
	remember()
	surface = Transform3D(Basis.IDENTITY, Vector3(0, LEAF, 0))
	reach = Vector2(1.02, 0.24)
	set_up("Look through the glass", "[Mouse]  Move the lens     [A] [D]  Along the case     [E]  Turn the tiny book's leaf", Vector3(2.16, 0.24, 0.6), Vector3(0, 0.95, 0), Vector3(0, 1.36, 0.07), Vector3(0, LEAF, 0.0), 46.0)
	work_light(Vector3(0, 1.3, 0.0), 0.35, 1.3)
	for name_: String in ["gutenberg", "folio"]:
		_prints.append(load(FOLDER + name_ + ".webp"))
	for i: int in 2:
		var place: Rect2 = [BIBLE, FOLIO][i]
		var paper := StandardMaterial3D.new()
		paper.albedo_texture = _prints[i]
		paper.roughness = 0.9
		paper.emission_enabled = true
		paper.emission_texture = _prints[i]
		paper.emission_energy_multiplier = 0.22
		paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		var plane := PlaneMesh.new()
		plane.size = place.size
		plane.material = paper
		part(plane, Vector3(place.get_center().x, LEAF, place.get_center().y)).visibility_range_end = 0.0
	# The tiny book, on a thimble of a stand
	var tiny: Array[Array] = [[Ironwork.box(Vector3(0.034, 0.002, 0.024), 0.0, "#7c2f22 r0.5"), Vector3(0, 0, 0)], [Ironwork.box(Vector3(0.0155, 0.004, 0.0215), 0.001, "#e9e0c6 r0.95"), Vector3(-0.0083, 0.0025, 0)],
		[Ironwork.box(Vector3(0.0155, 0.004, 0.0215), 0.001, "#e9e0c6 r0.95"), Vector3(0.0083, 0.0025, 0)], [Ironwork.spun([Vector2(0, -0.03), Vector2(0.03, -0.03), Vector2(0.03, -0.024), Vector2(0.012, -0.016), Vector2(0.018, -0.002), Vector2(0, -0.002)], "lib_brass_loose"), Vector3.ZERO]]
	part(Ironwork.join(tiny), Vector3(TINY.x, LEAF + 0.03, TINY.y))
	# Seen in the lens: its two pages, large
	_glass = pivot(Vector3.ZERO)
	_look = ShaderMaterial.new()
	_look.shader = load("res://game/props/lib/rare_lens.gdshader") as Shader
	_look.set_shader_parameter(&"print", _prints[0])
	var lens := PlaneMesh.new()
	lens.size = Vector2.ONE * LENS * 2.0
	lens.material = _look
	var eye := part(lens, Vector3(0, 0.001, 0), _glass)
	eye.visibility_range_end = 0.0
	part(Ironwork.join([[Shapes.lathe(PackedVector2Array([Vector2(LENS - 0.002, -0.006), Vector2(LENS + 0.006, -0.006), Vector2(LENS + 0.007, 0.0), Vector2(LENS + 0.005, 0.007), Vector2(LENS - 0.002, 0.007)]), Blocks.material("lib_brass_loose")), Vector3.ZERO],
		[Ironwork.rod(Vector3(0, 0, LENS + 0.004), Vector3(0, 0, LENS + 0.11), 0.007, "#1b1a19 r0.4"), Vector3.ZERO]]), Vector3.ZERO, _glass)
	_large = pivot(Vector3(0, 0.003, 0), _glass)
	part(Ironwork.join([[Ironwork.box(Vector3(0.086, 0.0008, 0.056), 0.0, "#e9e0c6 r0.95 g0.35"), Vector3.ZERO], [Ironwork.box(Vector3(0.001, 0.001, 0.056), 0.0, "#8d7d5c r0.95"), Vector3(0, 0.0003, 0)]]), Vector3.ZERO, _large)
	_line = words("", 0.0075, Vector3(0, 0.0012, 0), Color("2a2018"), "serif_italic", _large)
	_line.basis = Basis(Vector3.RIGHT, -PI / 2.0)
	_line.width = 0.08 / _line.pixel_size
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD
	_large.visible = false
	_place()


func capture() -> Dictionary:
	return {"found": _found.keys(), "page": page}


func restore(state: Dictionary) -> void:
	for one: Variant in state.get("found", []):
		_found[int(one)] = true
	page = clampi(int(state.get("page", 0)), 0, POEM.size() - 1)


func found() -> int:
	return _found.size()


func _started() -> void:
	hand = _at


func _key(event: InputEvent) -> void:
	if event.is_action_pressed(&"right") or event.is_action_pressed(&"left"):
		var stops: Array[Vector2] = [BIBLE.get_center(), FOLIO.get_center(), TINY]
		var now := 0
		for i: int in 3:
			if absf(stops[i].x - _at.x) < absf(stops[now].x - _at.x):
				now = i
		hand = stops[clampi(now + (1 if event.is_action_pressed(&"right") else -1), 0, 2)]


func _grip() -> void:
	if _on == 2:
		page = (page + 1) % POEM.size()
		sound("lib_rare_parchment", Vector3(TINY.x, LEAF, TINY.y), -20.0, 2.0)
		_place()


func _work(delta: float, _held: bool) -> void:
	_at = _at.lerp(hand, 1.0 - exp(-12.0 * delta))
	_place()
	# The camera comes along, near enough to read.
	var eye := Vector3(clampf(_at.x, -0.8, 0.75), 1.36, 0.07)
	station_.view.position = station_.view.position.lerp(eye - station_.position, 1.0 - exp(-4.0 * delta))
	var near := -1
	for i: int in FINDS.size():
		if FINDS[i][0] == _on and _uv(_on).distance_to(FINDS[i][1]) < float(FINDS[i][2]):
			near = i
	_rest = _rest + delta if near >= 0 else 0.0
	if near >= 0 and _rest > 0.45 and not _found.has(near):
		_found[near] = true
		var line: String = FINDS[near][3]
		Captions.say(self, line, 3.0 + line.length() * 0.045)
	if _on == 2 and not _told:
		_told = true
		Captions.say(self, "Made on a wager in 1897. Eight leaves, one line to each. The binder never read anything else.", 5.0)


func _uv(which: int) -> Vector2:
	var place: Rect2 = [BIBLE, FOLIO][which]
	return (_at - place.position) / place.size


func _place() -> void:
	_glass.position = Vector3(_at.x, TOP + 0.012, _at.y)
	_on = -1
	for i: int in 2:
		if ([BIBLE, FOLIO][i] as Rect2).grow(0.03).has_point(_at):
			_on = i
	if _at.distance_to(TINY) < 0.05:
		_on = 2
	_large.visible = _on == 2
	_line.text = "“%s”" % POEM[page]
	_look.set_shader_parameter(&"zoom", 3.6 if _on in [0, 1] else 1.0)
	if _on in [0, 1]:
		_look.set_shader_parameter(&"print", _prints[_on])
		_look.set_shader_parameter(&"at", _uv(_on))
		_look.set_shader_parameter(&"lens", Vector2.ONE * LENS / ([BIBLE, FOLIO][_on] as Rect2).size)
	_look.set_shader_parameter(&"empty", 0.0 if _on in [0, 1] else 1.0)
