class_name CasinoBackWindow
extends Prop
## One of the cage's three windows. "cash" turns chips into Comet dollars and back,
## "marker" lends two hundred chips against a signature, and "bell" calls Ferris Toll,
## who only ever answers on tape. +Z faces the customer.

const TRAY := Vector3(0, 1.0885, 0.12)
const UNDER := Vector3(0, 1.0885, -0.26)
const SUMS: Array[int] = [5, 25, 100]
const MOST_MARKERS := 5
const LINES := 6

@export var job := "cash"

var _station: PropStation
var _money: Node3D
var _in_tray := 0 # What lies there: 5 in coin, or a note of 25 or 100.
var _take: Interactable
var _voice: Voice
var _rung := 0
var _busy := false


func _ready() -> void:
	var sign_: String = {"cash": "CHIPS CASHED", "marker": "MARKERS", "bell": "INQUIRIES"}[job]
	var art := BowlingAssembly.new()
	art.rounded(Vector3(0.92, 0.17, 0.02), 0.008, Vector3(0, 2.44, 0.02), "#d9a441 r0.35 m0.6")
	art.rounded(Vector3(0.89, 0.14, 0.02), 0.006, Vector3(0, 2.44, 0.024), "#12595c r0.5")
	art.text(sign_, 0.09, Vector3(0, 2.44, 0.035), "#ecdcb6 r0.6", "sign")
	art.cylinder(0.062, 0.02, Vector3(0.5, 1.62, 0.02), "#d9a441 r0.35 m0.6", Vector3(90, 0, 0)) # The speaking grille
	for i: int in 5:
		art.box(Vector3(0.084 - absf(i - 2.0) * 0.012, 0.006, 0.004), Vector3(0.5, 1.592 + i * 0.014, 0.031), "#17130f r0.6")
	part(art.build(), Vector3.ZERO)
	_money = pivot(UNDER)
	_money.hide()
	if job == "bell":
		_voice = Voice.add_to(self, Vector3(0.5, 1.62, 0.1), -2.0)
		lathe([Vector2(0.045, 0), Vector2(0.046, 0.008), Vector2(0.041, 0.012), Vector2(0.036, 0.03), Vector2(0.014, 0.042), Vector2(0.006, 0.044), Vector2(0.006, 0.053), Vector2(0, 0.054)], TRAY + Vector3(0, 0, 0.02), "pent_brass")
		handle("Ring for the cashier", Vector3(0.2, 0.16, 0.2), TRAY + Vector3(0, 0.06, 0.02), _ring)
		remember()
		return
	if job == "marker": # A pad, and a pen on a chain
		part(CasinoBackPaper.picture("money", 1, 4, 2, Vector2(0.235, 0.1)), TRAY + Vector3(0, 0.004, 0)).rotation = Vector3(-PI / 2.0, 0.05, 0)
		part(Blocks.box_mesh(Vector3(0.24, 0.006, 0.105), "#e9e0c8 r0.8"), TRAY).rotation.y = 0.05
		tube([TRAY + Vector3(0.15, 0.008, 0.05), TRAY + Vector3(0.2, 0.012, -0.06)], 0.005, "#17130f r0.3")
		tube([TRAY + Vector3(0.2, 0.01, -0.06), TRAY + Vector3(0.26, 0.004, -0.03), TRAY + Vector3(0.3, 0.004, -0.12)], 0.0015, "pent_brass")
	_station = station("Cash some chips" if job == "cash" else "Sign a marker", "", Vector3(0.7, 0.36, 0.3), Vector3(0, 1.42, 0.1), Vector3(0, 1.62, 0.66), TRAY + Vector3(0, 0.08, -0.02))
	_station.field_of_view = 62.0
	_station.began.connect(_begin)
	_station.finished.connect(func() -> void:
		Captions.offer(self, [])
		_let_take())
	_station.pressed.connect(func(event: InputEvent) -> void: choose(Captions.picked(event)))
	_take = handle("Take the money", Vector3(0.3, 0.05, 0.16), TRAY + Vector3(0, 0.03, 0.09), _take_money)
	CasinoBackPaper.allow(_take, false)
	remember()


