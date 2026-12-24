class_name RestPastryOven
extends Prop
## The deck oven. The upper deck takes a soufflé: it has a window and a small light, and a
## sign that asks for patience. It rises while the door stays shut. The lower deck keeps the
## croissants warm, and a speaking tube beside it still has Bettine at the other end.

const READY := 45.0 # Seconds until it is done.
const LATE := 80.0 # When it starts to be very brown.
const RUINED := 170.0 # It gets no worse than this.
const SHELF := Vector3(-0.29, 1.035, 0.08)
const LOWER := Vector3(-0.29, 0.475, 0.12)
const DOOR := Vector3(1.12, 0.48, 0.035)
const TUBE := Vector3(0.6, 1.62, 0.47)
const CROISSANTS := 5
const LINES: Array[String] = ["tube_1", "tube_2", "tube_3", "tube_4"]

## The soufflé inside, or empty: {"quality", "baked", "fallen"}.
var inside: Dictionary = {}
var is_open := false
var lower_open := false
var croissants := CROISSANTS

var _door: Node3D
var _lower: Node3D
var _door_handle: Interactable
var _lower_handle: Interactable
var _shelf_handle: Interactable
var _tray_handle: Interactable
var _lamp: OmniLight3D
var _drawn: Node3D
var _side: MeshInstance3D
var _hat: MeshInstance3D
var _needle: Node3D
var _buns: Array[Node3D] = []
var _voice: Voice
var _hum: AudioStreamPlayer3D
var _told := 0
var _line := 0
var _brown := -1.0


func _ready() -> void:
	remember()
	_door = _make_door(0.98, true)
	_door_handle = handle("", Vector3(1.12, 0.5, 0.1), Vector3(0, 0.24, 0.02), func(_player: Player) -> void: swing(not is_open), _door)
	_lower = _make_door(0.42, false)
	_lower_handle = handle("", Vector3(1.12, 0.42, 0.1), Vector3(0, 0.21, 0.02), func(_player: Player) -> void: swing_lower(not lower_open), _lower)
	_shelf_handle = handle("", Vector3(0.9, 0.34, 0.5), SHELF + Vector3(0, 0.15, 0), _use_shelf)
	_tray_handle = handle("", Vector3(0.9, 0.24, 0.5), LOWER + Vector3(0, 0.1, 0), _use_tray)
	await FloorManager.breathe(self)
	box(Vector3(0.8, 0.012, 0.4), LOWER + Vector3(0, 0.0, 0), "#3a3a3c r0.5 m0.6")
	for i: int in CROISSANTS:
		var bun := RestPastryTreats.draw(self, "croissant")
		bun.position = LOWER + Vector3(-0.28 + 0.14 * i, 0.008, 0.02 * (i % 2))
		bun.rotation.y = 1.4 + 0.15 * (i % 3)
		_buns.append(bun)
	_lamp = lamp(Vector3(-0.29, 1.36, 0.2), Color("ffb060"), 0.7, 1.3)
	ball(0.02, Vector3(-0.29, 1.4, 0.2), "#ffd08a r1 g2")
	# The dial that says how hot it is, and it always says the same.
	_needle = pivot(Vector3(0.6, 1.111, 0.482))
	box(Vector3(0.005, 0.066, 0.003), Vector3(0, 0.026, 0), "#1d1a18 r0.6", _needle)
	_needle.rotation.z = -0.6
	for i: int in 9:
		var way := -2.2 + 0.55 * i
		box(Vector3(0.003, 0.012, 0.002), Vector3(0.6 + sin(way) * 0.07, 1.111 + cos(way) * 0.07, 0.479), "#1d1a18 r0.6").rotation.z = -way
	words("HOT", 0.02, Vector3(0.6, 1.073, 0.481), Color("1f6468"), "deco")
	_make_tube()
	_hum = loop("loop_restaurant_pastry_oven", Vector3(-0.2, 0.9, 0.3), -20.0, 6.0)
	Blocks.light_from_probes(self)
	set_process(false)
	_show()
	restore({"inside": {"quality": 1.0, "baked": 45.0, "fallen": 0.0}, "lower": true}) # SAMPLE


