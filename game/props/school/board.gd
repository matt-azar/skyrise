class_name SchoolBoard
extends Prop
## Something to draw on with the mouse: a chalkboard, or paper on an easel.
##
## The drawing is a grid of bytes: the top three bits are the color, from 1, and
## the rest is how much of it there is. Compressed, that makes a small save. A
## board starts with the writing in art/pictures/school/chalk_<words>.png.

const CHALKS: Array[Color] = [Color("f1efe4"), Color("efd76a"), Color("e79a9a"), Color("9cc3e0")]
const PAINTS: Array[Color] = [Color("b8332a"), Color("e3b02e"), Color("2f5f9c"), Color("3f7f4a"), Color("26231f"), Color("f6f1e2")]
const FULL := 31

@export var words_on_it := ""
@export var area: Array = [3.6, 1.2]
## Where the middle of the surface is.
@export var middle := Vector3(0, 1.55, 0.03)
## Paint on paper instead of chalk.
@export var paint := false

var tool := 0
var size := Vector2.ONE

var _dots := Vector2i.ZERO
var _ink := PackedByteArray()
var _image: Image
var _texture: ImageTexture
var _station: PropStation
var _hand: Node3D
var _rub: AudioStreamPlayer3D
var _scratch: AudioStreamPlayer3D
var _down := false
var _last := Vector2(-1, -1)
var _speed := 0.0
var _changed := false
var _touched := false
var _saved := ""
var _is_saved := true


func _ready() -> void:
	remember()
	set_process(false)
	size = Vector2(area[0], area[1])
	_dots = Vector2i(size * (300.0 if not paint else 620.0))
	_ink.resize(_dots.x * _dots.y)
	_image = Image.create_empty(_dots.x, _dots.y, false, Image.FORMAT_RGBA8)
	if not words_on_it.is_empty():
		_start_with((load(SchoolKit.FOLDER + "chalk_%s.png" % words_on_it) as Texture2D).get_image())
	_texture = ImageTexture.create_from_image(_image)
	var look := StandardMaterial3D.new()
	look.albedo_texture = _texture
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.roughness = 0.95 if not paint else 0.5
	if paint:
		box(Vector3(size.x + 0.04, size.y + 0.04, 0.002), middle, "#f7f4ea r0.8")
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = look
	part(quad, middle + Vector3(0, 0, 0.002))
	var hint := "[Mouse]  Paint      [1] - [6]  Colors      [R]  Fresh sheet      [Esc]  Step back" if paint \
			else "[Mouse]  Write      [1] - [4]  Chalk      [5]  Eraser      [R]  Wipe it all      [Esc]  Step back"
	var away := maxf(size.y, size.x / 1.7) * (0.72 if not paint else 0.85)
	_station = station("Paint something" if paint else "Write on the board", hint, Vector3(size.x, size.y, 0.05), middle, middle + Vector3(0, 0.02, away), middle)
	_station.wants_mouse = true
	_station.pressed.connect(_on_input)
	_station.began.connect(func() -> void:
		if _scratch == null:
			_scratch = loop("loop_school_chalk" if not paint else "loop_school_eraser", middle, -60.0)
			_rub = loop("loop_school_eraser", middle, -60.0)
		_pick(tool)
		set_process(true))
	_station.finished.connect(func() -> void:
		_down = false
		set_process(false)
		_scratch.stop()
		_rub.stop()
		if _hand != null:
			_hand.queue_free()
			_hand = null)


func capture() -> Variant:
	if not _touched:
		return ""
	if not _is_saved:
		_saved = Marshalls.raw_to_base64(_ink.compress(FileAccess.COMPRESSION_ZSTD))
		_is_saved = true
	return _saved


func restore(state: Variant) -> void:
	if not state is String or String(state).is_empty():
		return
	var found := Marshalls.base64_to_raw(state).decompress(_dots.x * _dots.y, FileAccess.COMPRESSION_ZSTD)
	if found.size() != _dots.x * _dots.y:
		return
	_ink = found
	_saved = state
	_touched = true
	var pixels := PackedByteArray()
	pixels.resize(_ink.size() * 4)
	for i: int in _ink.size():
		if _ink[i] != 0:
			pixels.encode_u32(i * 4, _color_of(_ink[i]).to_abgr32())
	_image = Image.create_from_data(_dots.x, _dots.y, false, Image.FORMAT_RGBA8, pixels)
	_texture.update(_image)


func colors() -> Array[Color]:
	return PAINTS if paint else CHALKS


## How many dots have a good amount of color on them.
func drawn() -> int:
	var count := 0
	for dot: int in _ink:
		if dot & FULL > 9:
			count += 1
	return count


func _start_with(old: Image) -> void:
	if old.is_compressed():
		old.decompress()
	old.clear_mipmaps()
	old.convert(Image.FORMAT_L8)
	if old.get_size() != _dots:
		old.resize(_dots.x, _dots.y)
	var grey := old.get_data()
	var pixels := PackedByteArray()
	pixels.resize(grey.size() * 4)
	for i: int in grey.size():
		var amount := grey[i] >> 3
		if amount > 0:
			_ink[i] = (1 << 5) | amount
			pixels.encode_u32(i * 4, _color_of(_ink[i]).to_abgr32())
	_image = Image.create_from_data(_dots.x, _dots.y, false, Image.FORMAT_RGBA8, pixels)


func _color_of(dot: int) -> Color:
	var color := colors()[clampi((dot >> 5) - 1, 0, colors().size() - 1)]
	color.a = float(dot & FULL) / FULL * (0.93 if not paint else 1.0)
	return color


func is_erasing() -> bool:
	return not paint and tool == CHALKS.size()


