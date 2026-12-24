class_name OfficeWhiteboard
extends Prop
## A whiteboard to draw on with the mouse.
##
## The drawing is a grid of bytes, one for each 2 mm: the top three bits are the
## marker and the rest is how much ink is there. Compressed, that makes a small
## string for the save, however long somebody has been drawing. The picture and
## its texture exist only once there is something on the board.

const DOTS := Vector2i(1460, 610)
const BOARD := Vector2(2.92, 1.22)
const MIDDLE := Vector3(0, 1.5, 0.0265)
const COLORS: Array[Color] = [Color("1b1d22"), Color("1d3f86"), Color("a82a24"), Color("23703c")]
const NAMES: Array[String] = ["Black", "Blue", "Red", "Green", "Eraser"]
const ERASER := 4
const FULL := 31
const TIP := 2.6 # Radius of a line, in dots.
const PAD := Vector2(24, 13) # Half the eraser, in dots.
const TRAY := Vector3(-0.5, 0.874, 0.056)
const HINT := "[Mouse]  Draw      [1] - [4]  Markers      [5]  Eraser      [R]  Wipe it all      [Esc]  Step back"

var tool := 0

var _ink := PackedByteArray()
var _image: Image
var _texture: ImageTexture
var _sheet: MeshInstance3D
var _station: PropStation
var _tools: Array[Node3D] = []
var _hand: Node3D
var _squeak: AudioStreamPlayer3D
var _rub: AudioStreamPlayer3D
var _down := false
var _last := Vector2(-1, -1)
var _speed := 0.0
var _changed := false
var _marks := 0
var _saved := "" # What capture() gave last, while it is still true.
var _is_saved := true


func _ready() -> void:
	remember()
	set_process(false)
	for i: int in 5:
		var holder := pivot(TRAY + Vector3(i * 0.17 + (0.06 if i == ERASER else 0.0), 0, 0))
		OfficeItems.add(holder, OfficeItems.shared("whiteboard tool %d" % i, _tool_mesh.bind(i)))
		_tools.append(holder)
	_station = station("Draw on the whiteboard", HINT, Vector3(BOARD.x, BOARD.y, 0.04), MIDDLE, MIDDLE + Vector3(0, 0.02, 1.2), MIDDLE)
	_station.wants_mouse = true
	_station.pressed.connect(_input_from)
	_station.began.connect(func() -> void:
		_make_sheet()
		_pick(tool)
		set_process(true))
	_station.finished.connect(func() -> void:
		_down = false
		set_process(false)
		if is_inside_tree():
			for sound_loop: AudioStreamPlayer3D in [_squeak, _rub]:
				if sound_loop != null:
					sound_loop.stop()
			_put_back())


func capture() -> Variant:
	if not _is_saved: # The game saves often, and the board seldom changes.
		_saved = Marshalls.raw_to_base64(_ink.compress(FileAccess.COMPRESSION_ZSTD)) if inked() > 0 else ""
		_is_saved = true
	return _saved


func restore(state: Variant) -> void:
	if not state is String or String(state).is_empty():
		return
	var found := Marshalls.base64_to_raw(state).decompress(DOTS.x * DOTS.y, FileAccess.COMPRESSION_ZSTD)
	if found.size() != DOTS.x * DOTS.y:
		return
	_make_sheet()
	_ink = found
	_saved = state
	_is_saved = true
	var pixels := PackedByteArray()
	pixels.resize(_ink.size() * 4)
	for y: int in DOTS.y:
		var row := _ink.slice(y * DOTS.x, (y + 1) * DOTS.x)
		if row.count(0) == DOTS.x:
			continue
		for x: int in DOTS.x:
			if row[x] != 0:
				pixels.encode_u32((y * DOTS.x + x) * 4, _color_of(row[x]).to_abgr32())
	_image = Image.create_from_data(DOTS.x, DOTS.y, false, Image.FORMAT_RGBA8, pixels)
	_texture.update(_image)


## How much of the board has ink on it, in dots.
func inked() -> int:
	return _ink.size() - _ink.count(0) if not _ink.is_empty() else 0


## Draws from one point to another, both in dots from the board's top left.
func stroke(from: Vector2, to: Vector2) -> void:
	_make_sheet()
	_marks += 1
	_is_saved = false
	var length := from.distance_to(to)
	var steps := maxi(1, ceili(length / (6.0 if tool == ERASER else 1.2)))
	for i: int in steps + 1:
		var at := from.lerp(to, float(i) / steps)
		if tool == ERASER:
			_erase(at)
		else:
			_dab(at, length)
	_changed = true


