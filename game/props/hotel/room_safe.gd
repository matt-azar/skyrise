class_name HotelRoomSafe
extends Prop
## A small wall safe with four number wheels. While it stands open, whatever the
## wheels show becomes its number. It can hold one thing the player carries.

const WHEELS := 4

## Four digits it was locked with, or empty if it was left unlocked.
@export var code := ""
## A page left inside: "hotel_rooms/guide".
@export var paper := ""

var open := false
var shown: Array[int] = [0, 0, 0, 0]

var _hinge: Node3D
var _station: PropStation
var _door: Interactable
var _shelf: Interactable
var _digits: Array[Label3D] = []
var _mark: MeshInstance3D
var _picked := 0
var _kept: Held


func _ready() -> void:
	remember()
	_hinge = pivot(Vector3(-0.15, 0, 0.1))
	part(HotelParts.shared("safe_door", func() -> Array:
		var parts: Array = [HotelParts.box(0.3, 0.22, 0.02, 0.15, -0.11, 0, "#5d6f62 r0.4 m0.3", 0.005),
				HotelParts.box(0.13, 0.045, 0.006, 0.115, 0.0, 0.012, "#17120b r0.5", 0.002),
				HotelParts.box(0.27, 0.003, 0.003, 0.15, 0.085, 0.01, "hotel_gold"), HotelParts.box(0.27, 0.003, 0.003, 0.15, -0.09, 0.01, "hotel_gold")]
		parts.append(HotelParts.turned(HotelParts.cylinder(0.05, 0.012, 0.23, 0.01, 0.018, "hotel_gold"), Vector3(90, 0, 0)))
		parts.append(HotelParts.box(0.012, 0.075, 0.012, 0.23, -0.022, 0.03, "hotel_gold", 0.005))
		return parts), Vector3.ZERO, _hinge)
	for i: int in WHEELS:
		_digits.append(words("0", 0.028, Vector3(_wheel(i), 0.0225, 0.0156), Color("f6e6bd"), "deco", _hinge))
	_mark = part(HotelParts.shared("safe_mark", func() -> Array:
		return [HotelParts.box(0.02, 0.003, 0.002, 0, 0, 0, "#ffdc90 g1.5")]), Vector3(_wheel(0), -0.006, 0.014), _hinge)
	_station = station("Try the safe", "[W] [S]  Turn     [A] [D]  Next wheel     [E]  Try the handle", Vector3(0.32, 0.24, 0.05), Vector3(0, 0, 0.115),
			Vector3(0, 0.03, 0.46), Vector3(0, 0, 0.1))
	_station.set_process(false)
	_station.pressed.connect(_on_pressed)
	_station.finished.connect(func() -> void: _mark.hide())
	_station.began.connect(func() -> void: _mark.show())
	_mark.hide()
	_door = handle("Lock the safe", Vector3(0.3, 0.22, 0.05), Vector3(0.15, 0, 0), func(_player: Player) -> void: _lock(), _hinge)
	_shelf = handle("", Vector3(0.26, 0.18, 0.05), Vector3(0, 0, 0.07), _on_shelf)
	_show(true)


func _wheel(i: int) -> float:
	return 0.068 + i * 0.031


func capture() -> Variant:
	return [open, code, shown]


func restore(saved: Variant) -> void:
	open = bool((saved as Array)[0])
	code = String((saved as Array)[1])
	for i: int in WHEELS:
		shown[i] = int(((saved as Array)[2] as Array)[i])
	_show(true)


func _on_pressed(event: InputEvent) -> void:
	var digit := -1
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		var key := (event as InputEventKey).physical_keycode
		digit = key - KEY_0 if key >= KEY_0 and key <= KEY_9 else key - KEY_KP_0 if key >= KEY_KP_0 and key <= KEY_KP_9 else -1
	if digit >= 0:
		_turn(digit)
		_pick(_picked + 1)
	elif event.is_action_pressed(&"right"):
		_pick(_picked + 1)
	elif event.is_action_pressed(&"left"):
		_pick(_picked - 1)
	elif event.is_action_pressed(&"forward"):
		_turn(shown[_picked] + 1)
	elif event.is_action_pressed(&"back"):
		_turn(shown[_picked] - 1)
	elif event.is_action_pressed(&"interact"):
		_try()


func _pick(which: int) -> void:
	_picked = wrapi(which, 0, WHEELS)
	_mark.position.x = _wheel(_picked)


func _turn(to: int) -> void:
	shown[_picked] = wrapi(to, 0, 10)
	sound("hotel_safe_tick", Vector3(0, 0, 0.12), -10.0, 1.0 + _picked * 0.04)
	_show_digits()


func _try() -> void:
	if code.is_empty() or code == "%d%d%d%d" % shown:
		open = true
		_station.leave()
		_show()
	else:
		sound("click", Vector3(0, 0, 0.12), -4.0, 0.5)
		Captions.say(self, "It does not move.")


func _lock() -> void:
	open = false
	code = "%d%d%d%d" % shown
	Captions.say(self, "Locked with %s." % code)
	_show()


func _on_shelf(player: Player) -> void:
	var hands := Hands.of(player)
	if _kept != null and hands.item == null:
		_kept.get_parent().remove_child(_kept)
		hands.take(_kept)
		_kept = null
	elif _kept == null and hands.item != null:
		_kept = hands.give()
		add_child(_kept)
		_kept.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * minf(1.0, 0.2 / _kept.size[_kept.size.max_axis_index()])), Vector3(0, -0.09, 0.06))
		sound("click", Vector3(0, 0, 0.1), -12.0, 0.6)
	elif not paper.is_empty() and _kept == null:
		HotelParts.read(self, player, paper, Vector3(0, -0.085, 0.06))
	elif _kept != null:
		Captions.say(self, "There is only room for one thing.")
	else:
		Captions.say(self, "Empty. It is warm inside.")


func _show(instant := false) -> void:
	_show_digits()
	HotelParts.allow(_station, not open)
	HotelParts.allow(_door, open)
	HotelParts.allow(_shelf, open)
	_shelf.prompt = "Use the safe"
	if _kept != null:
		_kept.visible = open
	var angle := deg_to_rad(-115.0) if open else 0.0
	if instant:
		_hinge.rotation.y = angle
		return
	sound("hotel_safe_door", Vector3(0, 0, 0.12), -8.0, 1.1 if open else 0.9)
	create_tween().tween_property(_hinge, "rotation:y", angle, 0.6).set_trans(Tween.TRANS_SINE)


func _show_digits() -> void:
	for i: int in WHEELS:
		_digits[i].text = str(shown[i])
