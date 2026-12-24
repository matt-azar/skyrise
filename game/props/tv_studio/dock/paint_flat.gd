extends Prop
## An unfinished sky on the paint frame. The player can finish it, with eight
## cans of paint and a wide brush, and it stays the way it was left.

const PIXELS := Vector2i(200, 140)
const SIZE := Vector2(1.5, 1.05)
const MIDDLE := Vector3(0, 1.45, 0.05)
const PAINTS: Array[Color] = [Color("1c2650"), Color("4a80a8"), Color("a4ccd4"), Color("f0e8d4"), Color("f2b45a"), Color("d8703c"), Color("7a4a72"), Color("2a2430")]

var _picture: Image
var _texture: ImageTexture
var _station: PropStation
var _brush: MeshInstance3D
var _paint := 4
var _at := Vector2(0.5, 0.4)
var _last := Vector2(-1, -1)
var _by_mouse := false
var _changed := false


func _ready() -> void:
	remember()
	_picture = Image.create(PIXELS.x, PIXELS.y, false, Image.FORMAT_RGB8)
	_half_done()
	_texture = ImageTexture.new()
	_update()
	var quad := QuadMesh.new()
	quad.size = SIZE
	quad.material = AtticKit.canvas(_texture, 0.14)
	part(quad, MIDDLE)
	_brush = AtticKit.ring(self, 0.05, 0.004, MIDDLE, "#ffffff r0.5")
	_brush.mesh.surface_set_material(0, (_brush.mesh.surface_get_material(0) as StandardMaterial3D).duplicate())
	_brush.hide()
	for i: int in PAINTS.size():
		var can := pivot(Vector3(-0.63 + i * 0.18, 0.74, 0.16))
		AtticKit.lathe(can, [Vector2(0.055, 0), Vector2(0.055, 0.1), Vector2(0.058, 0.104), Vector2(0.05, 0.104), Vector2(0.05, 0.085)], Vector3.ZERO, "#b8b8b4 r0.35 m1", Vector3.ZERO, 16)
		AtticKit.lathe(can, [Vector2(0.051, 0.084), Vector2(0, 0.0845)], Vector3.ZERO, "#%s r0.2" % PAINTS[i].to_html(false), Vector3.ZERO, 16)
		AtticKit.lathe(can, [Vector2(0.0555, 0.02), Vector2(0.0555, 0.07)], Vector3.ZERO, "#%s r0.7" % PAINTS[i].to_html(false), Vector3.ZERO, 16)
		AtticKit.fuse(can)
	_station = station("Finish the sky", "Drag, or [A] [D] [W] [S] and [Space]  Paint     [1]-[8]  Color     [Q]  Next color     [Esc]  Step back",
			Vector3(1.5, 1.2, 0.12), Vector3(0, 1.4, 0.1), Vector3(0, 1.38, 1.22), Vector3(0, 1.36, 0))
	_station.wants_mouse = true
	_station.field_of_view = 60.0
	_station.pressed.connect(_pressed)
	_station.began.connect(func() -> void:
		_brush.show()
		_show_brush())
	_station.finished.connect(func() -> void:
		_brush.hide()
		_by_mouse = false)


func capture() -> Variant:
	return Marshalls.raw_to_base64(_picture.save_png_to_buffer()) if _changed else ""


func restore(state: Variant) -> void:
	if String(state).is_empty():
		return
	var kept := Image.new()
	if kept.load_png_from_buffer(Marshalls.base64_to_raw(state)) == OK and kept.get_size() == PIXELS:
		kept.convert(Image.FORMAT_RGB8)
		_picture = kept
		_changed = true
		_update()


## Paints from the last place to this one. Places run from 0 to 1.
func stroke(from: Vector2, to: Vector2, tint: Color) -> void:
	var length := (to - from).length() * PIXELS.x
	for i: int in ceili(length / 2.0) + 1:
		_dab(from.lerp(to, minf(i * 2.0 / maxf(length, 0.01), 1.0)), tint, 7.0)
	_changed = true
	_update()


