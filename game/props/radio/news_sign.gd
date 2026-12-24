extends Prop
## DAYS SINCE DEAD AIR, on three flip cards. It can be flipped by hand, and it
## goes back to zero by itself when the transmitter is switched off.

var days := 211

var _cards: Array[Node3D] = []
var _digits: Array[Label3D] = []


func _ready() -> void:
	remember()
	words("DAYS SINCE", 0.055, Vector3(0, 0.225, 0.028), Color("f0dca8"), "round")
	words("DEAD AIR", 0.075, Vector3(0, -0.205, 0.028), Color("f0dca8"), "round")
	for i: int in 3:
		var card := pivot(Vector3((i - 1) * 0.17, 0.155, 0.045))
		rounded(Vector3(0.15, 0.24, 0.006), 0.003, Vector3(0, -0.125, 0), "#e8dcc0 r0.6", card)
		_digits.append(words("0", 0.21, Vector3(0, -0.125, 0.005), Color("2a2420"), "bold", card))
		_cards.append(card)
	handle("Flip to the next day", Vector3(0.6, 0.6, 0.1), Vector3(0, 0, 0.05), func(_player: Player) -> void: show_days(days + 1))
	_write()
	var air := RadioAir.on(self)
	if air == null: # It may join the floor after this.
		await FloorManager.completed(self)
		air = RadioAir.on(self)
	if air != null:
		air.carrier_changed.connect(func(on: bool) -> void:
			if not on and days != 0:
				show_days(0))


func show_days(new_days: int) -> void:
	var was := days
	days = posmod(new_days, 1000)
	for i: int in 3:
		if _digit(was, i) == _digit(days, i):
			continue
		var tween := create_tween()
		tween.tween_property(_cards[i], "rotation:x", -PI / 2.0, 0.13).set_delay((2 - i) * 0.1).set_trans(Tween.TRANS_SINE)
		tween.tween_callback(func() -> void:
			_write()
			sound("radio_flip", _cards[i].position, -8.0))
		tween.tween_property(_cards[i], "rotation:x", 0.0, 0.22).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func capture() -> Variant:
	return days


func restore(state: Variant) -> void:
	days = int(state)
	_write()


func _digit(number: int, place: int) -> String:
	return ("%03d" % number)[place]


func _write() -> void:
	for i: int in 3:
		_digits[i].text = _digit(days, i)
