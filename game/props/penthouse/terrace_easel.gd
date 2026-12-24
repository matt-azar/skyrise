extends PenthouseTerraceProp
## An easel at the north window, with ten oils, three brushes and a rag. The
## painter stands on the +Z side. What is painted stays here until it is hung.

const COLORS: Array[String] = ["#f1ece0", "#e8cf8a", "#e09a34", "#b4512a", "#6e1f22", "#23304f", "#5f7fa4", "#3f5f4a", "#5a3b26", "#14151a"]
const NAMES: Array[String] = ["White", "Naples yellow", "Amber", "Rust", "Madder", "Night blue", "Dusk blue", "Park green", "Umber", "Black"]
const BRUSHES: Array[float] = [2.6, 6.5, 13.0] # Radius in pixels.
const MIDDLE := Vector3(0, 1.4, 0.05)
const LEAN := -0.12
const TRAY := Vector3(0, 0.955, 0.3)
const TRAY_LEAN := 0.75
const SMEAR := 3

var canvas: PenthouseCanvas
var color := 5
var brush := 1

var _station: PropStation
var _board: Node3D
var _tray: Node3D
var _tools: Array[Node3D] = []
var _ring: MeshInstance3D
var _wand: Node3D
var _tip: MeshInstance3D
var _take: Interactable
var _last := Vector2(-1, -1)
var _down := false
var _changed := false
var _quiet := 0.0


func _ready() -> void:
	remember()
	_make_tray()
	_wand = pivot(Vector3.ZERO)
	tube([Vector3(0, 0, 0.02), Vector3(0.05, -0.075, 0.16), Vector3(0.09, -0.135, 0.28)], 0.005, "pent_walnut", _wand)
	tube([Vector3.ZERO, Vector3(0.012, -0.017, 0.04)], 0.0065, "pent_brass", _wand)
	_tip = lathe([Vector2(0, -0.002), Vector2(0.004, 0.006), Vector2(0.006, 0.02), Vector2(0.005, 0.028)], Vector3(0, 0, 0), "#d8c8a0 r0.8", _wand)
	_tip.rotation.x = PI / 2.0
	_wand.hide()
	_station = station("Paint", "", Vector3(PenthouseCanvas.SIZE.x, 0.62, 0.16), MIDDLE, Vector3(0, 1.36, 1.08), Vector3(0, 1.21, 0.1))
	_station.wants_mouse = true
	_station.field_of_view = 55.0
	_station.began.connect(func() -> void:
		_describe()
		fact("terrace_easel"))
	_station.finished.connect(func() -> void:
		_lift()
		_wand.hide())
	_station.pressed.connect(_on_pressed)
	_take = handle("", Vector3(0.22, 0.12, 0.14), Vector3(0, 1.76, 0.02), func(player: Player) -> void: _swap(player))
	_put_up(PenthouseCanvas.new())
	canvas.pencil()


func capture() -> Variant:
	return {"image": canvas.pack(), "color": color, "brush": brush}


func restore(state: Variant) -> void:
	if not String(state.image).is_empty():
		_put_up(PenthouseCanvas.new(state.image))
	_choose(int(state.color), int(state.brush))


func _put_up(new_canvas: PenthouseCanvas) -> void:
	if _board != null:
		_board.queue_free()
	canvas = new_canvas
	_board = canvas.board()
	_board.position = MIDDLE
	_board.rotation.x = LEAN
	add_child(_board)
	_choose(color, brush)


## Takes the painting off the easel, or stands the one carried on it.
func _swap(player: Player) -> void:
	var held := Hands.carried(self)
	var brought := held != null and held.id == &"painting"
	var image: String = held.data.image if brought else ""
	if not canvas.painted and not brought:
		return
	if brought:
		Hands.of(player).discard()
	if canvas.painted:
		Hands.of(player).take(canvas.held())
	_put_up(PenthouseCanvas.new(image))
	sound("click", MIDDLE, -8.0, 0.6)


func _make_tray() -> void:
	_tray = pivot(TRAY)
	_tray.rotation.x = TRAY_LEAN
	rounded(Vector3(0.78, 0.014, 0.2), 0.006, Vector3.ZERO, "pent_walnut", _tray)
	for i: int in COLORS.size():
		var at := _spot_of(i)
		var dab := part(Shapes.sphere(Vector3(0.046, 0.02, 0.038), Blocks.material(COLORS[i] + " r0.25"), 14), at + Vector3(0, 0.01, 0), _tray)
		dab.rotation.y = i * 1.3
		var curl := part(Shapes.sphere(Vector3(0.02, 0.016, 0.014), Blocks.material(COLORS[i] + " r0.25"), 10), at + Vector3(0.006, 0.02, -0.004), _tray)
		curl.rotation.z = 0.5
	for i: int in BRUSHES.size():
		var tool := pivot(_tool_at(i), _tray)
		tube([Vector3(0, 0.006, 0.062), Vector3(0, 0.007, -0.03)], 0.0032 + i * 0.0008, "pent_walnut", tool)
		tube([Vector3(0, 0.007, -0.03), Vector3(0, 0.007, -0.048)], 0.004 + i * 0.0014, "pent_brass", tool)
		rounded(Vector3(0.007 + i * 0.006, 0.006, 0.024), 0.0025, Vector3(0, 0.007, -0.06), "#d8c8a0 r0.9", tool)
		_tools.append(tool)
	var rag := pivot(_tool_at(SMEAR), _tray)
	for i: int in 3:
		rounded(Vector3(0.062 - i * 0.012, 0.012, 0.075 - i * 0.016), 0.005, Vector3(0.003 * i, 0.006 + i * 0.008, 0), "#b8a88a r1", rag).rotation.y = i * 0.35
	_tools.append(rag)
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.0275
	hoop.outer_radius = 0.031
	hoop.material = Blocks.material("#e8c070 r0.3 g0.8")
	_ring = part(hoop, Vector3.ZERO, _tray)


