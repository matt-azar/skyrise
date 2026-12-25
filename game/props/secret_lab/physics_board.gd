extends SchoolBoard
## Dr. Vail's blackboard. Her sums can be corrected, or rubbed out and done again.

const CHALK := "res://art/textures/lab_physics/chalk.png"

var _is_filled := false


func _ready() -> void:
	super()
	_texture.set_image(_sums())
	_station.began.connect(_fill)


func restore(state: Variant) -> void:
	_is_filled = state is String and not String(state).is_empty()
	if _is_filled:
		_texture.set_image(_image)
		super(state)


func _sums() -> Image:
	var found := (load(CHALK) as Texture2D).get_image()
	if found.is_compressed():
		found.decompress()
	found.clear_mipmaps()
	found.convert(Image.FORMAT_RGBA8)
	if found.get_size() != _dots:
		found.resize(_dots.x, _dots.y)
	return found


## The writing becomes chalk that can be rubbed out, once somebody steps up to it.
func _fill() -> void:
	if _is_filled:
		return
	_is_filled = true
	_image = _sums()
	var pixels := _image.get_data()
	for i: int in _ink.size():
		var amount := pixels[i * 4 + 3] >> 3
		if amount > 0:
			_ink[i] = (1 << 5) | amount


func stroke(from: Vector2, to: Vector2) -> void:
	_fill()
	super(from, to)
