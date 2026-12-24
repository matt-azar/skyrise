class_name HauntedBlink
extends CanvasLayer
## Shuts the player's eyes for a moment while something changes.


static func over(from: Node, action: Callable, closing := 0.14, opening := 0.35) -> void:
	var lids := HauntedBlink.new()
	lids.layer = 0
	var sheet := ColorRect.new()
	sheet.color = Color(0.004, 0.005, 0.006, 0.0)
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lids.add_child(sheet)
	from.add_child(lids)
	var tween := lids.create_tween()
	tween.tween_property(sheet, "color:a", 1.0, closing)
	tween.tween_callback(action)
	tween.tween_interval(0.05)
	tween.tween_property(sheet, "color:a", 0.0, opening)
	tween.tween_callback(lids.queue_free)
