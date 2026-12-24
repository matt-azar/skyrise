extends Prop
## A punch clock with the real time. There is a card in the rack for the player.

var punches := 0

var _hour: Node3D
var _minute: Node3D
var _card: Node3D


func _ready() -> void:
	remember()
	_hour = pivot(Vector3(0, 0.23, 0.127))
	_minute = pivot(Vector3(0, 0.23, 0.13), _hour.get_parent())
	box(Vector3(0.009, 0.055, 0.002), Vector3(0, 0.024, 0), "#2a2320", _hour)
	box(Vector3(0.006, 0.078, 0.002), Vector3(0, 0.036, 0), "#2a2320", _minute)
	for i: int in 12:
		var angle := TAU * i / 12.0
		words(str((i + 11) % 12 + 1), 0.02, Vector3(sin(angle) * 0.078, 0.23 + cos(angle) * 0.078, 0.1265), Color("2a2320"), "sign")
	_card = pivot(Vector3(0.56, 0.13, 0.045))
	box(Vector3(0.085, 0.2, 0.002), Vector3.ZERO, "#e3d6ae r0.9", _card)
	words("YOU", 0.022, Vector3(0, 0.06, 0.002), Color("25356b"), "hand", _card)
	words("IN      OUT", 0.011, Vector3(0, 0.035, 0.002), Color("7a2a22"), "sign", _card)
	handle("Punch in", Vector3(0.36, 0.5, 0.3), Vector3(0, 0.16, 0.1), _punch)
	handle("Look at the cards", Vector3(0.5, 0.6, 0.12), Vector3(0.56, 0.16, 0.05), func(_player: Player) -> void:
		Captions.say(self, "Ortega. Lou. Pruitt. The temp. You. Everyone is in. Nobody has punched out."))
	_tell_time()


func capture() -> Variant:
	return punches


func restore(state: Variant) -> void:
	punches = int(state)


func _process(_delta: float) -> void:
	if Engine.get_process_frames() % 60 == 0:
		_tell_time()


func _tell_time() -> void:
	var now := Time.get_time_dict_from_system()
	_minute.rotation.z = -TAU * int(now.minute) / 60.0
	_hour.rotation.z = -TAU * (int(now.hour) % 12 + int(now.minute) / 60.0) / 12.0


func _punch(_player: Player) -> void:
	punches += 1
	sound("freight_punch", Vector3(0, 0.1, 0.1), -4.0)
	var home := _card.position
	var slide := create_tween()
	slide.tween_property(_card, "position", Vector3(0, 0.02, 0.14), 0.25)
	slide.tween_interval(0.25)
	slide.tween_property(_card, "position", home, 0.3)
	Captions.say(self, "%s. %s" % [FreightFinds.minutes_ago(0), "In." if punches == 1 else "In again. There is no column for out." if punches == 2 else "In."])
