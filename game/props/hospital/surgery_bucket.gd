class_name HospitalSurgeryBucket
extends Prop
## A kick bucket on casters. It may be kicked. It comes to rest a little way off, and
## the next kick sends it home.

var _away := false
var _home := Vector3.ZERO


func _ready() -> void:
	_home = position
	handle("Kick the bucket", Vector3(0.42, 0.4, 0.42), Vector3(0, 0.2, 0), func(_player: Player) -> void: kick())


func kick() -> void:
	_away = not _away
	sound("hospital_surgery_dish_1", Vector3(0, 0.2, 0), -6.0, 0.6)
	sound("hospital_surgery_casters", Vector3.ZERO, -14.0, 1.4)
	var tween := create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_property(self, "position", _home + (Vector3(0.0, 0, 0.55) if _away else Vector3.ZERO), 1.3)
	tween.tween_property(self, "rotation:y", rotation.y + 2.4, 1.3)
	if randf() < 0.3:
		Captions.say(self, "Somebody had to.")