## One press of a brush whose bristles do not all reach.
func _dab(at: Vector2, tint: Color, wide: float) -> void:
	var middle := at * Vector2(PIXELS)
	for y: int in range(maxi(floori(middle.y - wide), 0), mini(ceili(middle.y + wide), PIXELS.y)):
		for x: int in range(maxi(floori(middle.x - wide), 0), mini(ceili(middle.x + wide), PIXELS.x)):
			var away := Vector2(x, y).distance_to(middle) / wide
			if away < 1.0:
				var bristle := 0.35 + 0.65 * absf(sin(y * 2.7 + x * 0.12))
				_picture.set_pixel(x, y, _picture.get_pixel(x, y).lerp(tint, clampf((1.0 - away) * 1.6, 0.0, 1.0) * bristle * 0.6))


func _half_done() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 6
	for y: int in PIXELS.y:
		for x: int in PIXELS.x:
			_picture.set_pixel(x, y, Color("d8ccb0").darkened(dice.randf() * 0.05))
	# Somebody got as far as the top left corner.
	for i: int in 150:
		var at := Vector2(dice.randf() * dice.randf_range(0.5, 1.0), dice.randf() * 0.62)
		var tint := PAINTS[0].lerp(PAINTS[6], clampf(at.y * 2.6, 0, 1)).lerp(PAINTS[5], clampf(at.y * 3.0 - 1.0, 0, 1))
		if at.x + at.y * 0.8 < 0.85:
			for j: int in 6:
				_dab(at + Vector2(j * 0.012, 0), tint, 6.0)


func _update() -> void:
	var shown := _picture.duplicate() as Image
	shown.generate_mipmaps()
	_texture.set_image(shown)


func _pressed(event: InputEvent) -> void:
	var picked := Captions.picked(event)
	if picked >= 0 and picked < PAINTS.size():
		_paint = picked
		_dip()
	elif event.is_action_pressed(&"extra"):
		_paint = (_paint + 1) % PAINTS.size()
		_dip()
	elif event is InputEventMouse:
		var at := _place_under((event as InputEventMouse).position)
		var down := ((event as InputEventMouse).button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
		if event is InputEventMouseButton and event.is_pressed() and at.y > 1.0:
			var can := roundi((((at.x - 0.5) * SIZE.x) * 0.9 + 0.63) / 0.18)
			if can >= 0 and can < PAINTS.size():
				_paint = can
				_dip()
			return
		_at = at.clamp(Vector2.ZERO, Vector2.ONE)
		_by_mouse = down and at == _at
		_paint_on(_by_mouse)


func _dip() -> void:
	sound("tv_attic_brush", MIDDLE, -12.0, 0.7)
	_show_brush()


func _process(delta: float) -> void:
	if _station.player == null or _by_mouse:
		return
	var stick := _station.stick()
	if stick != Vector2.ZERO:
		_at = (_at + stick * delta * Vector2(0.55, 0.75)).clamp(Vector2.ZERO, Vector2.ONE)
	if stick != Vector2.ZERO or _station.is_held() or _last.x >= 0.0:
		_paint_on(_station.is_held())


func _paint_on(down: bool) -> void:
	if down:
		if _last.x < 0.0:
			sound("tv_attic_brush", MIDDLE, -8.0, randf_range(0.9, 1.15))
			_last = _at
		stroke(_last, _at, PAINTS[_paint])
		_last = _at
	else:
		_last = Vector2(-1, -1)
	_show_brush()


func _show_brush() -> void:
	_brush.position = MIDDLE + Vector3((_at.x - 0.5) * SIZE.x, (0.5 - _at.y) * SIZE.y, 0.012)
	(_brush.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = PAINTS[_paint].lightened(0.15)


func _place_under(point: Vector2) -> Vector2:
	var eye := get_viewport().get_camera_3d()
	var from := to_local(eye.project_ray_origin(point))
	var way := global_basis.inverse() * eye.project_ray_normal(point)
	var hit := from + way * ((MIDDLE.z - from.z) / minf(way.z, -0.001))
	return Vector2((hit.x - MIDDLE.x) / SIZE.x + 0.5, 0.5 - (hit.y - MIDDLE.y) / SIZE.y)
