class_name CasinoPitBoss
extends Prop
## The pit boss's stand: the switchboard of the Quill System, a telephone, a slate with tonight's
## tally, and a drawer of spare dice and decks.
##
## The last switch has no label. It plays what Lena recorded and no game ever needed.

const DRAWER := Vector3(0.0, 0.93, 0.02)
const BOARD := Vector3(-0.02, 1.36, -0.262)
const EXTRAS := 5
const REPLIES: Dictionary[String, String] = {
	"owed": "\"You signed for a rack tonight. Nobody here is counting. The book is, but it is patient.\"",
	"fine": "\"The cage says you are good for it. The cage has always had a soft spot.\"",
	"quiet": "\"Quiet night, honey. Same as the last one.\"",
	"ivy": "A long breath at the other end. \"Her chair's in the corner. We dust it.\"",
}

var is_open := false

var _drawer: Node3D
var _inside: Array[Interactable] = []
var _loaded: Node3D
var _loaded_handle: Interactable
var _bats: Dictionary[String, Node3D] = {}
var _labels: Dictionary[String, Label3D] = {}
var _handset: Node3D
var _phone: PropStation
var _lena: CasinoPitHouse
var _slate: Label3D
var _next_extra := 0


func _ready() -> void:
	remember()
	_lena = CasinoPitHouse.at(self, BOARD + Vector3(0.34, 0.06, 0.02))
	_build_switches()
	_build_drawer()
	_build_phone()
	_slate = words("", 0.027, Vector3(0.0, 1.668, -0.232), Color("e9e4d4"), "hand")
	_slate.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_slate.visibility_range_end = 7.0
	FloorManager.when_complete(func() -> void:
		var house := Casino.of(self)
		if house != null:
			house.changed.connect(_show_tally)
			house.restored.connect(_show_settings)
			house.news.connect(_on_news)
		_show_settings()
		_show_tally())


func capture() -> Variant:
	return {"extra": _next_extra, "open": is_open}


func restore(state: Variant) -> void:
	_next_extra = int((state as Dictionary).get("extra", 0)) % EXTRAS
	_slide(bool((state as Dictionary).get("open", false)), true)


# The switchboard

func _build_switches() -> void:
	var made: Array[Array] = [
		["lena", "LENA", "Switch Lena's calls", -0.36, func() -> void:
			CasinoPitHouse.book(self)["lena"] = not CasinoPitHouse.talks(self)
			_lena.call_out(["dice_out"] as Array[String], "Lena calls every game." if CasinoPitHouse.talks(self) else "The grilles go quiet. The games go on.", 3.5)],
		["pace", "PACE", "Change the pace of the deal", -0.18, func() -> void:
			CasinoPitHouse.book(self)["pace"] = (CasinoPitHouse.pace(self) + 1) % 3
			Captions.say(self, "%s play." % CasinoPitHouse.PACE_NAMES[CasinoPitHouse.pace(self)], 2.5)],
		["signs", "SIGNS", "Switch the signs", 0.0, func() -> void:
			CasinoPitHouse.book(self)["signs"] = not bool(CasinoPitHouse.book(self).get("signs", true))],
		["last", "", "Turn the last switch", 0.18, play_extra],
	]
	for one: Array in made:
		var id: String = one[0]
		var at := BOARD + Vector3(one[3], -0.02, 0.012)
		cylinder(0.024, 0.008, at, "chrome").rotation.x = PI / 2.0
		var bat := pivot(at)
		tube([Vector3.ZERO, Vector3(0, 0.012, 0.05)], 0.0055, "chrome", bat)
		ball(0.0095, Vector3(0, 0.012, 0.052), "chrome", bat)
		_bats[id] = bat
		words(one[1], 0.026, at + Vector3(0, 0.075, 0.003), Color("2a1f18"), "sign")
		_labels[id] = words("", 0.024, at + Vector3(0, -0.052, 0.003), Color("7a2a22"), "sign_light")
		var action: Callable = one[4]
		handle(one[2], Vector3(0.15, 0.2, 0.08), at + Vector3(0, 0, 0.04), func(_player: Player) -> void:
			sound("casino_pit_toggle", at, -8.0)
			action.call()
			_show_settings())


## What she recorded that no game ever needed, one line at a time.
func play_extra() -> void:
	_next_extra = _next_extra % EXTRAS + 1
	_lena.insist("extra_%d" % _next_extra)
	Casino.book(self, "pit")["extras"] = maxi(int(Casino.book(self, "pit").get("extras", 0)), _next_extra)
	var bat := _bats["last"]
	var flick := create_tween()
	flick.tween_property(bat, "rotation:x", 0.5, 0.06)
	flick.tween_interval(0.5)
	flick.tween_property(bat, "rotation:x", -0.5, 0.1)


