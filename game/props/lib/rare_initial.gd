class_name LibRareInitial
extends RefCounted
## One initial in the making: which letter, and what has been laid, rubbed and
## painted on a grid of 512 dots. The outlines are from
## tools/assets/lib_rare_initials.py. `to_state()` packs it small for a save.

const GRID := 512
const KEPT := 256 ## Dots a side when it is put away.
const LETTERS := "ADELMOQST"
const FIELDS := "res://data/grand_library/rare_initials.json.gz"
const ART := "res://art/grand_library/rare/initials/%s.png"
const GOLD := 0
## Lapis, vermilion, green and rose, as fields ask for them.
const COLORS: Array[Color] = [Color("d4a846"), Color("1c3f9c"), Color("c23a22"), Color("3d7d54"), Color("b85468")]

static var _book: Dictionary = {}

var letter := "A"
var work := PackedByteArray() # Size, leaf, burnish and white, for each dot.
var paint := PackedByteArray() # Color and how thick.
var grid := PackedByteArray() # Which field each dot is in, 0 for none.
var kinds: Array = []
var gold_dots := 0
var paint_dots := 0
var sized := 0
var stuck := 0
var shone := 0
var painted := 0
var whitened := 0

var _work_picture: ImageTexture
var _paint_picture: ImageTexture
var _dirty := true


func _init(new_letter := "A") -> void:
	letter = new_letter
	work.resize(GRID * GRID * 4)
	paint.resize(GRID * GRID * 4)


## Reads the fields. Only needed to work on it.
func open_fields() -> void:
	if not grid.is_empty():
		return
	if _book.is_empty():
		_book = JSON.parse_string(FileAccess.get_file_as_bytes(FIELDS).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP).get_string_from_utf8())
	kinds = _book[letter].kinds
	grid = Marshalls.base64_to_raw(_book[letter].grid)
	gold_dots = 0
	paint_dots = 0
	for i: int in grid.size():
		if grid[i] > 0:
			if int(kinds[grid[i]]) == GOLD:
				gold_dots += 1
			else:
				paint_dots += 1


## The kind of field at a place from 0 to 1, or -1.
func kind_at(place: Vector2) -> int:
	var dot := Vector2i(place * GRID)
	if dot.x < 0 or dot.y < 0 or dot.x >= GRID or dot.y >= GRID:
		return -1
	var field := grid[dot.y * GRID + dot.x]
	return -1 if field == 0 else int(kinds[field])


## Size on every gold field within reach.
func lay_size(place: Vector2, radius: int) -> void:
	_each(place, radius, func(i: int, _far: float) -> void:
		if grid[i] > 0 and int(kinds[grid[i]]) == GOLD and work[i * 4] == 0:
			work[i * 4] = 255
			sized += 1)


## A square of leaf. It holds where there is size and `moist` is true, and lies loose elsewhere.
func lay_leaf(place: Vector2, half: int, moist: bool) -> void:
	var middle := Vector2i(place * GRID)
	for y: int in range(maxi(middle.y - half, 0), mini(middle.y + half, GRID)):
		for x: int in range(maxi(middle.x - half, 0), mini(middle.x + half, GRID)):
			var i := y * GRID + x
			if work[i * 4 + 1] > 150:
				continue
			if moist and work[i * 4] > 0:
				work[i * 4 + 1] = 230
				stuck += 1
			else:
				work[i * 4 + 1] = 118
	_dirty = true


## The soft brush: takes away what doesn't hold.
func sweep(place: Vector2, radius: int) -> void:
	_each(place, radius, func(i: int, _far: float) -> void:
		if work[i * 4 + 1] == 118:
			work[i * 4 + 1] = 0)


func burnish(place: Vector2, radius: int, much: int) -> void:
	_each(place, radius, func(i: int, far: float) -> void:
		if work[i * 4 + 1] > 150:
			var was := work[i * 4 + 2]
			var now := mini(was + roundi(much * (1.3 - far)), 255)
			work[i * 4 + 2] = now
			if was < 170 and now >= 170:
				shone += 1)


## Paints the fields of one kind within reach, and stops at the lines.
func brush(place: Vector2, radius: int, color: Color, kind: int) -> void:
	var red := color.r8
	var green := color.g8
	var blue := color.b8
	_each(place, radius, func(i: int, far: float) -> void:
		if grid[i] > 0 and int(kinds[grid[i]]) == kind:
			var k := i * 4
			if paint[k + 3] == 0:
				painted += 1
			paint[k] = red
			paint[k + 1] = green
			paint[k + 2] = blue
			paint[k + 3] = maxi(paint[k + 3], roundi(255.0 - 50.0 * far)))