## Draws from one point to another, in dots from the top left.
func stroke(from: Vector2, to: Vector2) -> void:
	_touched = true
	_is_saved = false
	_changed = true
	var steps := maxi(1, ceili(from.distance_to(to) / (9.0 if is_erasing() else 1.6 if not paint else 3.0)))
	for i: int in steps + 1:
		var at := from.lerp(to, float(i) / steps)
		if is_erasing():
			_erase(at)
		else:
			_dab(at)


func wipe() -> void:
	_touched = true
	_is_saved = false
	_ink.fill(0)
	_image.fill(Color(0, 0, 0, 0))
	_texture.update(_image)


func _dab(at: Vector2) -> void:
	var radius := 9.0 if paint else 2.1
	var reach := ceili(radius + 1.0)
	var near := Vector2i(at.round())
	for y: int in range(maxi(near.y - reach, 0), mini(near.y + reach + 1, _dots.y)):
		for x: int in range(maxi(near.x - reach, 0), mini(near.x + reach + 1, _dots.x)):
			var cover := clampf(radius + 0.5 - Vector2(x, y).distance_to(at), 0.0, 1.0)
			if cover <= 0.0:
				continue
			if not paint and (x * 7919 + y * 104729) % 9 < 2: # The board's tooth.
				cover *= 0.35
			elif paint and (x * 31 + y * 7) % 11 == 0:
				cover *= 0.85
			var amount := ceili(cover * FULL)
			var index := y * _dots.x + x
			if amount >= (_ink[index] & FULL) or _ink[index] >> 5 != tool + 1 and amount > 12:
				_ink[index] = ((tool + 1) << 5) | amount
				_image.set_pixel(x, y, _color_of(_ink[index]))


## Chalk never comes off all at once.
func _erase(at: Vector2) -> void:
	var pad := Vector2(21, 9)
	var area := Rect2i(Vector2i(at - pad), Vector2i(pad * 2.0)).intersection(Rect2i(Vector2i.ZERO, _dots))
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			var index := y * _dots.x + x
			var dot := _ink[index]
			if dot != 0:
				var left := (dot & FULL) / 5
				_ink[index] = (dot & ~FULL) | left if left > 0 else 0
				_image.set_pixel(x, y, _color_of(_ink[index]) if left > 0 else Color(0, 0, 0, 0))


func _on_input(event: InputEvent) -> void:
	var picked := Captions.picked(event)
	var tools := colors().size() + (0 if paint else 1)
	if picked >= 0 and picked < tools:
		_pick(picked)
	elif event is InputEventKey and event.is_pressed() and not event.is_echo() and (event as InputEventKey).physical_keycode == KEY_R:
		wipe()
		sound("school_fold" if paint else "school_clap", middle, -12.0)
	elif event is InputEventMouseButton:
		var click := event as InputEventMouseButton
		if click.button_index == MOUSE_BUTTON_LEFT:
			_down = click.pressed
			_last = _dot_at(click.position)
			if _down:
				if not paint and not is_erasing():
					sound("school_chalk_tap", _hand.position, -14.0, randf_range(0.95, 1.05))
				stroke(_last, _last)
		elif click.pressed and click.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
			_pick(posmod(tool + (1 if click.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), tools))
	elif event is InputEventMouseMotion:
		var at := _dot_at((event as InputEventMouseMotion).position)
		if _down:
			_speed += _last.distance_to(at)
			stroke(_last, at)
		_last = at


func _process(delta: float) -> void:
	if _changed:
		_changed = false
		_texture.update(_image)
	var spot := middle + Vector3((_last.x / _dots.x - 0.5) * size.x, (0.5 - _last.y / _dots.y) * size.y, 0.004 if _down else 0.03)
	_hand.position = spot
	var pace := _speed / maxf(delta, 0.001) / 1000.0
	_speed = 0.0
	for speaker: AudioStreamPlayer3D in [_scratch, _rub]:
		var wanted := clampf(0.1 + pace * 0.4, 0.0, 0.55) if _down and pace > 0.02 and (speaker == _rub) == is_erasing() else 0.0
		speaker.volume_linear = move_toward(speaker.volume_linear, wanted, delta * 6.0)
		if speaker.volume_linear > 0.001 and not speaker.playing:
			speaker.play(randf())
		elif speaker.volume_linear <= 0.001 and speaker.playing:
			speaker.stop()


func _pick(which: int) -> void:
	tool = which
	if _hand != null:
		_hand.queue_free()
	_hand = pivot(middle + Vector3(0, 0, 0.03))
	if is_erasing():
		part(SchoolThings.mesh("eraser"), Vector3.ZERO, _hand).rotation.x = PI / 2.0
	else:
		var tint := "#%s r0.8" % colors()[tool].to_html(false)
		var stick := pivot(Vector3.ZERO, _hand)
		stick.rotation = Vector3(0.9, 0.5, 0)
		if paint:
			cylinder(0.006, 0.24, Vector3(0, 0, 0.14), "#c9975a r0.5", stick).rotation.x = PI / 2.0
			cylinder(0.008, 0.03, Vector3(0, 0, 0.012), tint, stick).rotation.x = PI / 2.0
		else:
			cylinder(0.005, 0.06, Vector3(0, 0, 0.03), tint, stick).rotation.x = PI / 2.0
	sound("click", middle, -18.0, 1.4)


func _dot_at(mouse: Vector2) -> Vector2:
	var camera := get_viewport().get_camera_3d()
	var plane := Plane(global_basis.z.normalized(), to_global(middle))
	var hit: Variant = plane.intersects_ray(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse))
	if hit == null:
		return _last
	var local := to_local(hit) - middle
	return Vector2(local.x / size.x + 0.5, 0.5 - local.y / size.y) * Vector2(_dots)