func _make_door(y: float, glass: bool) -> Node3D:
	var made := pivot(Vector3(-0.29, y, 0.455))
	const CREAM := "#eadfc2 r0.25"
	const BRASS := "#b8924a r0.3 m0.85"
	var tall := 0.46 if glass else 0.42
	if glass:
		for edge: Array in [[Vector3(DOOR.x, 0.07, 0.03), Vector3(0, 0.035, 0)], [Vector3(DOOR.x, 0.07, 0.03), Vector3(0, tall - 0.035, 0)], [Vector3(0.1, tall, 0.03), Vector3(-0.51, tall / 2.0, 0)], [Vector3(0.1, tall, 0.03), Vector3(0.51, tall / 2.0, 0)]]:
			rounded(edge[0], 0.006, edge[1], CREAM, made)
		box(Vector3(0.93, tall - 0.13, 0.006), Vector3(0, tall / 2.0, 0), "#ffe3b8 r0.05 a0.14", made)
		for side: float in [-1.0, 1.0]: # Stems across the corners of the glass.
			tube(RestPastryWork.bent([Vector3(side * 0.46, 0.07, 0.016), Vector3(side * 0.43, 0.16, 0.016), Vector3(side * 0.44, 0.27, 0.016), Vector3(side * 0.38, 0.36, 0.016), Vector3(side * 0.24, 0.39, 0.016)]), 0.007, BRASS, made)
	else:
		rounded(Vector3(DOOR.x, tall, 0.03), 0.006, Vector3(0, tall / 2.0, 0), CREAM, made)
		tube(RestPastryWork.bent([Vector3(-0.42, 0.1, 0.016), Vector3(-0.2, 0.2, 0.016), Vector3(0, 0.12, 0.016), Vector3(0.2, 0.2, 0.016), Vector3(0.42, 0.1, 0.016)]), 0.007, BRASS, made)
	tube([Vector3(-0.32, tall - 0.035, 0.015), Vector3(-0.3, tall - 0.035, 0.05), Vector3(0.3, tall - 0.035, 0.05), Vector3(0.32, tall - 0.035, 0.015)], 0.011, BRASS, made)
	return made


func _make_tube() -> void:
	const BRASS := "#b8924a r0.3 m0.85"
	tube(RestPastryWork.bent([Vector3(0.86, 1.95, 0.4), Vector3(0.86, 1.8, 0.47), Vector3(0.82, 1.7, 0.5), Vector3(0.7, 1.64, 0.51), Vector3(0.64, 1.62, 0.52)]), 0.014, BRASS)
	var mouth := lathe([Vector2(0, 0), Vector2(0.016, 0), Vector2(0.02, 0.02), Vector2(0.045, 0.05), Vector2(0.048, 0.052), Vector2(0.036, 0.044), Vector2(0, 0.03)], TUBE + Vector3(0.02, 0, 0.05), BRASS)
	mouth.rotation = Vector3(PI / 2.0 - 0.3, -0.5, 0)
	handle("Listen at the speaking tube", Vector3(0.24, 0.2, 0.16), TUBE + Vector3(0.02, 0, 0.07), func(_player: Player) -> void:
		_voice.speak("restaurant_pastry/" + ("tube_hush" if is_baking() else LINES[_line % LINES.size()]))
		if not is_baking():
			_line += 1)
	_voice = Voice.add_to(self, TUBE + Vector3(0, 0, 0.08), -4.0)


func capture() -> Variant:
	return {"inside": inside, "open": is_open, "lower": lower_open, "croissants": croissants}


func restore(state: Variant) -> void:
	var was := state as Dictionary
	inside = (was.get("inside", {}) as Dictionary).duplicate(true)
	is_open = bool(was.get("open", false))
	lower_open = bool(was.get("lower", false))
	croissants = clampi(int(was.get("croissants", CROISSANTS)), 0, CROISSANTS)
	_told = 3
	_brown = -1.0
	_show(true)


func is_baking() -> bool:
	return not inside.is_empty()


## From 0 to 1: how far it has risen now.
func rise() -> float:
	if inside.is_empty():
		return 0.0
	return smoothstep(0.08, 0.95, float(inside.baked) / READY) * (1.0 - 0.75 * float(inside.fallen))


func brown() -> float:
	var baked := float(inside.get("baked", 0.0))
	return clampf(baked / READY * 0.5, 0.0, 0.5) + 0.5 * smoothstep(LATE * 0.85, RUINED, baked)


## What it is worth if it is taken out now.
func worth() -> float:
	var baked := float(inside.baked)
	var done := lerpf(0.5, 1.0, clampf(baked / READY * 2.0 - 0.9, 0.0, 1.0)) * lerpf(1.0, 0.55, smoothstep(LATE, RUINED, baked))
	return clampf(float(inside.quality) * done * (1.0 - 0.45 * float(inside.fallen)), 0.0, 1.0)


func swing(now: bool) -> void:
	is_open = now
	sound("restaurant_pastry_door", _door.position, -8.0, 1.0 if now else 0.85)
	if now and is_baking() and float(inside.baked) < READY * 0.85:
		Captions.say(self, "You opened the oven. There was a sign.")
	_show()


