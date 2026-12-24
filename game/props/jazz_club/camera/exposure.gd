class_name LullCameraExposure
extends Node3D
## Exposes a plate. For one frame the player's own view goes to the lens, the words on
## the screen go away, the flash goes off, and whoever is there is there. The picture is
## that frame of the screen.

const SHAPE := 1.25 ## Width by height.

var crowd := LullCameraCrowd.new()
var _flash: SpotLight3D
var _white: ColorRect


func _init() -> void:
	name = "Exposure"
	add_child(crowd)


func _ready() -> void:
	top_level = true
	_flash = SpotLight3D.new()
	_flash.light_color = Color("fff3e2")
	_flash.light_energy = 9.0
	_flash.light_specular = 0.35
	_flash.spot_range = 16.0
	_flash.spot_attenuation = 0.9
	_flash.spot_angle = 52.0
	_flash.spot_angle_attenuation = 0.5
	_flash.shadow_enabled = true
	_flash.shadow_bias = 0.05
	_flash.light_bake_mode = Light3D.BAKE_DISABLED
	_flash.hide()
	add_child(_flash)
	var over := CanvasLayer.new()
	over.layer = 4
	_white = ColorRect.new()
	_white.color = Color.TRANSPARENT
	_white.set_anchors_preset(Control.PRESET_FULL_RECT)
	_white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.add_child(_white)
	_white.hide()
	add_child(over)


## Takes a picture from `eye`, `field` degrees high. `people` are the places where somebody
## is, from the crowd. `flash` is how strong the bulb is, and 0 is none.
func take(eye: Transform3D, field: float, people: Array[Dictionary], flash := 1.0) -> Image:
	var before := get_viewport().get_camera_3d()
	var lens := Camera3D.new()
	add_child(lens)
	lens.global_transform = eye
	lens.fov = field
	lens.near = 0.05
	lens.far = 6000.0
	if before != null:
		lens.cull_mask = before.cull_mask
		lens.environment = before.environment
	var words: Array[CanvasLayer] = []
	for node: Node in get_tree().root.find_children("*", "CanvasLayer", true, false):
		if (node as CanvasLayer).visible:
			words.append(node as CanvasLayer)
			(node as CanvasLayer).hide()
	if flash > 0.0:
		_flash.global_transform = eye * Transform3D(Basis.IDENTITY, Vector3(-0.17, 0.12, 0.0))
		_flash.light_energy = 9.0 * flash
		_flash.show()
	if not people.is_empty():
		crowd.bring(people)
	lens.make_current()
	var picture: Image
	if DisplayServer.get_name() == "headless":
		await get_tree().process_frame
		picture = _blank()
	else:
		await RenderingServer.frame_post_draw
	# Gone again before anything else happens.
	crowd.clear()
	if is_instance_valid(before):
		before.make_current()
	lens.queue_free()
	for layer: CanvasLayer in words:
		if is_instance_valid(layer):
			layer.show()
	if picture == null:
		picture = _cut(get_viewport().get_texture().get_image())
	if flash > 0.0:
		_fade()
	return picture


## The middle of the screen, as large as a plate.
static func _cut(shot: Image) -> Image:
	var tall := shot.get_height()
	var wide := mini(roundi(tall * SHAPE), shot.get_width())
	var cut := shot.get_region(Rect2i((shot.get_width() - wide) / 2, 0, wide, tall))
	cut.convert(Image.FORMAT_RGB8)
	if tall >= LullCameraAlbum.SIZE.y * 1.5: # Melts the dots that people are made of.
		cut.shrink_x2()
	cut.resize(LullCameraAlbum.SIZE.x, LullCameraAlbum.SIZE.y, Image.INTERPOLATE_LANCZOS)
	cut.convert(Image.FORMAT_L8)
	cut.convert(Image.FORMAT_RGB8)
	return cut


func _fade() -> void:
	_white.show()
	_white.color = Color(1.0, 0.98, 0.94, 0.96)
	_flash.shadow_enabled = false
	var tween := create_tween().set_parallel()
	tween.tween_property(_white, ^"color", Color(1.0, 0.9, 0.78, 0.0), 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(_flash, ^"light_energy", 0.0, 0.22)
	tween.chain().tween_callback(func() -> void:
		_white.hide()
		_flash.hide()
		_flash.shadow_enabled = true)


## Something to develop where nothing is drawn, as in tests.
static func _blank() -> Image:
	var picture := Image.create_empty(LullCameraAlbum.SIZE.x, LullCameraAlbum.SIZE.y, false, Image.FORMAT_RGB8)
	picture.fill(Color(0.2, 0.2, 0.2))
	picture.fill_rect(Rect2i(120, 90, 240, 200), Color(0.7, 0.7, 0.7))
	return picture