func _show_settings() -> void:
	var lit := bool(CasinoPitHouse.book(self).get("signs", true))
	_labels["lena"].text = "ON" if CasinoPitHouse.talks(self) else "OFF"
	_labels["pace"].text = CasinoPitHouse.PACE_NAMES[CasinoPitHouse.pace(self)].to_upper()
	_labels["signs"].text = "ON" if lit else "OFF"
	_bats["lena"].rotation.x = -0.5 if CasinoPitHouse.talks(self) else 0.5
	_bats["signs"].rotation.x = -0.5 if lit else 0.5
	_bats["pace"].rotation.x = [0.5, 0.0, -0.5][CasinoPitHouse.pace(self)]
	_bats["last"].rotation.x = -0.5
	for other: Node in get_parent().get_children():
		if other is CasinoSign and String(other.name).begins_with("PitSign"):
			(other as CasinoSign).shine(lit)


func _show_tally() -> void:
	_slate.text = "Tonight     party of 1\nHands  %d     won  %d\nRolls  %d     points made  %d\nSpins  %d     the house, still here" % [
			CasinoPitHouse.tally(self, "hands"), CasinoPitHouse.tally(self, "hands_won"), CasinoPitHouse.tally(self, "rolls"),
			CasinoPitHouse.tally(self, "passes"), CasinoPitHouse.tally(self, "spins")]


## The comet is back: every sign in the pit chases for a while.
func _on_news(what: StringName, _about: Dictionary) -> void:
	if what != &"comet":
		return
	sound("casino_pit_bell", Vector3(0, 1.3, 0), 0.0)
	_lena.insist("comet")
	for other: Node in get_parent().get_children():
		if other is CasinoSign and String(other.name).begins_with("PitSign"):
			for row: CasinoBulbs in other.find_children("*", "CasinoBulbs", true, false):
				row.chase(9.0)


# The drawer

func _build_drawer() -> void:
	_drawer = pivot(DRAWER)
	box(Vector3(0.74, 0.115, 0.018), Vector3(0, 0, 0.245), "walnut", _drawer)
	box(Vector3(0.7, 0.008, 0.46), Vector3(0, -0.05, 0.0), "#7a1f2a r0.95", _drawer)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.01, 0.08, 0.46), Vector3(side * 0.35, -0.012, 0), "walnut", _drawer)
	rounded(Vector3(0.13, 0.016, 0.02), 0.006, Vector3(0, 0, 0.264), "pent_brass", _drawer)
	handle("Open the drawer", Vector3(0.74, 0.115, 0.06), Vector3(0, 0, 0.255), func(_player: Player) -> void: _slide(not is_open), _drawer).name = "DrawerPull"
	var spots: Dictionary[String, float] = {"red": -0.26, "turquoise": -0.13, CasinoPitDice.LOADED: 0.01}
	for kind: String in spots:
		var home := pivot(Vector3(spots[kind], -0.046, 0.07), _drawer)
		for i: int in 2:
			var die := part(CasinoPitDice.mesh(kind), Vector3(-0.017 + i * 0.036, CasinoPitDice.SIZE / 2.0, 0.006 * i), home)
			die.basis = Basis(Vector3.UP, 0.3 + i) * CasinoPitDice.showing(6 - i)
		var take := handle("Take the %s" % String(CasinoPitDice.KINDS[kind][0]).get_slice(",", 0).to_lower(), Vector3(0.11, 0.07, 0.18), Vector3(0, 0.03, 0), func(player: Player) -> void:
			sound("casino_pit_dice_clack", DRAWER, -8.0)
			Hands.of(player).take(CasinoPitDice.pair(kind))
			_fill(), home)
		_inside.append(take)
		if kind == CasinoPitDice.LOADED:
			_loaded = home
			_loaded_handle = take
	for i: int in 2:
		var pack := box(Vector3(0.074, 0.036, 0.103), Vector3(0.14 + i * 0.12, -0.028, 0.08), ["#8e2630 r0.5", "#1a6a6b r0.5"][i], _drawer)
		words("DESERT\nCOMET", 0.013, Vector3(0, 0.0185, 0), Color("ecdcb6"), "sign", pack).rotation.x = -PI / 2.0
		_inside.append(handle("Take a deck of cards", Vector3(0.1, 0.07, 0.16), Vector3(0, 0.02, 0), func(player: Player) -> void:
			sound("hotel_cards", DRAWER, -8.0)
			Hands.of(player).take(deck_of_cards()), pack))
	_slide(false, true)


func _slide(now: bool, instant := false) -> void:
	is_open = now
	var to := DRAWER.z + (0.34 if now else 0.0)
	(_drawer.get_node(^"DrawerPull") as Interactable).prompt = "Close the drawer" if now else "Open the drawer"
	for thing: Interactable in _inside:
		thing.collision_layer = Interactable.LAYER if now else 0
	_fill()
	if instant:
		_drawer.position.z = to
		return
	sound("drawer_open" if now else "drawer_close", DRAWER, -8.0)
	create_tween().tween_property(_drawer, "position:z", to, 0.35).set_trans(Tween.TRANS_SINE)


