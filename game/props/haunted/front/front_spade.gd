class_name HauntedFrontSpade
extends HauntedProp
## A spade standing in the family plot, which is four inches deep.

const Pieces := preload("res://game/props/mall/pieces.gd")

var _spade: Node3D
var _busy := false


func _ready() -> void:
	_spade = pivot(Vector3.ZERO)
	_spade.rotation = Vector3(0.16, 0.3, 0.05)
	part(Pieces.of("basement_spade", "basement_spade"), Vector3.ZERO, _spade)
	handle("Dig", Vector3(0.24, 0.9, 0.24), Vector3(0, 0.55, 0), dig)


func dig(_by: Player = null) -> void:
	if _busy:
		return
	_busy = true
	var tween := create_tween()
	tween.tween_property(_spade, ^"position:y", 0.24, 0.35).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_spade, ^"position:y", 0.0, 0.12).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		sound("haunted_front_spade", Vector3.ZERO, -5.0)
		Captions.say(self, "There is concrete four inches down."))
	tween.tween_interval(0.4)
	tween.tween_callback(func() -> void: _busy = false)