## White lines, wherever there is paint.
func whiten(place: Vector2, radius: int) -> void:
	_each(place, radius, func(i: int, _far: float) -> void:
		if paint[i * 4 + 3] > 0 and work[i * 4 + 3] == 0:
			work[i * 4 + 3] = 255
			whitened += 1)


func _each(place: Vector2, radius: int, act: Callable) -> void:
	var middle := Vector2i(place * GRID)
	for y: int in range(maxi(middle.y - radius, 0), mini(middle.y + radius + 1, GRID)):
		var across := roundi(sqrt(maxf(radius * radius - (y - middle.y) * (y - middle.y), 0.0)))
		for x: int in range(maxi(middle.x - across, 0), mini(middle.x + across + 1, GRID)):
			act.call(y * GRID + x, Vector2(x - middle.x, y - middle.y).length() / radius)
	_dirty = true


func is_gilded() -> bool:
	return gold_dots > 0 and shone > gold_dots * 0.55


func is_finished() -> bool:
	return gold_dots > 0 and shone > gold_dots * 0.75 and painted > paint_dots * 0.7


# How it looks

func material(glow := 0.12) -> ShaderMaterial:
	var look := ShaderMaterial.new()
	look.shader = load("res://game/props/lib/rare_gilding.gdshader") as Shader
	look.set_shader_parameter(&"design", load(ART % letter.to_lower()))
	look.set_shader_parameter(&"parchment", load("res://art/textures/moby_library/paper.jpg"))
	look.set_shader_parameter(&"glow", glow)
	show_work()
	look.set_shader_parameter(&"work", _work_picture)
	look.set_shader_parameter(&"paint", _paint_picture)
	return look


## Sends what changed to the card.
func show_work() -> void:
	if not _dirty:
		return
	_dirty = false
	var size := roundi(sqrt(work.size() / 4.0))
	var first := Image.create_from_data(size, size, false, Image.FORMAT_RGBA8, work)
	var second := Image.create_from_data(size, size, false, Image.FORMAT_RGBA8, paint)
	if _work_picture == null:
		_work_picture = ImageTexture.create_from_image(first)
		_paint_picture = ImageTexture.create_from_image(second)
	else:
		_work_picture.update(first)
		_paint_picture.update(second)


func to_state() -> Dictionary:
	return {"letter": letter, "work": _pack(work), "paint": _pack(paint)}


func _pack(bytes: PackedByteArray) -> String:
	var size := roundi(sqrt(bytes.size() / 4.0))
	if size != KEPT:
		var image := Image.create_from_data(size, size, false, Image.FORMAT_RGBA8, bytes)
		image.resize(KEPT, KEPT, Image.INTERPOLATE_NEAREST)
		bytes = image.get_data()
	return Marshalls.raw_to_base64(bytes.compress(FileAccess.COMPRESSION_ZSTD))


## `large` for one still being worked on.
func from_state(state: Dictionary, large := false) -> void:
	letter = String(state.get("letter", "A"))
	if letter not in LETTERS:
		letter = "A"
	work = _unpack(String(state.get("work", "")), large)
	paint = _unpack(String(state.get("paint", "")), large)
	_work_picture = null
	_paint_picture = null
	_dirty = true
	if not large:
		return
	open_fields()
	for i: int in GRID * GRID:
		var k := i * 4
		sized += int(work[k] > 0)
		stuck += int(work[k + 1] > 150)
		shone += int(work[k + 2] >= 170)
		whitened += int(work[k + 3] > 0)
		painted += int(paint[k + 3] > 0)


func _unpack(text: String, large: bool) -> PackedByteArray:
	var bytes := PackedByteArray()
	if not text.is_empty():
		bytes = Marshalls.base64_to_raw(text).decompress(KEPT * KEPT * 4, FileAccess.COMPRESSION_ZSTD)
	if bytes.size() != KEPT * KEPT * 4:
		bytes = PackedByteArray()
		bytes.resize(KEPT * KEPT * 4)
	if large:
		var image := Image.create_from_data(KEPT, KEPT, false, Image.FORMAT_RGBA8, bytes)
		image.resize(GRID, GRID, Image.INTERPOLATE_NEAREST)
		return image.get_data()
	return bytes
