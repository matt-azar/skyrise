extends Prop
## The speaking trumpet by the trap. One person shouting down it makes all of Rome.

var _horn: Node3D
var _tween: Tween


func _ready() -> void:
	_horn = pivot(Vector3(0, 1.02, 0.02))
	lathe([Vector2(0.024, 0), Vector2(0.02, 0.03), Vector2(0.024, 0.2), Vector2(0.05, 0.42), Vector2(0.13, 0.58), Vector2(0.135, 0.585), Vector2(0.045, 0.42), Vector2(0.018, 0.2), Vector2(0.015, 0.03)], Vector3(0, -0.29, 0), "#b8923f r0.35 m0.9", _horn)
	_horn.rotation.x = 2.5
	handle("Shout for the crowd", Vector3(0.4, 0.7, 0.4), Vector3(0, 1.0, 0.02), func(_player: Player) -> void: _shout())


func _shout() -> void:
	if _tween != null and _tween.is_running():
		return
	sound("rome_heavens_crowd", Vector3(0, 0.3, 0.6), -4.0)
	Captions.say(self, "We will be satisfied; let us be satisfied.", 5.0)
	_tween = create_tween()
	_tween.tween_property(_horn, "rotation:x", 2.15, 0.25)
	_tween.tween_property(_horn, "rotation:x", 2.5, 0.5).set_delay(2.6)
	var rome := Rome.of(self)
	if rome != null:
		rome.tell(&"crowd")