func wipe() -> void:
	if _ink.is_empty():
		return
	_ink.fill(0)
	_image.fill(Color(0, 0, 0, 0))
	_texture.update(_image)
	_marks = 0
	_is_saved = false


func _make_sheet() -> void:
	if _image != null:
		return
	_ink.resize(DOTS.x * DOTS.y)
	_image = Image.create_empty(DOTS.x, DOTS.y, false, Image.FORMAT_RGBA8)
	_texture = ImageTexture.create_from_image(_image)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = _texture
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.roughness = 0.35
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	var quad := QuadMesh.new()
	quad.size = BOARD
	quad.material = paint
	_sheet = part(quad, MIDDLE + Vector3(0, 0, 0.0008))


func _color_of(dot: int) -> Color:
	var color := COLORS[(dot >> 5) - 1]
	color.a = float(dot & FULL) / FULL * 0.94
	return color


func _dab(at: Vector2, length: float) -> void:
	# A fast marker skips over the board and leaves a thinner, streaky line.
	var wet := clampf(1.15 - length / 260.0, 0.55, 1.0)
	var reach := ceili(TIP + 1.0)
	var middle := Vector2i(at.round())
	for y: int in range(maxi(middle.y - reach, 0), mini(middle.y + reach + 1, DOTS.y)):
		for x: int in range(maxi(middle.x - reach, 0), mini(middle.x + reach + 1, DOTS.x)):
			var cover := clampf(TIP + 0.5 - Vector2(x, y).distance_to(at), 0.0, 1.0)
			if cover <= 0.0:
				continue
			var grain := 1.0 - (1.0 - wet) * float((x * 7 + y * 13) % 5) / 4.0
			var amount := ceili(4.0 * cover * grain) * 8 - 1 # Four strengths keep the save small.
			var index := y * DOTS.x + x
			var old := _ink[index]
			var same := (old >> 5) == tool + 1
			if amount > 0 and (not same and amount > 10 or amount > (old & FULL)):
				_ink[index] = ((tool + 1) << 5) | amount
				_image.set_pixel(x, y, _color_of(_ink[index]))


func _erase(at: Vector2) -> void:
	var area := Rect2i(Vector2i(at - PAD), Vector2i(PAD * 2.0)).intersection(Rect2i(Vector2i.ZERO, DOTS))
	for y: int in range(area.position.y, area.end.y):
		var row := y * DOTS.x
		for x: int in range(area.position.x, area.end.x):
			if _ink[row + x] != 0:
				_ink[row + x] = 0
				_image.set_pixel(x, y, Color(0, 0, 0, 0))


func _input_from(event: InputEvent) -> void:
	var picked := Captions.picked(event)
	if picked >= 0 and picked <= ERASER:
		_pick(picked)
	elif event is InputEventKey and event.is_pressed() and not event.is_echo() and (event as InputEventKey).physical_keycode == KEY_R:
		wipe()
		sound("paper_crumple", MIDDLE, -16.0, 0.6)
	elif event is InputEventMouseButton:
		var click := event as InputEventMouseButton
		if click.button_index == MOUSE_BUTTON_LEFT:
			var at := _board_at(click.position)
			if click.pressed and at.y > DOTS.y + 2.0:
				_pick_near(at)
				return
			_down = click.pressed
			_last = at
			if _down:
				if tool != ERASER:
					sound("marker_tap", _hand.position, -14.0, randf_range(0.95, 1.05))
				stroke(at, at)
		elif click.pressed and click.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
			_pick(posmod(tool + (1 if click.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), 5))
	elif event is InputEventMouseMotion:
		var at := _board_at((event as InputEventMouseMotion).position)
		if _down:
			_speed += _last.distance_to(at)
			stroke(_last, at)
		_last = at


## While in use: moves the marker, sets the squeak and shows new ink.
func _process(delta: float) -> void:
	if _changed:
		_changed = false
		_texture.update(_image)
	var spot := Vector3((_last.x / DOTS.x - 0.5) * BOARD.x, MIDDLE.y + (0.5 - _last.y / DOTS.y) * BOARD.y, MIDDLE.z + (0.002 if _down else 0.03))
	spot.x = clampf(spot.x, -BOARD.x / 2.0, BOARD.x / 2.0)
	spot.y = clampf(spot.y, MIDDLE.y - BOARD.y / 2.0 - 0.03, MIDDLE.y + BOARD.y / 2.0)
	_hand.position = spot if _down else _hand.position.lerp(spot, 1.0 - exp(-40.0 * delta))
	var pace := _speed / maxf(delta, 0.001) / 1000.0 # Thousands of dots a second.
	_speed = 0.0
	_voice(_rub if tool == ERASER else _squeak, _down and pace > 0.02, pace, delta)


