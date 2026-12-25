class_name MoonLanderFade
extends CanvasLayer
## Black over the screen while something is changed behind it.

var _black := ColorRect.new()


## Darkens, calls `action`, and lightens again.
static func through(from: Node, action: Callable, dark := 0.35) -> void:
	var made := new()
	from.get_tree().root.add_child(made)
	made._run(action, dark)


func _init() -> void:
	name = "LanderFade"
	layer = 5
	_black.color = Color(0, 0, 0, 0)
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_black)


func _run(action: Callable, dark: float) -> void:
	var tween := create_tween()
	tween.tween_property(_black, ^"color:a", 1.0, dark)
	tween.tween_callback(func() -> void:
		if action.is_valid():
			action.call())
	tween.tween_interval(0.12)
	tween.tween_property(_black, ^"color:a", 0.0, dark * 1.4)
	tween.tween_callback(queue_free)
