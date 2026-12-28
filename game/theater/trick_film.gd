class_name TrickFilm
extends Node
## The film made on the trick stage. Each frame is a row of numbers that says how
## the puppets stood and the lamps were lit, and showing the film poses the set
## again in front of the same lens.
##
## The big screen asks for `show_at(second)` as long as it runs. When nobody has
## asked for a moment, the set goes back to how the player left it.

const GROUP := &"trick_film"
const MOST := 96
const RATE := 8.0 # Frames a second.
const SIZE := Vector2i(400, 300)
const FIELD := 34.0 # Degrees, up and down.
const PATIENCE := 400 # Milliseconds.

var stage: TrickSet
var frames: Array[PackedFloat32Array] = []

var _viewport: SubViewport
var _lens: Camera3D
var _showing := -1
var _asked := -10000


## The film on this floor, or null.
static func of(node: Node) -> TrickFilm:
	return node.get_tree().get_first_node_in_group(GROUP) as TrickFilm


func _init() -> void:
	name = "Film"
	add_to_group(GROUP)


func _ready() -> void:
	set_process(false)


func has_film() -> bool:
	return not frames.is_empty()


func seconds() -> float:
	return frames.size() / RATE


## The picture. It is only drawn anew when `show_at` comes to another frame.
func texture() -> Texture2D:
	_build()
	return _viewport.get_texture()


## Poses the set as it was at this time in the film, and draws it.
func show_at(second: float) -> void:
	_build()
	_asked = Time.get_ticks_msec()
	set_process(true)
	var wanted := clampi(int(second * RATE), 0, maxi(frames.size() - 1, 0))
	if stage.is_working(): # The player has the puppets in hand.
		_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		_showing = -1
		return
	if wanted == _showing:
		return
	_showing = wanted
	if has_film():
		stage.show_frame(frames[wanted])
	_lens.global_transform = stage.lens_place()
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


## True while the big screen has the set.
func is_showing() -> bool:
	return is_processing()


func add(frame: PackedFloat32Array) -> bool:
	if frames.size() >= MOST:
		return false
	frames.append(frame.duplicate())
	return true


func undo() -> bool:
	return has_film() and frames.pop_back() != null


func clear() -> void:
	frames.clear()


## One short line of text for each frame, to keep saves small.
func pack() -> Array[String]:
	var lines: Array[String] = []
	for frame: PackedFloat32Array in frames:
		lines.append(to_line(frame))
	return lines


func unpack(lines: Array, long: int) -> void:
	frames.clear()
	for line: Variant in lines.slice(0, MOST):
		var frame := from_line(str(line))
		if frame.size() == long:
			frames.append(frame)


static func to_line(frame: PackedFloat32Array) -> String:
	var parts := PackedStringArray()
	for value: float in frame:
		parts.append(String.num(value, 3))
	return ",".join(parts)


static func from_line(line: String) -> PackedFloat32Array:
	var frame := PackedFloat32Array()
	for part: String in line.split(",", false):
		frame.append(part.to_float())
	return frame


func _process(_delta: float) -> void:
	if Time.get_ticks_msec() - _asked < PATIENCE:
		return
	_showing = -1
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	set_process(false)
	if not stage.is_working():
		stage.show_now()


func _build() -> void:
	if _viewport != null:
		return
	_viewport = SubViewport.new()
	_viewport.size = SIZE
	_viewport.msaa_3d = Viewport.MSAA_2X
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	SecondView.start_dark(_viewport)
	add_child(_viewport)
	_lens = Camera3D.new()
	_lens.fov = FIELD
	_lens.near = 0.05
	_lens.far = 12.0
	_lens.cull_mask = 1 # Not the finder's marks.
	var gray := Environment.new()
	gray.background_mode = Environment.BG_COLOR
	gray.background_color = Color.BLACK
	gray.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	gray.ambient_light_color = Color.WHITE
	gray.ambient_light_energy = 0.16
	gray.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	gray.tonemap_white = 3.0
	gray.adjustment_enabled = true
	gray.adjustment_saturation = 0.0
	gray.adjustment_contrast = 1.15
	_lens.environment = gray
	_viewport.add_child(_lens)
	_lens.global_transform = stage.lens_place()