func capture() -> Variant:
	return {"rung": _rung, "tray": _in_tray}


func restore(state: Variant) -> void:
	_rung = int(state.get("rung", 0))
	_lay(int(state.get("tray", 0)))
	_money.position = TRAY
	if job == "cash":
		_let_take()


## What may be done at this window now, as pairs of words and an action.
func choices() -> Array[Array]:
	var able: Array[Array] = []
	var chips := Casino.chips(self)
	if job == "cash":
		for sum: int in SUMS:
			if chips >= sum:
				able.append(["Cash %d chips" % sum, cash.bind(sum)])
		if _dollars() > 0:
			able.append(["Turn $%d back into chips" % _dollars(), buy_back])
	else:
		able.append(["Sign for 200 chips", sign_for])
		if _markers() > 0 and chips >= Casino.START:
			able.append(["Pay one back", pay_one])
	return able


func choose(number: int) -> void:
	var able := choices()
	if not _busy and number >= 0 and number < able.size():
		(able[number][1] as Callable).call()


func cash(sum: int) -> void:
	if Casino.chips(self) < sum:
		return
	Casino.pay(self, -sum)
	var book := Casino.book(self, "back")
	book["dollars"] = _dollars() + sum
	sound("hotel_chips", TRAY, -8.0)
	await _slide(sum, true)
	Captions.say(self, {5: "Five Comet dollars, in coin. They ring true, whatever that proves.", 25: "Twenty-five, in green. It smells of new ink.", 100: "One hundred. The engraver was clearly enjoying himself."}[sum], 4.0)
	_begin()


func buy_back() -> void:
	var sum := _dollars()
	if sum <= 0:
		return
	Casino.book(self, "back")["dollars"] = 0
	Casino.pay(self, sum)
	sound("hotel_chips", TRAY, -6.0)
	Captions.say(self, "%d in chips. Nobody asks why you changed your mind." % sum, 4.0)
	if _in_tray > 0:
		await _slide(_in_tray, false)
	_begin()


func sign_for() -> void:
	if _markers() >= MOST_MARKERS:
		sound("casino_back_wrong", TRAY, -12.0)
		Captions.say(self, "Five markers out. \"See me first,\" says the pad, in Toll's hand.", 5.0)
		return
	(Casino.book(self, "purse") as Dictionary)["markers"] = _markers() + 1
	Casino.pay(self, Casino.START)
	sound("casino_back_paper", TRAY, -6.0)
	await _slide(-1, false)
	sound("casino_back_stamp", UNDER, -4.0)
	sound("hotel_chips", TRAY, -8.0)
	Captions.say(self, "Two hundred chips. The house is in no hurry.", 4.0)
	_begin()


func pay_one() -> void:
	if _markers() <= 0 or Casino.chips(self) < Casino.START:
		return
	(Casino.book(self, "purse") as Dictionary)["markers"] = _markers() - 1
	Casino.pay(self, -Casino.START)
	sound("hotel_chips", TRAY, -8.0)
	await _slide(-1, true)
	sound("casino_back_stamp", TRAY, -4.0)
	Captions.say(self, "Stamped PAID. He'll be almost sorry." if _markers() == 0 else "Stamped PAID. %d still out." % _markers(), 4.0)
	await get_tree().create_timer(0.8, false).timeout
	_lay(0)
	_begin()


func _begin() -> void:
	if _take != null:
		CasinoBackPaper.allow(_take, false)
	if not _station.in_use():
		_let_take()
		return
	Captions.offer(self, choices().map(func(one: Array) -> String: return one[0]))
	var also := "   You hold $%d." % _dollars() if job == "cash" else "   Markers out: %d." % _markers()
	_station.say_hint("You have %d chips.%s      [Esc]  Step away" % [Casino.chips(self), also])


