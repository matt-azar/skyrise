extends Prop
## A clock that strikes, sixteen centuries early. It only knows one hour.

var _hammer: Node3D
var _voice: Voice
var _busy := false


func _ready() -> void:
	_hammer = pivot(Vector3(0.17, 0.62, 0.1))
	tube([Vector3(0, -0.12, 0), Vector3(0, 0.06, 0)] as Array[Vector3], 0.008, "#34322f r0.6 m0.6", _hammer)
	ball(0.026, Vector3(0, 0.07, 0), "#7a5a30 r0.42 m0.85", _hammer)
	for i: int in 12:
		var a := TAU * (i + 1) / 12.0
		words(["I", "II", "III", "IIII", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII"][i], 0.042, Vector3(sin(a) * 0.172, 0.25 + cos(a) * 0.172, 0.0935), Color("2a1a10"), "serif_bold").rotation.z = -a
	var hand := pivot(Vector3(0, 0.25, 0.096))
	hand.rotation.z = -TAU * 8.0 / 12.0
	box(Vector3(0.014, 0.15, 0.004), Vector3(0, 0.055, 0), "#7e2b20 r0.6", hand)
	_voice = Voice.add_to(self, Vector3(0, 0, 0.5))
	handle("Ask the hour", Vector3(0.56, 0.96, 0.3), Vector3(0, 0.34, 0.1), func(_player: Player) -> void: _strike())


func _strike() -> void:
	if _busy:
		return
	_busy = true
	sound("rome_caesar_strike", Vector3(0, 0.7, 0.1), -3.0)
	var beat := create_tween()
	for i: int in 8:
		beat.tween_property(_hammer, "rotation:z", 0.42, 0.07)
		beat.tween_property(_hammer, "rotation:z", 0.0, 0.93)
	await beat.finished
	_voice.speak("rome_caesar/eight")
	_busy = false
