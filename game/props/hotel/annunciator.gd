class_name HotelAnnunciator
extends Prop
## The brass board that tells the manager who wants something. A shutter drops in
## a room's window when it rings, orders or calls, and stays until reset.

var dropped: Array[int] = []

var _flags: Dictionary[int, Node3D] = {}


func _ready() -> void:
	remember()
	HotelPanel.add(self, "annunciator.png", Vector2(1.1, 0.86), Vector3(0, 0, 0.0475), 0.12)
	handle("Clear the board", Vector3(0.3, 0.14, 0.1), Vector3(0, -0.5, 0.05), func(_player: Player) -> void: clear())
	var hotel := Hotel.of(self)
	if hotel != null:
		hotel.news.connect(_on_news)


func capture() -> Variant:
	return dropped


func restore(state: Variant) -> void:
	for jack: Variant in (state as Array):
		drop(int(jack), true)


func _on_news(what: StringName, about: Dictionary) -> void:
	match what:
		&"ordered", &"wake_up", &"checked_in":
			drop(HotelSwitchboard.jack_of(String(about.get("room", ""))))
		&"bell":
			drop(HotelSwitchboard.jack_of("desk"))
		&"call":
			drop(HotelSwitchboard.jack_of(String(about.get("from", ""))))


func drop(jack: int, quietly := false) -> void:
	if jack < 0 or dropped.has(jack):
		return
	dropped.append(jack)
	var flag := pivot(Vector3((jack % 7 - 3) * 0.14, 0.43 - (144.0 + jack / 7 * 120.0) / 800.0, 0.05))
	box(Vector3(0.096, 0.06, 0.003), Vector3(0, -0.032, 0), "#c24a2c r0.5 g0.35", flag)
	cylinder(0.012, 0.004, Vector3(0, -0.032, 0.002), "hotel_china", flag).rotation.x = PI / 2.0
	_flags[jack] = flag
	if quietly:
		return
	sound("hotel_flag", flag.position, -6.0)
	var tween := create_tween()
	tween.tween_property(flag, "rotation:x", 0.0, 0.35).from(-1.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func clear() -> void:
	sound("breaker", Vector3(0, -0.5, 0.05), -8.0, 1.3)
	if dropped.is_empty():
		Captions.say(self, "Nobody wants anything.", 1.8)
	for flag: Node3D in _flags.values():
		var tween := create_tween()
		tween.tween_property(flag, "rotation:x", -1.5, 0.15)
		tween.tween_callback(flag.queue_free)
	_flags.clear()
	dropped.clear()
