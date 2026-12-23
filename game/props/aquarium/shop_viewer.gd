extends Prop
## A coin-less stereoscope with five slides. The last one was taken in this room.

const SLIDES: Array[Array] = [["scene_beach", "1. The shore, morning"], ["scene_pier", "2. The pier, noon"], ["scene_wreck", "3. The Marguerite, 40 m"], ["scene_deep", "4. Farther down"], ["scene_room", "5. The shop, today"]]

var _edges := _soft_edges()
var _slide := 0
var _station: PropStation
var _picture: MeshInstance3D
var _paper: StandardMaterial3D
var _busy := false


func _ready() -> void:
	_paper = StandardMaterial3D.new()
	_paper.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_picture = ShopKit.sheet(Vector2(0.3, 0.16), _paper)
	_picture.position = Vector3(0, 1.12, -0.15)
	_picture.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_picture)
	words("SEE THE SEA", 0.034, Vector3(0, 1.2, 0.1125), Color("d9b46a"), "deco")
	_station = station("Look into the viewer", "", Vector3(0.36, 0.34, 0.3), Vector3(0, 1.12, 0.04), Vector3(0, 1.12, -0.03), Vector3(0, 1.12, -0.15))
	_station.field_of_view = 52.0
	_station.began.connect(func() -> void: _show())
	_station.pressed.connect(_on_pressed)
	_print()


func _show() -> void:
	_station.say_hint("%s      [A] [D]  Change the slide" % SLIDES[_slide][1])


func _on_pressed(event: InputEvent) -> void:
	var step := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
	if event.is_action_pressed(&"fire") and _station._armed:
		step = 1
	if step == 0 or _busy:
		return
	_busy = true
	sound("click", Vector3(0, 1.12, 0), -6.0, 0.7)
	_slide = posmod(_slide + step, SLIDES.size())
	var change := create_tween()
	change.tween_property(_picture, "position:y", 1.3, 0.12)
	await change.finished
	await _print()
	change = create_tween()
	change.tween_property(_picture, "position:y", 1.12, 0.16)
	await change.finished
	_show()
	_busy = false


## Clear in the middle and black at the rim. Kept, since a drawing doesn't hold
## on to what it is drawn with.
static func _soft_edges() -> GradientTexture2D:
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.68, 0.86, 1.0])
	fade.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, 0.6), Color.BLACK])
	var made := GradientTexture2D.new()
	made.gradient = fade
	made.fill = GradientTexture2D.FILL_RADIAL
	made.fill_from = Vector2(0.5, 0.5)
	made.fill_to = Vector2(0.94, 0.5)
	made.width = 330
	made.height = 330
	return made


func _print() -> void:
	var id: String = SLIDES[_slide][0]
	await ShopPrint.onto(_paper, ShopPrint.page(Vector2(1200, 640), Color.BLACK, func(on: Control) -> void:
		ShopScenes.draw(on, id, Rect2(270, 45, 660, 550))
		# The two round windows, run together into one, with soft edges.
		on.draw_texture_rect(_edges, Rect2(270, -10, 660, 660), false)), self)
