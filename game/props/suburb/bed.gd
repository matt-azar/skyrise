class_name SuburbBed
extends Prop
## A made bed. Lie down and close your eyes, and the sky moves on an hour. The
## origin is the middle of the bed on the floor, and the pillows are at -z.

const FADE := 0.7

@export var wide := 1.4
@export var cover := "#6f93b5"

var _station: PropStation
var _lids: ColorRect
var _shut := false


func _ready() -> void:
	var long := 1.95
	rounded(Vector3(wide + 0.06, 0.95, 0.05), 0.02, Vector3(0, 0.475, -long / 2 - 0.02), "#f0ece0 r0.45")
	rounded(Vector3(wide + 0.06, 0.45, 0.05), 0.02, Vector3(0, 0.225, long / 2 + 0.02), "#f0ece0 r0.45")
	rounded(Vector3(wide, 0.18, long), 0.03, Vector3(0, 0.22, 0), "#d9d2c0 r0.9")
	rounded(Vector3(wide - 0.02, 0.2, long - 0.04), 0.07, Vector3(0, 0.41, 0), "#f4f1e8 r0.95")
	rounded(Vector3(wide + 0.05, 0.2, long * 0.68), 0.06, Vector3(0, 0.425, long * 0.155), cover + " r0.95")
	rounded(Vector3(wide + 0.055, 0.06, 0.22), 0.025, Vector3(0, 0.505, -long * 0.16), "#f4f1e8 r0.95")
	for x: float in ([-wide / 4, wide / 4] if wide > 1.2 else [0.0]):
		rounded(Vector3(0.56, 0.13, 0.34), 0.06, Vector3(x, 0.55, -long * 0.38), "#f7f5ee r0.95").rotation.x = 0.2
	Blocks.add_shape(self, "Shape", Vector3(wide, 0.5, long), Vector3(0, 0.25, 0))
	Blocks.add_shape(self, "Board", Vector3(wide, 0.95, 0.06), Vector3(0, 0.475, -long / 2 - 0.02))
	_station = station("Lie down", "[Space] Close your eyes", Vector3(wide, 0.35, long * 0.9), Vector3(0, 0.55, 0), Vector3(0, 0.78, -long * 0.36), Vector3(0, 1.35, long * 0.62))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire"):
			sleep())
	_station.began.connect(func() -> void: sound("rustle", Vector3(0, 0.6, 0), -10.0, 0.8))
	_station.finished.connect(func() -> void: sound("rustle", Vector3(0, 0.6, 0), -12.0), CONNECT_DEFERRED)
	var layer := CanvasLayer.new()
	layer.layer = 1
	add_child(layer)
	_lids = ColorRect.new()
	_lids.color = Color(0.01, 0.008, 0.012, 0.0)
	_lids.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lids.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lids.visible = false
	layer.add_child(_lids)


## The hour and the lamps change while the eyes are shut.
func sleep() -> void:
	if _shut:
		return
	_shut = true
	_lids.visible = true
	var tween := create_tween()
	tween.tween_property(_lids, ^"color:a", 1.0, FADE)
	tween.tween_interval(0.8)
	tween.tween_callback(func() -> void:
		var town := SuburbTown.of(self)
		town.set_hour(((town.hour + 1) % 4) as SuburbTown.Hour)
		for i: int in 4:
			town.turn_one()
		town.tell(&"slept"))
	tween.tween_interval(1.0)
	tween.tween_property(_lids, ^"color:a", 0.0, FADE * 1.6)
	tween.tween_callback(func() -> void:
		_lids.visible = false
		_shut = false)
