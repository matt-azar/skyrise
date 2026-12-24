extends LibRareBench
## The visitors' book. The player signs with the pen, by hand. Earlier visitors
## have left a line. Once, after a visit, there is one more.

const PLACE := Vector3(0, 0.955, 0.02)
const PAGE := Vector2(0.25, 0.33)
const LINE := Rect2(0.03, -0.01, 0.215, 0.075) ## Where to sign: from the book's middle.
const DOTS := Vector2i(720, 252)
const NAMES := "[Mouse]  Hold to write     [Q]  Begin again     [Esc]  Done"
const LEFT: Array[Array] = [
	["Feb. 11", "Capt. R. Oyelaran", "Came for a chart. Stayed for the edges of it."],
	["Mar. 3", "Dame Ottoline Fisk", "I was told there would be dragons. There were four."],
	["Mar. 30", "The Great Lomax", "I know how it is done. It is still good."],
	["June 8", "Prof. Yusuf Darwish", "Counted the letters. Bought a round. Counted again."],
	["July 19", "Lena Marsh, 7", "The small book is the best one."],
	["Aug. 2", "A gentleman", "I would prefer not to say."],
]

var strokes: Array[PackedVector2Array] = []
var visited := false ## Whether the other line is there.

var _image: Image
var _ink: ImageTexture
var _pen: Node3D
var _drawing := false
var _other: Label3D
var _dirty := false
var _timer: Timer


func _ready() -> void:
	remember()
	surface = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(16)), PLACE)
	reach = Vector2(0.27, 0.17)
	set_up("Sign the visitors' book", NAMES, Vector3(0.56, 0.14, 0.4), Vector3(0, 0.98, 0.02), over(Vector2(0, 0.02), 0.5), over(Vector2(0, 0.0)), 44.0)
	work_light(over(Vector2(-0.2, -0.2), 0.3), 0.4, 1.3)
	var book: Array[Array] = [[Ironwork.box(Vector3(PAGE.x * 2.0 + 0.02, 0.008, PAGE.y + 0.02), 0.003, "#22355c r0.6"), surface.translated_local(Vector3(0, -0.028, 0))]]
	for side: int in [-1, 1]:
		book.append([Ironwork.box(Vector3(PAGE.x, 0.022, PAGE.y), 0.002, "#e4d9bd r0.95 g0.05"), surface.translated_local(Vector3(side * (PAGE.x / 2.0 + 0.001), -0.0125, 0))])
	for i: int in 3: # Rules on the right page
		book.append([Ironwork.box(Vector3(0.205, 0.0004, 0.0008), 0.0, "#8d7d5c r0.95"), surface.translated_local(Vector3(PAGE.x / 2.0 + 0.004, -0.0013, 0.065 + (i - 0) * 0.04))])
	part(Ironwork.join(book), Vector3.ZERO)
	for i: int in LEFT.size():
		var z := -0.137 + i * 0.047
		_write(LEFT[i][0], 0.0075, Vector2(-0.236, z), "serif_italic", 0.04, Color("6d5a3c"))
		_write(LEFT[i][1], 0.0105, Vector2(-0.19, z), "hand" if i != 4 else "sign", 0.18)
		_write(LEFT[i][2], 0.0078, Vector2(-0.19, z + 0.018), "hand", 0.175, Color("4d3d28"))
	_write("Please sign here. In ink. It is what ink is for.", 0.0088, Vector2(0.02, -0.12), "serif_italic", 0.21, Color("6d5a3c"))
	_other = _write("and me", 0.0085, Vector2(0.15, 0.125), "hand", 0.08, Color("6f6552"))
	_other.visible = false
	_image = Image.create(DOTS.x, DOTS.y, false, Image.FORMAT_RGBA8)
	_image.fill(Color(0.1, 0.08, 0.16, 0.0))
	_ink = ImageTexture.create_from_image(_image)
	var paint := StandardMaterial3D.new()
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_texture = _ink
	paint.roughness = 0.5
	var plane := PlaneMesh.new()
	plane.size = LINE.size
	plane.material = paint
	var signed := part(plane, Vector3.ZERO)
	signed.transform = surface.translated_local(Vector3(LINE.get_center().x, 0.0004, LINE.get_center().y))
	signed.visibility_range_end = 5.0
	_pen = pivot(Vector3.ZERO)
	part(Ironwork.join([[Ironwork.rod(Vector3(0, 0.016, 0), Vector3(0, 0.15, 0), 0.0036, "#1b1a19 r0.3"), Vector3.ZERO], [Ironwork.spun([Vector2(0, 0), Vector2(0.0008, 0.0), Vector2(0.0034, 0.017), Vector2(0, 0.018)], "#c39a4a r0.3 m0.9", 8), Vector3.ZERO]]), Vector3.ZERO, _pen)
	_rest_pen()
	_timer = Timer.new()
	_timer.wait_time = 9.0
	_timer.timeout.connect(_look_round)
	add_child(_timer)


