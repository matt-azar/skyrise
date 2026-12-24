class_name RomeStreetEyelids
extends CanvasLayer
## Closes the player's eyes, and opens them again.

var _lids: Array[ColorRect] = []


func _init() -> void:
	layer = 0
	for i: int in 2:
		var lid := ColorRect.new()
		lid.color = Color("05040a")
		lid.anchor_right = 1.0
		lid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(lid)
		_lids.append(lid)
	shut(0.0)


## `amount` runs from 0, open, to 1, closed.
func shut(amount: float) -> void:
	visible = amount > 0.0
	_lids[0].anchor_top = 0.0
	_lids[0].anchor_bottom = amount * 0.55
	_lids[1].anchor_top = 1.0 - amount * 0.55
	_lids[1].anchor_bottom = 1.0


func move(to: float, seconds: float) -> Tween:
	var from := _lids[0].anchor_bottom / 0.55
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_method(shut, from, to, seconds)
	return tween