## The house owns one loaded pair, and it can only be in one place.
func _fill() -> void:
	var here := not Hands.has(self, "casino_pit_dice:" + CasinoPitDice.LOADED) and String(CasinoPitHouse.book(self).get("dice", "red")) != CasinoPitDice.LOADED if is_inside_tree() else true
	_loaded.visible = here
	_loaded_handle.collision_layer = Interactable.LAYER if here and is_open else 0


static func deck_of_cards() -> Held:
	var held := Held.new(&"casino_pit_deck", "Deck of cards", Vector3(0.074, 0.036, 0.103))
	held.verb = "Cut the deck"
	held.pose = Transform3D(Basis.from_euler(Vector3(0.5, 0.25, 0)), Vector3(0.17, -0.22, -0.45))
	var block := MeshInstance3D.new()
	block.mesh = Blocks.box_mesh(Vector3(0.073, 0.034, 0.102), "#efe6d0 r0.6")
	block.position.y = 0.017
	held.add_child(block)
	var top := HotelPlayingCard.make(0)
	top.position.y = 0.0352
	held.add_child(top)
	held.on_use = func(player: Player) -> void:
		var code := randi() % 52
		for old: Node in held.get_children():
			if old is HotelPlayingCard:
				old.queue_free()
		var cut := HotelPlayingCard.make(code, true)
		cut.position.y = 0.0352
		held.add_child(cut)
		Sounds.play(player, "hotel_cards", Vector3(0, 1.3, 0), -10.0)
		Captions.say(player, "The %s." % HotelPlayingCard.title(code), 2.5)
	return held


# The telephone

func _build_phone() -> void:
	var base := Vector3(0.36, 1.085, -0.02)
	rounded(Vector3(0.17, 0.055, 0.19), 0.02, base + Vector3(0, 0.028, 0), "#1c1a1c r0.25")
	cylinder(0.046, 0.012, base + Vector3(0, 0.062, 0.03), "#ddceb0 r0.35")
	cylinder(0.018, 0.014, base + Vector3(0, 0.066, 0.03), "chrome")
	_handset = pivot(base + Vector3(0, 0.082, -0.05))
	tube([Vector3(-0.09, 0, 0), Vector3(-0.05, 0.016, 0), Vector3(0.05, 0.016, 0), Vector3(0.09, 0, 0)], 0.012, "#1c1a1c r0.25", _handset)
	for side: float in [-1.0, 1.0]:
		ball(0.024, Vector3(side * 0.09, -0.004, 0), "#1c1a1c r0.25", _handset)
	_phone = station("Pick up the telephone", "", Vector3(0.2, 0.14, 0.22), base + Vector3(0, 0.06, 0), Vector3(0.2, 1.6, 0.62), Vector3(0.26, 1.12, -0.1))
	_phone.name = "Phone"
	_phone.began.connect(func() -> void:
		sound("phone_lift", base, -4.0)
		create_tween().tween_property(_handset, "position", base + Vector3(-0.1, 0.36, 0.3), 0.3)
		Captions.offer(self, _questions())
		_lena.call_out([] as Array[String], "\"Pit.\" It is Lena's voice, a little farther away.", 4.0))
	_phone.finished.connect(func() -> void:
		sound("phone_hang", base, -4.0)
		create_tween().tween_property(_handset, "position", base + Vector3(0, 0.082, -0.05), 0.25)
		Captions.offer(self, []))
	_phone.pressed.connect(func(event: InputEvent) -> void: ask(Captions.picked(event)))


func _questions() -> Array[String]:
	return ["Ask the cage for chips", "Ask how the pit is doing", "Ask about Ivy", "Hang up"]


func ask(question: int) -> void:
	match question:
		0:
			if Casino.chips(self) < 50:
				var purse := Casino.book(self, "purse")
				purse["markers"] = int(purse.get("markers", 0)) + 1
				Casino.pay(self, 100)
				sound("hotel_chips", Vector3(0.1, 1.1, 0), -4.0)
				Captions.say(self, "\"Signed for.\" A rack of 100 is waiting beside the telephone.", 4.5)
			else:
				Captions.say(self, REPLIES["owed" if int(Casino.book(self, "purse").get("markers", 0)) > 0 else "fine"], 5.0)
		1:
			var hands := CasinoPitHouse.tally(self, "hands")
			Captions.say(self, REPLIES.quiet if hands == 0 else "\"You have won %d hands of %d, and thrown the dice %d times. I have seen worse. I have seen better, once.\"" % [
					CasinoPitHouse.tally(self, "hands_won"), hands, CasinoPitHouse.tally(self, "rolls")], 6.0)
		2:
			Captions.say(self, REPLIES.ivy, 5.5)
		3:
			_phone.leave()