func _spot_of(index: int) -> Vector3:
	return Vector3(-0.34 + (index % 5) * 0.076 + (0.02 if index >= 5 else 0.0), 0.007, -0.045 if index < 5 else 0.04)


func _tool_at(index: int) -> Vector3:
	return Vector3(0.1 + index * 0.072 + (0.02 if index == SMEAR else 0.0), 0.007, 0.01)


func _choose(new_color: int, new_brush: int) -> void:
	color = clampi(new_color, 0, COLORS.size() - 1)
	brush = clampi(new_brush, 0, SMEAR)
	_ring.position = _spot_of(color) + Vector3(0, 0.004, 0)
	_ring.visible = brush != SMEAR
	for i: int in _tools.size():
		_tools[i].position = _tool_at(i) + (Vector3(0, 0.016, -0.014) if i == brush else Vector3.ZERO)
	_tip.material_override = Blocks.material(("#b8a88a" if brush == SMEAR else COLORS[color]) + " r0.4")
	_tip.scale = Vector3.ONE * [0.7, 1.2, 2.0, 1.8][brush]
	if _station.in_use():
		_describe()


func _describe() -> void:
	var what: String = "Rag" if brush == SMEAR else NAMES[color]
	_station.say_hint("%s      [1] [2] [3]  Brush   [4]  Smear   [Z]  Undo   [C]  Clean canvas" % what)


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if event.is_pressed():
			_press((event as InputEventMouse).position)
		else:
			_lift()
	elif event is InputEventMouseMotion:
		_move((event as InputEventMouse).position)
	elif event is InputEventKey and event.is_pressed() and not event.is_echo():
		var choice := Captions.picked(event)
		if choice >= 0 and choice <= SMEAR:
			_choose(color, choice)
		elif (event as InputEventKey).physical_keycode == KEY_Z:
			if not _down and canvas.undo():
				sound("page", MIDDLE, -20.0, 1.4)
		elif (event as InputEventKey).physical_keycode == KEY_C:
			if not _down:
				canvas.clear()
				sound("page", MIDDLE, -10.0, 0.8)


func _press(at: Vector2) -> void:
	var spot := _ray_on(_board.global_transform, at)
	var pixel := _pixel(spot)
	if _on_canvas(pixel, 4.0):
		_down = true
		_last = pixel
		canvas.begin(Color(COLORS[color]))
		canvas.stroke(pixel, pixel, _radius(), brush == SMEAR)
		_changed = true
		sound("penthouse_terrace_stroke", MIDDLE, -16.0, randf_range(0.9, 1.1))
		return
	var on_tray := _ray_on(_tray.global_transform * Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO), at)
	var tray_at := Vector3(on_tray.x, 0.007, -on_tray.y)
	for i: int in COLORS.size():
		if _spot_of(i).distance_to(tray_at) < 0.036:
			_choose(i, brush if brush != SMEAR else 1)
			sound("click", TRAY, -24.0, 0.6)
			return
	for i: int in _tools.size():
		if absf(_tool_at(i).x - tray_at.x) < 0.034 and absf(tray_at.z) < 0.11:
			_choose(color, i)
			sound("click", TRAY, -22.0, 1.4)
			return


func _move(at: Vector2) -> void:
	var spot := _ray_on(_board.global_transform, at)
	var pixel := _pixel(spot)
	var over := _on_canvas(pixel, 14.0)
	_wand.visible = over
	if over:
		_wand.global_transform = _board.global_transform * Transform3D(Basis.IDENTITY, Vector3(spot.x, spot.y, 0.002))
	if _down and pixel.distance_to(_last) > 0.7:
		canvas.stroke(_last, pixel, _radius(), brush == SMEAR)
		_last = pixel
		_changed = true


func _lift() -> void:
	_down = false


func _radius() -> float:
	return 8.0 if brush == SMEAR else BRUSHES[brush]


func _process(delta: float) -> void:
	if _station.in_use():
		if _changed: # Many small movements in a frame, one new picture.
			_changed = false
			canvas.show()
			_quiet -= delta
			if _quiet < 0.0:
				_quiet = 0.24
				sound("penthouse_terrace_stroke", MIDDLE, -19.0, randf_range(0.8, 1.2))
	elif near(4.0):
		var brought := Hands.has(self, "painting")
		_take.enabled = canvas.painted or brought
		_take.prompt = "Put the painting on the easel" if brought else "Take the painting off the easel"


## Where a point in the window falls on a plane, in that plane's own x and y.
func _ray_on(plane_at: Transform3D, at: Vector2) -> Vector2:
	var camera := get_viewport().get_camera_3d()
	var plane := Plane(plane_at.basis.z.normalized(), plane_at.origin)
	var hit: Variant = plane.intersects_ray(camera.project_ray_origin(at), camera.project_ray_normal(at))
	if hit == null:
		return Vector2(99, 99)
	var local := plane_at.affine_inverse() * (hit as Vector3)
	return Vector2(local.x, local.y)


static func _pixel(spot: Vector2) -> Vector2:
	return Vector2(spot.x / PenthouseCanvas.SIZE.x + 0.5, 0.5 - spot.y / PenthouseCanvas.SIZE.y) * Vector2(PenthouseCanvas.PIXELS)


static func _on_canvas(pixel: Vector2, margin: float) -> bool:
	return Rect2(Vector2.ZERO, PenthouseCanvas.PIXELS).grow(margin).has_point(pixel)
