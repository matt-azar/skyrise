class_name HauntedFrontSpade
extends HauntedProp
## A spade standing in the family plot, which is four inches deep.

const LINES: Array[String] = ["Concrete.", "Still concrete.", "Somebody on the floor below asks you to stop.", "You have moved a teaspoon of earth. It moves back."]

var digs := 0

var _spade: Node3D
var _busy := false


func _ready() -> void:
	_spade = pivot(Vector3.ZERO)
	_spade.rotation = Vector3(0.16, 0.3, 0.05)
	cylinder(0.016, 0.72, Vector3(0, 0.62, 0), "haunted_boards", _spade)
	rounded(Vector3(0.13, 0.03, 0.03), 0.01, Vector3(0, 1.0, 0), "haunted_boards", _spade)
	part(HauntedShapes.prism(PackedVector2Array([Vector2(-0.09, 0.28), Vector2(0.09, 0.28), Vector2(0.088, 0.08), Vector2(0.05, 0.015), Vector2(0, 0), Vector2(-0.05, 0.015), Vector2(-0.088, 0.08)]), 0.006, Blocks.material("haunted_iron")), Vector3(0, 0, 0), _spade)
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
		Captions.say(self, LINES[digs % LINES.size()])
		digs += 1)
	tween.tween_interval(0.4)
	tween.tween_callback(func() -> void: _busy = false)
