extends Prop
## A coin-less stereoscope with five slides. The last one was taken in this room.

const SLIDES: Array[Array] = [["scene_beach", "1. The shore, morning"], ["scene_pier", "2. The pier, noon"], ["scene_wreck", "3. The Marguerite, 40 m"], ["scene_deep", "4. Farther down"], ["scene_room", "5. The shop, today"]]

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
	words("SEE THE SEA", 0.034, Vector3(0, 1.034, 0.1125), Color("d9b46a"), "deco")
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


func _print() -> void:
	var id: String = SLIDES[_slide][0]
	await ShopPrint.onto(_paper, ShopPrint.page(Vector2(1200, 640), Color.BLACK, func(on: Control) -> void:
		ShopScenes.draw(on, id, Rect2(330, 95, 540, 450))
		# The two round windows, run together into one, with soft edges.
		for i: int in 26:
			on.draw_arc(Vector2(600, 320), 214.0 + i * 13.0, 0, TAU, 72, Color(0, 0, 0, minf(0.1 + i * 0.13, 1.0)), 14.0)), self)
