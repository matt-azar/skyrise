class_name HauntedChalkboard
extends HauntedNursery
## A nursery blackboard. Draw on it, walk away, and something is drawn beside
## yours. The origin is on the wall, at the middle of the slate.

const SIZE := Vector2(1.5, 0.94)
const DOTS := Vector2i(720, 451)
const FRONT := 0.03
const COLORS: Array[String] = ["ece8dc", "e8a0a0", "a8c8e0", "e8d890"]
## What she adds, one after another: strokes in a box one wide and one tall, y down.
const ANSWERS: Array[Array] = [
	# A girl in a frock.
	[[[0.5, 0.05], [0.62, 0.1], [0.65, 0.2], [0.58, 0.3], [0.46, 0.31], [0.37, 0.22], [0.39, 0.1], [0.5, 0.05]], [[0.5, 0.31], [0.3, 0.72], [0.72, 0.72], [0.5, 0.31]], [[0.44, 0.45], [0.22, 0.52]], [[0.56, 0.45], [0.8, 0.5]], [[0.43, 0.72], [0.43, 0.92]], [[0.6, 0.72], [0.6, 0.92]], [[0.46, 0.16], [0.46, 0.18]], [[0.56, 0.16], [0.56, 0.18]], [[0.44, 0.23], [0.5, 0.26], [0.57, 0.23]], [[0.36, 0.08], [0.28, 0.02], [0.26, 0.12], [0.38, 0.1]]],
	# You, and somebody taller.
	[[[0.3, 0.35], [0.38, 0.38], [0.38, 0.47], [0.3, 0.5], [0.22, 0.46], [0.22, 0.38], [0.3, 0.35]], [[0.3, 0.5], [0.3, 0.75]], [[0.16, 0.62], [0.3, 0.56], [0.44, 0.62]], [[0.2, 0.95], [0.3, 0.75], [0.4, 0.95]], [[0.68, 0.02], [0.76, 0.06], [0.76, 0.16], [0.68, 0.2], [0.6, 0.15], [0.6, 0.06], [0.68, 0.02]], [[0.68, 0.2], [0.68, 0.66]], [[0.68, 0.66], [0.6, 0.95]], [[0.68, 0.66], [0.76, 0.95]], [[0.68, 0.3], [0.5, 0.42], [0.38, 0.52]], [[0.68, 0.3], [0.86, 0.45]]],
	# The house, with a face at the top.
	[[[0.15, 0.95], [0.15, 0.5], [0.85, 0.5], [0.85, 0.95], [0.15, 0.95]], [[0.08, 0.52], [0.5, 0.18], [0.92, 0.52]], [[0.44, 0.95], [0.44, 0.74], [0.56, 0.74], [0.56, 0.95]], [[0.22, 0.6], [0.34, 0.6], [0.34, 0.72], [0.22, 0.72], [0.22, 0.6]], [[0.66, 0.6], [0.78, 0.6], [0.78, 0.72], [0.66, 0.72], [0.66, 0.6]], [[0.43, 0.34], [0.57, 0.34], [0.57, 0.47], [0.43, 0.47], [0.43, 0.34]], [[0.47, 0.38], [0.47, 0.4]], [[0.53, 0.38], [0.53, 0.4]], [[0.46, 0.435], [0.5, 0.45], [0.54, 0.435]]],
	# Hopscotch.
	[[[0.4, 0.98], [0.4, 0.8], [0.6, 0.8], [0.6, 0.98], [0.4, 0.98]], [[0.4, 0.8], [0.4, 0.62], [0.6, 0.62], [0.6, 0.8]], [[0.3, 0.62], [0.3, 0.44], [0.7, 0.44], [0.7, 0.62], [0.3, 0.62]], [[0.5, 0.62], [0.5, 0.44]], [[0.4, 0.44], [0.4, 0.26], [0.6, 0.26], [0.6, 0.44]], [[0.3, 0.26], [0.35, 0.1], [0.5, 0.03], [0.65, 0.1], [0.7, 0.26], [0.3, 0.26]]],
]
const NOTES: Array[String] = ["who is that?", "mine is better", "draw a cat", "me next"]