func _voice(speaker: AudioStreamPlayer3D, rubbing: bool, pace: float, delta: float) -> void:
	var goal := clampf(0.12 + pace * 0.35, 0.0, 0.6) if rubbing else 0.0
	speaker.volume_linear = move_toward(speaker.volume_linear, goal, delta * 6.0)
	speaker.pitch_scale = lerpf(speaker.pitch_scale, clampf(0.85 + pace * 0.16, 0.8, 1.35), 1.0 - exp(-14.0 * delta))
	speaker.position = _hand.position
	if speaker.volume_linear > 0.001 and not speaker.playing:
		speaker.play(randf() * 0.8)
	elif speaker.volume_linear <= 0.001 and speaker.playing:
		speaker.stop()


func _pick(which: int) -> void:
	_put_back()
	tool = which
	if _squeak == null:
		_squeak = loop("loop_marker", MIDDLE, -60.0)
		_rub = loop("loop_eraser", MIDDLE, -60.0)
	_squeak.volume_linear = 0.0
	_rub.volume_linear = 0.0
	_squeak.stop()
	_rub.stop()
	_hand = _tools[which]
	# Held at a slant, as if by somebody standing below and to the right.
	_hand.basis = Basis.IDENTITY if which == ERASER else Basis.from_euler(Vector3(0.75, 0.6, 0.0))
	if which == ERASER:
		_hand.basis = Basis(Vector3.RIGHT, PI / 2.0)
	(_hand.get_child(0) as Node3D).position = Vector3(0, 0, 0) if which == ERASER else Vector3(0, 0, 0.068)
	sound("click", TRAY, -14.0, 1.4)
	_station.say_hint(HINT if _marks == 0 else NAMES[which])


func _pick_near(at: Vector2) -> void:
	var x := (at.x / DOTS.x - 0.5) * BOARD.x
	var best := 0
	for i: int in 5:
		if absf(_home(i).x - x) < absf(_home(best).x - x):
			best = i
	if absf(_home(best).x - x) < 0.12:
		_pick(best)


func _home(which: int) -> Vector3:
	return TRAY + Vector3(which * 0.17 + (0.06 if which == ERASER else 0.0), 0, 0)


func _put_back() -> void:
	if _hand == null:
		return
	_hand.transform = Transform3D(Basis.IDENTITY, _home(tool))
	(_hand.get_child(0) as Node3D).position = Vector3.ZERO
	_hand = null


## Finds the dot under the mouse.
func _board_at(mouse: Vector2) -> Vector2:
	var camera := get_viewport().get_camera_3d()
	var plane := Plane(global_basis.z.normalized(), to_global(MIDDLE))
	var hit: Variant = plane.intersects_ray(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))
	if hit == null:
		return _last
	var local := to_local(hit) - MIDDLE
	return Vector2(local.x / BOARD.x + 0.5, 0.5 - local.y / BOARD.y) * Vector2(DOTS)


## Markers lie along x with a tip toward -z once held. Their middle is the origin.
func _tool_mesh(which: int) -> Mesh:
	if which == ERASER:
		return OfficeItems.merge([
			[Blocks.rounded_mesh(Vector3(0.1, 0.022, 0.05), 0.006, "#23344c r0.7"), OfficeItems.at(0, 0.014, 0)],
			[Blocks.box_mesh(Vector3(0.096, 0.012, 0.046), "#8c8f8c r1"), OfficeItems.at(0, 0.0, 0)],
		])
	var along := Basis(Vector3.RIGHT, PI / 2.0)
	var ink := "#%s r0.4" % COLORS[which].to_html(false)
	return OfficeItems.merge([
		[Blocks.cylinder_mesh(Vector3(0.017, 0.1, 0.017), "#efede6 r0.35"), Transform3D(along, Vector3(0, 0, 0.008))],
		[Blocks.cylinder_mesh(Vector3(0.0175, 0.02, 0.0175), ink), Transform3D(along, Vector3(0, 0, 0.056))],
		[Blocks.cylinder_mesh(Vector3(0.012, 0.016, 0.012), ink), Transform3D(along, Vector3(0, 0, -0.05))],
		[Blocks.cylinder_mesh(Vector3(0.006, 0.012, 0.006), ink), Transform3D(along, Vector3(0, 0, -0.062))],
	])
