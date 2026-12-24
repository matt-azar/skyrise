class_name MobyDeepBell
extends Prop
## A ship's bell in what is left of its belfry. Under water it speaks low, and
## small lives in the silt light up as the sound goes by.

const REST := 1.85

var _swing: Node3D
var _tongue: Node3D
var _tween: Tween


func _ready() -> void:
	MobyDeep.add(self, "bell_frame")
	_swing = pivot(Vector3(0, REST, 0))
	MobyDeep.add(_swing, "bell", MobyDeep.thing(0.5))
	_tongue = pivot(Vector3.ZERO, _swing)
	MobyDeep.add(_tongue, "clapper")
	handle("Ring the drowned bell", Vector3(0.55, 1.0, 0.55), Vector3(0, 1.45, 0), func(_player: Player) -> void: strike())


func strike() -> void:
	sound("moby_deep_bell", Vector3(0, 1.5, 0), 2.0)
	MobyDeep.ring(self)
	var ship := Pequod.of(self)
	if ship != null:
		ship.tell(&"rang", {"bell": "deep"})
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(_tongue, ^"rotation:x", 0.32, 0.12)
	var far := 0.2
	for i: int in 7: # Water slows it.
		_tween.tween_property(_swing, ^"rotation:x", far, 0.75)
		_tween.parallel().tween_property(_tongue, ^"rotation:x", -far * 0.7, 0.75)
		far *= -0.62
	_tween.tween_property(_swing, ^"rotation:x", 0.0, 0.6)
	_tween.parallel().tween_property(_tongue, ^"rotation:x", 0.0, 0.6)
