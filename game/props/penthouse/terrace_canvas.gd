class_name PenthouseCanvas
extends RefCounted
## A small oil painting: what is on it, how paint goes on, and how it is kept.
##
## A brush drags a row of bristles, each with a little more or less paint, picks
## up what is wet underneath and slowly runs dry. The picture is saved as a JPEG
## in base64, about 15 KB, and only packed again after it changed.

const PIXELS := Vector2i(256, 192)
const SIZE := Vector2(0.8, 0.6) # Meters.
const PRIMED := Color(0.87, 0.84, 0.77)
const UNDOS := 14
const BRISTLES := 31

var texture: ImageTexture
var painted := false

var _data := PackedByteArray()
var _packed := ""
var _old: Array[PackedByteArray] = []
var _bristles := PackedFloat32Array()
var _loaded := Color.WHITE # What is on the brush now.
var _wet := 1.0
var _carried := PackedFloat32Array() # What a smearing brush drags along.


func _init(packed := "") -> void:
	_bristles.resize(BRISTLES)
	if packed.is_empty() or not _unpack(packed):
		var blank := Image.create(PIXELS.x, PIXELS.y, false, Image.FORMAT_RGB8)
		blank.fill(PRIMED)
		_data = blank.get_data()
	texture = ImageTexture.create_from_image(image())


func image() -> Image:
	return Image.create_from_data(PIXELS.x, PIXELS.y, false, Image.FORMAT_RGB8, _data)


func pack() -> String:
	if _packed.is_empty() and painted:
		_packed = Marshalls.raw_to_base64(image().save_jpg_to_buffer(0.9))
	return _packed


func _unpack(packed: String) -> bool:
	var picture := Image.new()
	if picture.load_jpg_from_buffer(Marshalls.base64_to_raw(packed)) != OK or picture.get_size() != PIXELS:
		return false
	picture.convert(Image.FORMAT_RGB8)
	_data = picture.get_data()
	_packed = packed
	painted = true
	return true


## Faint pencil lines of the skyline, for somebody to start from.
func pencil() -> void:
	var picture := image()
	var dice := RandomNumberGenerator.new()
	dice.seed = 1931
	var lead := PRIMED.darkened(0.22)
	var x := 0
	var last := 120
	while x < PIXELS.x:
		var wide := dice.randi_range(9, 26)
		var top := dice.randi_range(62, 128)
		picture.fill_rect(Rect2i(x, mini(top, last), 1, absi(top - last) + 1), lead)
		picture.fill_rect(Rect2i(x, top, wide, 1), lead)
		if dice.randf() < 0.3:
			picture.fill_rect(Rect2i(x + wide / 2, top - 14, 1, 14), lead)
		last = top
		x += wide
	picture.fill_rect(Rect2i(0, 168, PIXELS.x, 1), lead)
	_data = picture.get_data()
	show()


func show() -> void:
	texture.update(image())


func clear() -> void:
	remember()
	var blank := Image.create(PIXELS.x, PIXELS.y, false, Image.FORMAT_RGB8)
	blank.fill(PRIMED)
	_data = blank.get_data()
	painted = false
	_packed = ""
	show()


func remember() -> void:
	_old.append(_data.duplicate())
	if _old.size() > UNDOS:
		_old.pop_front()


func undo() -> bool:
	if _old.is_empty():
		return false
	_data = _old.pop_back()
	_packed = ""
	painted = true
	show()
	return true


func begin(color: Color) -> void:
	remember()
	_loaded = color
	_wet = 1.0
	_carried.clear()
	for i: int in BRISTLES:
		_bristles[i] = randf_range(0.35, 1.0)


## Draws from one point to another, in pixels. A smear adds no paint of its own.
func stroke(from: Vector2, to: Vector2, radius: float, smear := false) -> void:
	painted = true
	_packed = ""
	var length := from.distance_to(to)
	var way := (to - from) / length if length > 0.01 else Vector2.RIGHT
	var step := maxf(radius * 0.38, 1.0)
	var count := maxi(ceili(length / step), 1)
	for i: int in count:
		var at := from.lerp(to, float(i + 1) / count)
		if smear:
			_drag(at, radius)
		else:
			_dab(at, way, radius)
		_wet = maxf(_wet - step / 620.0, 0.25)


