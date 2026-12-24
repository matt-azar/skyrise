extends Prop
## A swivel chair. The top comes from data, the seat is the prop's own, and a
## push sends both round.

const TOP := "res://game/props/generated/study_chair_top.tscn" # Loaded late, as it is made from data.

var _turner: Node3D
var _tween: Tween


func _ready() -> void:
	remember()
	_turner = pivot(Vector3.ZERO)
	_turner.add_child((load(TOP) as PackedScene).instantiate())
	for seat: Node in find_children("*", "Seat", false, false):
		seat.reparent(_turner)
	handle("Spin the chair", Vector3(0.5, 0.3, 0.12), Vector3(0, 0.98, -0.27), _on_push, _turner)


func capture() -> Variant:
	return _turner.rotation.y


func restore(state: Variant) -> void:
	_turner.rotation.y = float(state)


func _on_push(_player: Player) -> void:
	if _tween != null and _tween.is_running():
		return
	sound("penthouse_library_globe", Vector3(0, 0.4, 0), -14.0, 1.3)
	_tween = create_tween()
	var turned := _turner.rotation.y + TAU * 1.0 + randf_range(0.6, 1.9)
	_tween.tween_property(_turner, "rotation:y", turned, 2.6).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(func() -> void: _turner.rotation.y = wrapf(turned, -PI, PI))
