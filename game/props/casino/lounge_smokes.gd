extends Prop
## The cigarette machine. Everything in it is candy, and has been since the start: Gus Marlowe
## would not have smoke between him and the ceiling. One chip a pull.

const BRANDS: Array[Array] = [
	["Orbits", "#1b2340", "Peppermint. \"Twenty round trips.\""], ["Red Fins", "#b8352b", "Cinnamon, with a red tip."],
	["Dry Lakes", "#d9a441", "Chalk, mostly. An acquired taste."], ["Lady Luck", "#2fa39b", "Rose water. Your aunt smoked these."],
	["Marlowe 61", "#ecdcb6", "Vanilla, and one licorice for bad news."], ["Last Call", "#3a1730", "Dark chocolate. The pack is always half gone."]]

var pulls := 0

var _knobs: Array[Node3D] = []
var _tray: Node3D
var _waiting := -1
var _busy := false


func _ready() -> void:
	remember()
	words("CIGARETTES", 0.12, Vector3(0, 1.62, 0.197), Color("7c1e26"), "sign")
	words("CANDY, EVERY ONE", 0.045, Vector3(0, 1.5, 0.197), Color("7c1e26"), "sign_light")
	for i: int in BRANDS.size():
		var x := -0.325 + i * 0.13
		pack(pivot(Vector3(x, 1.2, 0.2)), i, 1.4)
		var knob := pivot(Vector3(x, 0.93, 0.205))
		var stem := cylinder(0.009, 0.05, Vector3(0, 0, 0.02), "chrome", knob)
		stem.rotation.x = PI / 2.0
		ball(0.024, Vector3(0, 0, 0.05), String(BRANDS[i][1]) + " r0.25", knob)
		_knobs.append(knob)
		handle("Pull for %s: one chip" % BRANDS[i][0], Vector3(0.115, 0.42, 0.1), Vector3(x, 1.06, 0.23), func(_player: Player) -> void: pull(i))
	_tray = pivot(Vector3(0, 0.5, 0.2))
	handle("Take the pack", Vector3(0.6, 0.16, 0.16), Vector3(0, 0.55, 0.22), func(player: Player) -> void:
		if _waiting < 0:
			Captions.say(self, "The tray is empty. Pull a knob.")
			return
		var which := _waiting
		_waiting = -1
		_show()
		give(player, which))


func capture() -> Variant:
	return {"pulls": pulls, "waiting": _waiting}


func restore(state: Variant) -> void:
	pulls = int(state.get("pulls", 0))
	_waiting = int(state.get("waiting", -1))
	_show()


func pull(i: int) -> void:
	if _busy:
		return
	if _waiting >= 0:
		Captions.say(self, "There is a pack in the tray.")
		return
	if Casino.chips(self) < 1:
		Captions.say(self, "It wants a chip.")
		return
	Casino.pay(self, -1)
	pulls += 1
	_busy = true
	sound("casino_lounge_knob", Vector3(0, 0.8, 0.2), -2.0)
	var tween := create_tween()
	tween.tween_property(_knobs[i], "position:z", 0.29, 0.28)
	tween.tween_property(_knobs[i], "position:z", 0.205, 0.2)
	tween.tween_interval(0.2)
	tween.tween_callback(func() -> void:
		_busy = false
		_waiting = i
		_show())


func _show() -> void:
	for old: Node in _tray.get_children():
		old.queue_free()
	if _waiting >= 0:
		var lying := pivot(Vector3(0.05, 0.012, 0.03), _tray)
		lying.rotation = Vector3(-PI / 2.0, 0, 0.4)
		pack(lying, _waiting)


## A pack standing on its end, its front to +Z.
static func pack(to: Node3D, i: int, scale_by := 1.0) -> void:
	var body := Node3D.new()
	body.scale = Vector3.ONE * scale_by
	to.add_child(body)
	HotelFood.box(body, Vector3(0.056, 0.086, 0.022), Vector3(0, 0.043, 0), String(BRANDS[i][1]) + " r0.5")
	HotelFood.box(body, Vector3(0.0565, 0.012, 0.0225), Vector3(0, 0.08, 0), "#d8d8dc r0.3 m0.5")
	var ink := Color("ffe2a4") if Color(String(BRANDS[i][1])).get_luminance() < 0.4 else Color("7c1e26")
	var label := HotelFood.paper(body, String(BRANDS[i][0]).to_upper().replace(" ", "\n"), 0.0125, Vector3(0, 0.042, 0.0118), ink, "sign")
	label.visibility_range_end = 3.0
	var wide := CasinoLoungeDrink.width_of(label)
	if wide > 0.05:
		label.pixel_size *= 0.05 / wide
	CasinoLoungeJoin.join(body, 12.0)


static func give(player: Player, i: int) -> Held:
	var held := Held.new(StringName("candy_smokes:%d" % i), String(BRANDS[i][0]) + ", candy", Vector3(0.06, 0.09, 0.03))
	pack(held, i)
	held.pose = Transform3D(Basis.from_euler(Vector3(-0.2, 0.35, 0)), Vector3(0.16, -0.2, -0.38))
	held.verb = "Have one"
	held.data = {"left": 6}
	held.on_use = func(by: Player) -> void:
		if int(held.data.left) <= 0:
			return
		held.data.left = int(held.data.left) - 1
		Sounds.play(by.camera, "crunch", Vector3(0, -0.1, -0.2), -14.0, 1.5)
		if int(held.data.left) == 5:
			Captions.say(by, String(BRANDS[i][2]))
		elif int(held.data.left) == 0:
			held.title = "Empty pack"
			held.verb = ""
			Hands.of(by).describe()
	Hands.of(player).take(held)
	Sounds.play(player.camera, "hotel_card", Vector3(0, -0.2, -0.3), -10.0)
	return held
