extends Prop
## A white canvas, white paint and a lamp. What was painted shows when the lamp
## is turned down.

const SIZE := Vector2(0.86, 0.64)
const DOTS := Vector2i(258, 192)
const MOST := 2600 ## Dabs that are remembered.
const MIDDLE := Vector3(0, 1.20, 0.052)

## Each dab is x, y and width in dots, all in one row of numbers.
var dabs: Array[int] = []

var _room: MobyBowerWhite
var _station: PropStation
var _paint: Image
var _texture: ImageTexture
var _skin: ShaderMaterial
var _brush: Node3D
var _at := Vector2(0.5, 0.5)
var _was := Vector2(-1, -1)
var _lean: Basis
var _dirty := false
var _rub := 0.0


func _ready() -> void:
	remember()
	_room = MobyBowerWhite.of(self)
	var white := _room.paint() if _room != null else MobyBower.paint("white")
	MobyBower.add(self, "white/easel", white)
	_paint = Image.create_empty(DOTS.x, DOTS.y, false, Image.FORMAT_L8)
	_texture = ImageTexture.create_from_image(_paint)
	var values := {"paint": _texture, "texel": Vector2(1.0 / DOTS.x, 1.0 / DOTS.y)}
	_skin = _room.paint("canvas", values, "canvas") if _room != null else MobyBower.paint("canvas", values)
	_lean = Basis(Vector3.RIGHT, -0.13)
	var edge := box(Vector3(SIZE.x, SIZE.y, 0.022), MIDDLE - _lean * Vector3(0, 0, 0.012), "#ffffff")
	edge.basis = _lean
	edge.material_override = _room.paint("foot", {"flat_color": 0.75}) if _room != null else white
	var sheet := QuadMesh.new()
	sheet.size = SIZE
	var canvas := part(sheet, MIDDLE + _lean * Vector3(0, 0, 0.0015)) # In front of the edge
	canvas.basis = _lean
	canvas.material_override = _skin
	# Four pots, all of them white, on the ledge
	for i: int in 4:
		var pot := lathe([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.028, 0.03), Vector2(0.024, 0.04), Vector2(0.024, 0.036), Vector2(0, 0.034)], Vector3(-0.36 + 0.075 * i, 0.835, 0.085), "#ffffff")
		pot.material_override = _room.paint("foot", {"flat_color": 0.75}) if _room != null else white
	_brush = pivot(Vector3(0.3, 0.846, 0.09))
	for piece: Array in [[Vector3(0, 0, 0.02), Vector3(0, 0, 0.21), 0.005, 0.72], [Vector3(0, 0, -0.012), Vector3(0, 0, 0.02), 0.009, 0.82]]:
		tube([piece[0], piece[1]] as Array[Vector3], piece[2], "#ffffff", _brush).material_override = _room.paint("brush%.2f" % float(piece[3]), {"flat_color": piece[3]}) if _room != null else white
	_put_down()
	_station = station("Paint", "[Mouse]  Move the brush      Hold [Space]  Paint      [Q]  Scrape it clean", Vector3(0.95, 0.8, 0.25), Vector3(0, 1.18, 0.12), Vector3(0, 1.36, 1.02), MIDDLE)
	_station.field_of_view = 58.0
	_station.began.connect(func() -> void: _was = Vector2(-1, -1))
	_station.finished.connect(_put_down)
	_station.pressed.connect(_on_pressed)
	_make_lamp()