func _dab(at: Vector2, way: Vector2, radius: float) -> void:
	var low := Vector2i((at - Vector2.ONE * radius).floor()).clamp(Vector2i.ZERO, PIXELS - Vector2i.ONE)
	var high := Vector2i((at + Vector2.ONE * radius).ceil()).clamp(Vector2i.ZERO, PIXELS - Vector2i.ONE)
	var red := _loaded.r * 255.0
	var green := _loaded.g * 255.0
	var blue := _loaded.b * 255.0
	var across := Vector2(-way.y, way.x) * (BRISTLES - 1) / (2.0 * radius)
	var half := (BRISTLES - 1) / 2.0
	for y: int in range(low.y, high.y + 1):
		for x: int in range(low.x, high.x + 1):
			var off := Vector2(x, y) + Vector2(0.5, 0.5) - at
			var out := off.length() / radius
			if out >= 1.0:
				continue
			var hair := _bristles[clampi(roundi(off.dot(across) + half), 0, BRISTLES - 1)]
			var cover := minf((1.0 - out) * 4.0, 1.0) * clampf(hair + _wet - 0.45, 0.0, 1.0) * 0.62
			var shade := 0.93 + hair * 0.1 # Ridges of paint catch the light.
			var i := (y * PIXELS.x + x) * 3
			_data[i] = clampi(roundi(lerpf(_data[i], red * shade, cover)), 0, 255)
			_data[i + 1] = clampi(roundi(lerpf(_data[i + 1], green * shade, cover)), 0, 255)
			_data[i + 2] = clampi(roundi(lerpf(_data[i + 2], blue * shade, cover)), 0, 255)
	# A little of what was there comes away on the brush.
	var middle := Vector2i(at)
	if Rect2i(Vector2i.ZERO, PIXELS).has_point(middle):
		var i := (middle.y * PIXELS.x + middle.x) * 3
		_loaded = _loaded.lerp(Color8(_data[i], _data[i + 1], _data[i + 2]), 0.012)


func _drag(at: Vector2, radius: float) -> void:
	var reach := ceili(radius)
	var wide := reach * 2 + 1
	var fresh := _carried.size() != wide * wide * 3
	if fresh:
		_carried.resize(wide * wide * 3)
	var middle := Vector2i(at)
	for dy: int in range(-reach, reach + 1):
		for dx: int in range(-reach, reach + 1):
			var x := middle.x + dx
			var y := middle.y + dy
			if x < 0 or y < 0 or x >= PIXELS.x or y >= PIXELS.y:
				continue
			var out := Vector2(dx, dy).length() / radius
			var i := (y * PIXELS.x + x) * 3
			var j := ((dy + reach) * wide + dx + reach) * 3
			var hold := 0.0 if out >= 1.0 else minf((1.0 - out) * 3.0, 1.0) * 0.72
			for channel: int in 3:
				var there := float(_data[i + channel])
				var carried := there if fresh or _carried[j + channel] == 0.0 else _carried[j + channel]
				var mixed := lerpf(there, carried, hold)
				_data[i + channel] = roundi(mixed)
				_carried[j + channel] = lerpf(carried, there, 0.22)


## A stretched canvas with this picture on it. It hangs or stands facing +Z,
## with its middle at the origin.
func board() -> Node3D:
	var root := Node3D.new()
	var linen := MeshInstance3D.new()
	linen.mesh = Blocks.box_mesh(Vector3(SIZE.x, SIZE.y, 0.02), "#cfc4a8 r0.95")
	linen.position.z = -0.0105
	root.add_child(linen)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = texture
	paint.roughness = 0.45
	paint.emission_enabled = true # So that night colors can be told apart.
	paint.emission_texture = texture
	paint.emission_energy_multiplier = 0.16
	var quad := QuadMesh.new()
	quad.size = SIZE
	quad.material = paint
	var picture := MeshInstance3D.new()
	picture.name = "Picture"
	picture.mesh = quad
	root.add_child(picture)
	Blocks.light_from_probes(root)
	return root


## The painting as something to carry.
func held() -> Held:
	var result := Held.new(&"painting", "Painting", Vector3(SIZE.x, 0.03, SIZE.y))
	result.pose = Transform3D(Basis.from_euler(Vector3(-0.35, -0.25, 0.04)), Vector3(0.36, -0.42, -0.95))
	result.mass = 1.0
	result.data = {"image": pack()}
	var face := board()
	face.position.y = SIZE.y * 0.42
	result.add_child(face)
	return result
