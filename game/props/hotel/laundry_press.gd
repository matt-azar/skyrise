extends Prop
## A steam press. Pull it down for a long hiss and a sharp crease.

var _lid: Node3D
var _steam: CPUParticles3D
var _busy := false


func _ready() -> void:
	_lid = pivot(Vector3(0, 1.06, -0.3))
	rounded(Vector3(1.05, 0.1, 0.44), 0.04, Vector3(0, 0.05, 0.32), "#d8d4c8 r0.25 m0.8", _lid)
	rounded(Vector3(1.0, 0.025, 0.4), 0.01, Vector3(0, -0.008, 0.32), "#ece5d6 r0.95", _lid)
	tube([Vector3(-0.3, 0.08, 0.5), Vector3(-0.3, 0.12, 0.62), Vector3(0.3, 0.12, 0.62), Vector3(0.3, 0.08, 0.5)], 0.014, "hotel_brass", _lid)
	_lid.rotation.x = -0.75
	_steam = HotelFood.steam(self, Vector3(0, 1.05, 0.05), 0.35, 26, 0.6)
	_steam.emitting = false
	handle("Pull down the press", Vector3(1.1, 0.75, 0.5), Vector3(0, 1.35, 0.1), func(_player: Player) -> void:
		if _busy:
			return
		_busy = true
		var pull := create_tween()
		pull.tween_property(_lid, "rotation:x", 0.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		pull.tween_callback(func() -> void:
			sound("hotel_press", Vector3(0, 1.1, 0), -6.0)
			_steam.emitting = true
			Captions.say(self, _words()))
		pull.tween_interval(1.7)
		pull.tween_callback(func() -> void: _steam.emitting = false)
		pull.tween_property(_lid, "rotation:x", -0.75, 0.6).set_trans(Tween.TRANS_SINE)
		pull.tween_callback(func() -> void: _busy = false))
	Blocks.light_from_probes(self)


func _words() -> String:
	if Hands.has(self, "linen"):
		return "Pressed twice. It could stand up by itself."
	if Hands.has(self, "washed") or Hands.has(self, "sheet"):
		return "Too big for the press. The mangle is for sheets."
	return "The jacket on the board gets one more crease."