## The lamp stands to the left of the canvas and lights the whole room.
func _make_lamp() -> void:
	var at := Vector3(-0.95, 0, 0.25)
	var skin := _room.paint("foot", {"flat_color": 0.75}) if _room != null else MobyBower.paint("white")
	lathe([Vector2(0, 0), Vector2(0.15, 0), Vector2(0.15, 0.02), Vector2(0.03, 0.05), Vector2(0.016, 0.1), Vector2(0.016, 1.28), Vector2(0.06, 1.32), Vector2(0.075, 1.38), Vector2(0.03, 1.43), Vector2(0, 1.43)], at, "#ffffff").material_override = skin
	var glass := lathe([Vector2(0.045, 0), Vector2(0.075, 0.07), Vector2(0.06, 0.15), Vector2(0.035, 0.24), Vector2(0.032, 0.30)], at + Vector3(0, 1.43, 0), "#fffaf0 g1.2")
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var low := "#c9b48c g0.35"
	var knob := handle("Turn down the lamp", Vector3(0.26, 0.5, 0.26), at + Vector3(0, 1.45, 0), func(_player: Player) -> void: pass)
	knob.used.connect(func(_player: Player) -> void:
		if _room == null:
			return
		_room.set_lamp(not _room.is_lamp_low)
		sound("moby_bower_lamp", at + Vector3(0, 1.4, 0), -8.0, 0.9 if _room.is_lamp_low else 1.1))
	MobyBower.every(self, 0.3, func() -> void:
		if _room != null:
			knob.prompt = "Turn up the lamp" if _room.is_lamp_low else "Turn down the lamp"
			glass.material_override = Blocks.material(low) if _room.is_lamp_low else null)


func _put_down() -> void:
	_brush.position = Vector3(0.25, 0.85, 0.09)
	_brush.basis = Basis(Vector3.UP, 1.4)


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var by := (event as InputEventMouseMotion).screen_relative * 0.0013 * Settings.mouse_sensitivity
		_at = (_at + by / SIZE * 0.8).clamp(Vector2.ZERO, Vector2.ONE)
	elif event.is_action_pressed(&"extra"):
		dabs.clear()
		_paint.fill(Color.BLACK)
		_texture.update(_paint)
		sound("moby_bower_scrape", MIDDLE, -8.0)


func _process(delta: float) -> void:
	if not _station.in_use():
		return
	_at = (_at + _station.stick() * delta * 0.35).clamp(Vector2.ZERO, Vector2.ONE)
	var on := _station.is_held()
	var spot := MIDDLE + _lean * Vector3((_at.x - 0.5) * SIZE.x, (0.5 - _at.y) * SIZE.y, 0.014 if on else 0.05)
	_brush.position = _brush.position.lerp(spot, 1.0 - exp(-18.0 * delta))
	_brush.basis = Basis(Vector3.UP, 0.45) * Basis(Vector3.RIGHT, -0.55)
	if on:
		stroke(_was if _was.x >= 0.0 else _at, _at)
		_rub -= delta
		if _rub < 0.0 and _was.distance_to(_at) > 0.002:
			_rub = 0.28
			sound("moby_bower_brush", spot, -17.0, randf_range(0.85, 1.15))
		_was = _at
	else:
		_was = Vector2(-1, -1)
	if _dirty:
		_dirty = false
		_texture.update(_paint)


## Lays paint from one point to another. Both are 0 to 1 across the canvas.
func stroke(from: Vector2, to: Vector2) -> void:
	var a := from * Vector2(DOTS)
	var b := to * Vector2(DOTS)
	var steps := maxi(ceili(a.distance_to(b) / 2.0), 1)
	for i: int in steps:
		var p := a.lerp(b, (i + 1.0) / steps)
		if dabs.size() < MOST * 3:
			dabs.append_array([int(p.x), int(p.y), 5])
		_dab(Vector2i(p), 5)
	_dirty = true


func _dab(at: Vector2i, wide: int) -> void:
	for y: int in range(maxi(at.y - wide, 0), mini(at.y + wide + 1, DOTS.y)):
		for x: int in range(maxi(at.x - wide, 0), mini(at.x + wide + 1, DOTS.x)):
			var far := Vector2(x - at.x, y - at.y).length() / wide
			if far < 1.0:
				var bristle := 0.8 + 0.2 * sin(x * 2.1 + y * 1.3)
				var have := _paint.get_pixel(x, y).r
				_paint.set_pixel(x, y, Color.WHITE * maxf(have, (1.0 - far * far * far) * bristle * 0.9))


func capture() -> Dictionary:
	return {"dabs": dabs}


func restore(state: Dictionary) -> void:
	dabs.assign((state.get("dabs", []) as Array).map(func(v: Variant) -> int: return int(v)))
	_paint.fill(Color.BLACK)
	for i: int in range(0, dabs.size() - 2, 3):
		_dab(Vector2i(dabs[i], dabs[i + 1]), clampi(dabs[i + 2], 1, 9))
	_texture.update(_paint)