## Every stroke: its color, then its points from 0 to 1 across and down.
var strokes: Array = []
var answers := 0

var _image: Image
var _texture: ImageTexture
var _station: PropStation
var _down := false
var _color := 0
var _new := false
var _note: Label3D
var _at := Vector2(0.5, 0.5)
var _tip: Node3D


func _ready() -> void:
	remember()
	_image = Image.create_empty(DOTS.x, DOTS.y, false, Image.FORMAT_RGBA8)
	var root := pivot(Vector3.ZERO)
	box(Vector3(SIZE.x, SIZE.y, 0.02), Vector3(0, 0, 0.012), "#1d2422 r0.85", root)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(SIZE.x + 0.14, 0.07, 0.04), 0.01, Vector3(0, side * (SIZE.y / 2.0 + 0.03), 0.02), "haunted_wood", root)
		rounded(Vector3(0.07, SIZE.y + 0.12, 0.036), 0.01, Vector3(side * (SIZE.x / 2.0 + 0.03), 0, 0.018), "haunted_wood", root)
	rounded(Vector3(SIZE.x, 0.016, 0.09), 0.005, Vector3(0, -SIZE.y / 2.0 - 0.06, 0.07), "haunted_wood", root)
	for i: int in 4:
		cylinder(0.006, 0.05 + 0.01 * (i % 3), Vector3(-0.3 + i * 0.07, -SIZE.y / 2.0 - 0.046, 0.075), "#%s r1" % COLORS[i], root).rotation = Vector3(0, i * 0.9, PI / 2.0)
	rounded(Vector3(0.12, 0.035, 0.05), 0.01, Vector3(0.4, -SIZE.y / 2.0 - 0.035, 0.07), "#7a6a58 r1", root)
	fuse(root)
	_texture = ImageTexture.create_from_image(_image)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = _texture
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.roughness = 1.0
	paint.emission_enabled = true
	paint.emission_texture = _texture
	paint.emission_energy_multiplier = 0.06
	var quad := QuadMesh.new()
	quad.size = SIZE
	quad.material = paint
	part(quad, Vector3(0, 0, FRONT - 0.005))
	_note = words("", 0.1, Vector3(0.4, -0.36, FRONT), Color("ece8dc", 0.9), "hand")
	_tip = pivot(Vector3.ZERO)
	cylinder(0.007, 0.06, Vector3(0.012, -0.012, 0.03), "#ece8dc r1", _tip).rotation = Vector3(1.0, 0, 0.5)
	_tip.hide()
	_station = station("Draw on the blackboard", "Hold the mouse to draw     1 to 4: chalk     C: rub it out", Vector3(SIZE.x, SIZE.y, 0.06), Vector3(0, 0, 0.03), Vector3(0, 0, 1.02), Vector3.ZERO)
	_station.wants_mouse = true
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_tip.show)
	_station.finished.connect(func() -> void:
		_down = false
		_tip.hide()
		var there := house()
		if _new and there != null:
			there.tell(&"drawn"))
	HauntedHouse.behind_back(self, 5.0, Vector3.ZERO, _draw_back)


func more() -> Variant:
	return {"strokes": strokes, "answers": answers, "note": _note.text}


func restore_more(saved: Variant) -> void:
	strokes = (saved.strokes as Array).duplicate(true)
	answers = int(saved.answers)
	_note.text = saved.note
	_repaint()


## Starts or goes on with a line, at a place from 0 to 1 across and down.
func draw(at: Vector2, starts := false) -> void:
	at = at.clamp(Vector2.ZERO, Vector2.ONE)
	if starts or strokes.is_empty():
		strokes.append([COLORS[_color], [at.x, at.y]])
		if strokes.size() > 220:
			strokes.pop_front()
		_line(at, at, COLORS[_color])
		sound("office80_chalk", _place(at), -14.0, randf_range(0.95, 1.1))
	else:
		var points: Array = strokes[-1][1]
		var last := Vector2(points[-2], points[-1])
		if last.distance_to(at) < 0.004:
			return
		points.append_array([snappedf(at.x, 0.001), snappedf(at.y, 0.001)])
		_line(last, at, strokes[-1][0])
	_new = true
	_texture.update(_image)


