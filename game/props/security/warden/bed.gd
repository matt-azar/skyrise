extends Prop
## The warden's bed. Lie down, and close your eyes if you like.

const DREAMS: Array[String] = ["You dream of a round room. Every chair in it is turned to you, kindly.", "You dream that somebody is counting. They get to you, and they smile, and they start again.",
	"You dream of nothing, and somebody writes it down."]

var naps := 0

var _station: PropStation
var _layer: CanvasLayer


func _ready() -> void:
	remember()
	_station = station("Lie down", "[Space]  Close your eyes     [Esc]  Get up", Vector3(1.24, 0.4, 2.0), Vector3(0, 0.5, 0), Vector3(0.05, 0.86, -0.72), Vector3(-0.35, 1.9, 2.4))
	_station.field_of_view = 80.0
	_station.began.connect(func() -> void: sound("mall_beds_spring", Vector3(0, 0.5, 0), -14.0, 0.8))
	_station.finished.connect(_wake)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and _station.is_held():
			if _layer == null:
				_sleep()
			else:
				_wake())


func _sleep() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 0 # Under the captions.
	add_child(_layer)
	var lids := ColorRect.new()
	lids.color = Color(0, 0, 0, 0)
	lids.set_anchors_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(lids)
	_station.say_hint("[Space]  Wake up")
	var closing := lids.create_tween()
	closing.tween_property(lids, "color:a", 1.0, 1.6)
	closing.tween_interval(0.6)
	closing.tween_callback(func() -> void:
		Captions.say(self, DREAMS[naps % DREAMS.size()], 5.0)
		naps += 1)


func _wake() -> void:
	if _layer != null:
		_layer.queue_free()
		_layer = null
		_station.say_hint("[Space]  Close your eyes     [Esc]  Get up")


func capture() -> int:
	return naps


func restore(state: Variant) -> void:
	naps = int(state)