func _write(text: String, high: float, at: Vector2, font: String, wide: float, ink := Color("2c2350")) -> Label3D:
	var label := words(text, high, Vector3.ZERO, ink, font)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.width = wide / label.pixel_size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	label.transform = surface * Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(at.x, 0.0006, at.y))
	label.offset = Vector2(0, 0)
	label.visibility_range_end = 4.0
	return label


func capture() -> Dictionary:
	var kept: Array = []
	for stroke: PackedVector2Array in strokes:
		var line: Array = []
		for point: Vector2 in stroke:
			line.append(roundi(point.x))
			line.append(roundi(point.y))
		kept.append(line)
	return {"strokes": kept, "visited": visited}


func restore(state: Dictionary) -> void:
	strokes.clear()
	_image.fill(Color(0.1, 0.08, 0.16, 0.0))
	for line: Variant in state.get("strokes", []):
		var stroke := PackedVector2Array()
		var numbers: Array = line
		for i: int in numbers.size() / 2:
			stroke.append(Vector2(float(numbers[i * 2]), float(numbers[i * 2 + 1])))
		strokes.append(stroke)
		for i: int in stroke.size():
			_line(stroke[maxi(i - 1, 0)], stroke[i], i)
	_ink.update(_image)
	visited = bool(state.get("visited", false))
	_other.visible = visited
	if is_signed() and not visited:
		_timer.start()


func is_signed() -> bool:
	var dots := 0
	for stroke: PackedVector2Array in strokes:
		dots += stroke.size()
	return dots >= 8


func _rest_pen() -> void:
	_pen.transform = surface * Transform3D(Basis.from_euler(Vector3(deg_to_rad(90), 0, 0)), Vector3(0.27, 0.004, -0.09))


## Ink on the page: a round nib that is a little thinner when it hurries.
func _line(from: Vector2, to: Vector2, seed_: int) -> void:
	var wide := clampf(4.6 - from.distance_to(to) * 0.045, 2.0, 4.6) + 0.4 * sin(seed_ * 0.7)
	var steps := maxi(ceili(from.distance_to(to) / 1.0), 1)
	for i: int in steps + 1:
		var at := from.lerp(to, float(i) / steps)
		for y: int in range(maxi(int(at.y - wide - 1), 0), mini(int(at.y + wide + 2), DOTS.y)):
			for x: int in range(maxi(int(at.x - wide - 1), 0), mini(int(at.x + wide + 2), DOTS.x)):
				var ink := clampf(wide * 0.5 + 0.6 - Vector2(x, y).distance_to(at), 0.0, 1.0)
				if ink > _image.get_pixel(x, y).a:
					_image.set_pixel(x, y, Color(0.1, 0.08, 0.16, ink))


func _dot() -> Vector2:
	return (hand - LINE.position) / LINE.size * Vector2(DOTS)


func write_to(at: Vector2) -> void:
	var clipped := at.clamp(Vector2(3, 3), Vector2(DOTS) - Vector2(4, 4))
	if strokes.is_empty() or not _drawing:
		strokes.append(PackedVector2Array([clipped]))
		_drawing = true
		_line(clipped, clipped, 0)
		_dirty = true
	elif strokes[-1][-1].distance_to(clipped) > 3.0 and strokes[-1].size() < 900:
		_line(strokes[-1][-1], clipped, strokes[-1].size())
		strokes[-1].append(clipped)
		_dirty = true


func clear() -> void:
	strokes.clear()
	_drawing = false
	_image.fill(Color(0.1, 0.08, 0.16, 0.0))
	_ink.update(_image)


func _key(event: InputEvent) -> void:
	if event.is_action_pressed(&"extra"):
		clear()
		Captions.say(self, "A fresh line. Nobody saw.", 2.0)


func _let_go() -> void:
	_drawing = false


func _work(delta: float, held: bool) -> void:
	var inside := LINE.grow(0.012).has_point(hand)
	if held and inside:
		if not _drawing:
			sound("lib_rare_pen", PLACE, -14.0, randf_range(0.95, 1.1))
		write_to(_dot())
	elif not inside:
		_drawing = false
	if _dirty:
		_dirty = false
		_ink.update(_image)
	var goal := surface * Transform3D(Basis.from_euler(Vector3(deg_to_rad(38), deg_to_rad(-35), 0)), Vector3(hand.x, 0.0005 if held else 0.012, hand.y))
	_pen.transform = _pen.transform.interpolate_with(goal, 1.0 - exp(-30.0 * delta))


func _stopped() -> void:
	_drawing = false
	_rest_pen()
	if is_signed():
		if not visited:
			Captions.say(self, "You are in the book.", 2.5)
			_timer.start()


## Someone else signs, when nobody is looking.
func _look_round() -> void:
	var library := Lanthorn.of(self)
	if library != null and not station_.in_use() and not library.is_watched(global_transform * PLACE):
		visited = true
		_other.visible = true
		_timer.stop()
