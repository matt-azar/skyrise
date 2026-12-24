extends Prop
## A penny scale that tells the truth, and a fortune.

const DIAL := Vector3(0, 1.34, 0.105)
const YOU := 163.0
const FORTUNES: Array[String] = ["You will be hungry again.", "A friend will order for two.", "Look up around half past ten.", "Someone is saving you a stool.", "The long way home is open.", "You weigh less than you think."]

var weighed := 0

var _needle: Node3D
var _busy := false


func _ready() -> void:
	remember()
	var face := part(DinerSignsBoard.piece("weight", 0.34), DIAL)
	face.scale = Vector3(1, 1, 1)
	_needle = pivot(DIAL + Vector3(0, 0, 0.006))
	part(Shapes.prism(PackedVector2Array([Vector2(-0.007, -0.03), Vector2(0.007, -0.03), Vector2(0.0015, 0.125), Vector2(-0.0015, 0.125)]), 0.002, Blocks.material("#c4202b r0.4")), Vector3.ZERO, _needle)
	cylinder(0.013, 0.008, Vector3.ZERO, "#c3c8cb r0.28 m0.9", _needle).rotation.x = PI / 2.0
	_needle.rotation.z = _angle(0.0)
	handle("Weigh yourself", Vector3(0.44, 0.9, 0.24), Vector3(0, 1.1, 0.04), func(_player: Player) -> void: weigh())


static func _angle(pounds: float) -> float:
	return deg_to_rad(140.0 - 280.0 * clampf(pounds / 300.0, 0.0, 1.0))


func weigh() -> void:
	if _busy:
		return
	_busy = true
	weighed += 1
	var pounds := YOU
	var held := Hands.carried(self)
	if held != null:
		pounds += held.mass * 2.2
	sound("diner_signs_coin", Vector3(0, 1.1, 0.1), -8.0)
	var tween := create_tween()
	tween.tween_property(_needle, "rotation:z", _angle(pounds), 1.6).set_delay(0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void: Captions.say(self, "%d pounds. %s" % [roundi(pounds), FORTUNES[(weighed - 1) % FORTUNES.size()]]))
	tween.tween_interval(3.0)
	tween.tween_property(_needle, "rotation:z", _angle(0.0), 0.8).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void: _busy = false)


func capture() -> Variant:
	return weighed


func restore(state: Variant) -> void:
	weighed = int(state)