func swing_lower(now: bool) -> void:
	lower_open = now
	sound("restaurant_pastry_door", _lower.position, -8.0, 0.9 if now else 0.75)
	_show()


func _use_shelf(player: Player) -> void:
	var hands := Hands.of(player)
	if inside.is_empty():
		if hands.item == null or hands.item.id != &"souffle_raw":
			Captions.say(self, "Hot, and empty. It would like a soufflé.")
			return
		inside = hands.item.data.duplicate(true)
		hands.discard()
		_told = 0
		_brown = -1.0
		sound("hotel_china", SHELF, -10.0)
		swing(false) # Shut before it notices.
		_voice.speak("restaurant_pastry/hush")
		return
	var baked := float(inside.baked)
	if baked < READY * 0.45: # Not a soufflé yet. It can go back in.
		hands.take(RestPastrySouffle.raw(inside))
		Captions.say(self, "Still soup under there. Put it back, quickly.")
	else:
		hands.take(RestDish.held("souffle", worth(), {"rise": rise(), "brown": brown()}))
		_voice.speak("restaurant_pastry/" + ("high" if rise() > 0.7 and brown() < 0.8 else "low"))
	sound("hotel_china", SHELF, -10.0)
	inside = {}
	_show()


func _use_tray(player: Player) -> void:
	if croissants <= 0:
		croissants = CROISSANTS # Nobody saw who filled it.
		Captions.say(self, "Empty. No, it was not.")
	else:
		croissants -= 1
		Hands.of(player).take(RestPastryTreats.held("croissant"))
		sound("crunch", LOWER, -18.0)
	_show()


func _process(delta: float) -> void:
	if inside.is_empty():
		set_process(false)
		return
	inside["baked"] = minf(float(inside.baked) + delta * (0.4 if is_open else 1.0), RUINED)
	if is_open and float(inside.baked) < LATE:
		inside["fallen"] = minf(float(inside.fallen) + delta * 0.16, 0.85)
	elif not is_open:
		inside["fallen"] = maxf(float(inside.fallen) - delta * 0.006, 0.0)
	var baked := float(inside.baked)
	if _told < 1 and baked > READY * 0.4:
		_told = 1
		_whisper("It is up to the rim.")
	elif _told < 2 and baked > READY:
		_told = 2
		_voice.speak("restaurant_pastry/now")
	elif _told < 3 and baked > LATE * 1.15:
		_told = 3
		_voice.speak("restaurant_pastry/late")
	_show_baking()


## Only for somebody who is standing at the glass.
func _whisper(text: String) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player != null and player.global_position.distance_to(global_position) < 3.0:
		Captions.say(self, text)


func _show_baking() -> void:
	var now := snappedf(brown(), 1.0 / 16.0)
	if _drawn == null or now != _brown:
		_brown = now
		if _drawn != null:
			_drawn.queue_free()
		_drawn = RestPastrySouffleDish.draw_dish(self, rise(), now)
		_drawn.position = SHELF
		_side = _drawn.get_node(^"Top/Side") as MeshInstance3D
		_hat = _drawn.get_node(^"Top/Hat") as MeshInstance3D
	var tall := RestPastrySouffleDish.height(rise())
	_side.scale.y = tall
	_hat.position.y = tall
	# It trembles a little at the end, as they do.
	_hat.rotation.x = 0.03 * sin(float(inside.baked) * 9.0) * rise()


func _show(at_once := false) -> void:
	var baking := is_baking()
	set_process(baking)
	if not baking and _drawn != null:
		_drawn.queue_free()
		_drawn = null
	elif baking:
		_show_baking()
	_lamp.visible = baking or is_open
	RestPastryWork.play_while(_hum, baking)
	for i: int in _buns.size():
		_buns[i].visible = i < croissants
	_door_handle.prompt = ("Close the oven" if is_open else "Open the oven. The sign says not to" if baking and float(inside.baked) < READY else "Open the oven")
	_lower_handle.prompt = "Close the lower oven" if lower_open else "Open the lower oven"
	_shelf_handle.prompt = "Take the soufflé out" if baking else "Put the soufflé in"
	_tray_handle.prompt = "Take a warm croissant" if croissants > 0 else "Look on the tray"
	_shelf_handle.collision_layer = 2 if is_open else 0 # Not through the glass.
	_tray_handle.collision_layer = 2 if lower_open else 0
	for each: Array in [[_door, is_open], [_lower, lower_open]]:
		var turn := 1.45 if each[1] else 0.0
		if at_once:
			(each[0] as Node3D).rotation.x = turn
		else:
			create_tween().tween_property(each[0], "rotation:x", turn, 0.4).set_trans(Tween.TRANS_SINE)
