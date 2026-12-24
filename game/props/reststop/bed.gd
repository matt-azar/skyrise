extends Prop
## A motel bed. Lie down and listen; shut your eyes and it is still 2:41.

@export var room := "201"
## Somebody has been in it.
@export var slept_in := false

var _station: PropStation
var _layer: CanvasLayer
var _asleep := false
var _cover: MeshInstance3D


func _ready() -> void:
	_station = station("Lie down", "[Space]  Close your eyes      [Esc]  Get up", Vector3(1.66, 0.68, 2.1), Vector3(0, 0.34, 0.02),
			Vector3(-0.3, 0.86, -0.72), Vector3(0.1, 1.15, 2.6))
	_station.field_of_view = 78.0
	_station.began.connect(func() -> void: sound("reststop_springs", Vector3(0, 0.5, 0), -8.0))
	_station.finished.connect(_wake)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and not _asleep:
			_sleep())


func _sleep() -> void:
	_asleep = true
	_layer = CanvasLayer.new()
	_layer.layer = 0
	add_child(_layer)
	var black := ColorRect.new()
	black.color = Color(0, 0, 0, 0)
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(black)
	_station.say_hint("[Esc]  Wake up")
	var dim := create_tween()
	dim.tween_property(black, "color:a", 1.0, 3.0)
	await get_tree().create_timer(5.0, false).timeout
	if not _asleep:
		return
	var lines: Array[String] = ["A truck changes down, a long way off.", "Somebody next door turns over.", "Tires on the wet road. They don't slow.", "You dream about driving. You arrive here."]
	Captions.say(self, lines[int(RestStop.of(self).value(&"nights", 0)) % lines.size()], 4.0)
	sound("reststop_pass", Vector3(0, 1, 8), -8.0)
	await get_tree().create_timer(6.0, false).timeout
	if not _asleep:
		return
	RestStop.of(self).put(&"nights", int(RestStop.of(self).value(&"nights", 0)) + 1)
	fact("reststop_slept")
	if _station.in_use():
		_station.leave()


func _wake() -> void:
	if _layer != null:
		_layer.queue_free()
		_layer = null
		Captions.say(self, "2:41.")
	_asleep = false