func _dollars() -> int:
	return int(Casino.book(self, "back").get("dollars", 0))


func _markers() -> int:
	return int(Casino.book(self, "purse").get("markers", 0))


## Puts money in the tray's place: 5 in coin, a note, or -1 for a marker. 0 clears it.
func _lay(what: int) -> void:
	for old: Node in _money.get_children():
		old.queue_free()
	_in_tray = maxi(what, 0)
	_money.visible = what != 0
	if what == 5:
		for i: int in 5:
			var coin := cylinder(0.019, 0.003, Vector3(-0.07 + i * 0.033, 0.002 + (i % 2) * 0.003, 0.01 * sin(i * 2.4)), "#d4d6d8 r0.25 m0.95", _money)
			coin.rotation.x = 0.06 * (i % 2)
	elif what != 0:
		var note := part(CasinoBackPaper.picture("money", 1, 4, {25: 0, 100: 1, -1: 2}[what], Vector2(0.235, 0.1)), Vector3(0, 0.008, 0), _money)
		note.rotation = Vector3(-PI / 2.0, -0.04, 0)


## Slides something out to the customer, or in under the bars.
func _slide(what: int, out: bool) -> void:
	_busy = true
	_lay(what)
	_money.position = UNDER if out else TRAY
	if what > 0:
		sound("casino_back_coins" if what == 5 else "casino_back_paper", TRAY, -8.0)
	var tween := create_tween()
	tween.tween_property(_money, "position", TRAY if out else UNDER, 0.55).set_trans(Tween.TRANS_SINE)
	await tween.finished
	if not out:
		_lay(0)
	_busy = false


func _let_take() -> void:
	CasinoBackPaper.allow(_take, job == "cash" and _in_tray > 0)
	_take.prompt = "Take the coins" if _in_tray == 5 else "Take the note"


func _take_money(player: Player) -> void:
	Hands.of(player).take(money(_in_tray))
	sound("casino_back_coin" if _in_tray == 5 else "casino_back_paper", TRAY, -10.0)
	_lay(0)
	_let_take()


## The same money in the hand.
func money(sum: int) -> Held:
	var held := Held.new(&"comet_dollars", "Comet dollars" if sum == 5 else "Note for %d" % sum, Vector3(0.235, 0.02, 0.1))
	if sum == 5:
		var pile := MeshInstance3D.new()
		var art := BowlingAssembly.new()
		for i: int in 5:
			art.cylinder(0.019, 0.003, Vector3(-0.03 + i * 0.015, 0.002 + i * 0.0032, 0), "#d4d6d8 r0.25 m0.95", Vector3(0, 0, 4))
		pile.mesh = art.build()
		held.add_child(pile)
		held.verb = "Ring one"
		held.on_use = func(_player: Player) -> void:
			Sounds.play(held, "casino_back_coin", Vector3.ZERO, -4.0, randf_range(0.95, 1.05))
			Captions.say(held, "A comet on one side. On the other, the same comet, going the other way.", 5.0)
	else:
		var note := MeshInstance3D.new()
		note.mesh = CasinoBackPaper.picture("money", 1, 4, 0 if sum == 25 else 1, Vector2(0.235, 0.1))
		note.rotation.x = -PI / 2.0
		note.position.y = 0.004
		held.add_child(note)
		held.verb = "Hold it to the light"
		held.on_use = func(_player: Player) -> void:
			Sounds.play(held, "casino_back_paper", Vector3.ZERO, -12.0)
			Captions.say(held, "There is a watermark: a chair, with nobody in it.", 5.0)
	held.pose = Transform3D(Basis(Vector3.RIGHT, 0.95), Vector3(0.12, -0.17, -0.42))
	return held


func _ring(_player: Player) -> void:
	sound("casino_back_bell", TRAY, -4.0)
	var next := _rung % LINES + 1
	_rung += 1
	await get_tree().create_timer(0.9, false).timeout
	if is_inside_tree():
		_voice.speak("casino_back/bell_%d" % next)