func rub_out() -> void:
	strokes.clear()
	_note.text = ""
	sound("hotel_wipe", Vector3.ZERO, -8.0)
	_repaint()


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_down = event.is_pressed()
		_at = _spot((event as InputEventMouse).position)
		if _down:
			draw(_at, true)
	elif event is InputEventMouseMotion:
		_at = _spot((event as InputEventMouse).position)
		_tip.position = _place(_at)
		if _down:
			draw(_at)
	elif event is InputEventKey and event.is_pressed() and not event.is_echo():
		var choice := Captions.picked(event)
		if choice >= 0 and choice < COLORS.size():
			_color = choice
		elif (event as InputEventKey).physical_keycode == KEY_C:
			rub_out()


func _spot(pixel: Vector2) -> Vector2:
	var camera := get_viewport().get_camera_3d()
	var from := to_local(camera.project_ray_origin(pixel))
	var way := global_basis.inverse() * camera.project_ray_normal(pixel)
	var hit := from + way * ((FRONT - from.z) / minf(way.z, -0.01))
	return Vector2(hit.x / SIZE.x + 0.5, 0.5 - hit.y / SIZE.y)


func _place(at: Vector2) -> Vector3:
	return Vector3((at.x - 0.5) * SIZE.x, (0.5 - at.y) * SIZE.y, FRONT)


func _draw_back() -> void:
	if not _new or away() < 1.6 or away() > 14.0:
		return
	_new = false
	var there := house()
	if there != null and there.is_rested("pip"):
		_note.text = "thank you for finding me"
		return
	var wide := 0.24
	var corner := Vector2(0.73 if answers % 2 == 0 else 0.03, 0.06)
	for line: Array in ANSWERS[answers % ANSWERS.size()]:
		var flat: Array = []
		for point: Array in line:
			flat.append(snappedf(corner.x + (point[0] + randf_range(-0.012, 0.012)) * wide, 0.001))
			flat.append(snappedf(corner.y + (point[1] + randf_range(-0.012, 0.012)) * wide * SIZE.x / SIZE.y * 1.5, 0.001))
		strokes.append([COLORS[1], flat])
	_note.text = NOTES[answers % NOTES.size()]
	_note.position.x = -0.35 if answers % 2 == 0 else 0.35
	answers += 1
	sound("office80_chalk", Vector3.ZERO, -12.0, 1.3)
	_repaint()


func _repaint() -> void:
	_image.fill(Color(0, 0, 0, 0))
	for stroke: Array in strokes:
		var points: Array = stroke[1]
		for i: int in range(0, points.size(), 2):
			var from := Vector2(points[maxi(i - 2, 0)], points[maxi(i - 2, 0) + 1])
			_line(from, Vector2(points[i], points[i + 1]), stroke[0])
	_texture.update(_image)


## Chalk catches on the slate and skips.
func _line(from: Vector2, to: Vector2, color: String) -> void:
	var a := from * Vector2(DOTS)
	var b := to * Vector2(DOTS)
	var tint := Color(color)
	for i: int in ceili(a.distance_to(b) / 1.2) + 1:
		var at := a.lerp(b, i / maxf(ceilf(a.distance_to(b) / 1.2), 1.0))
		for x: int in range(int(at.x) - 2, int(at.x) + 4):
			for y: int in range(int(at.y) - 2, int(at.y) + 4):
				if x < 0 or y < 0 or x >= DOTS.x or y >= DOTS.y or Vector2(x, y).distance_to(at) > 2.4:
					continue
				var grain := 0.45 + 0.55 * float((x * 7349 + y * 9151 + x * y * 31) % 97) / 97.0
				_image.set_pixel(x, y, Color(tint, maxf(_image.get_pixel(x, y).a, grain)))
