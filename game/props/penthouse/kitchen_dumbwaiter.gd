extends PenthouseKitchenProp
## A small elevator for food. Send something down and something comes up, from
## "Kitchen, 23". There is a speaking tube beside it.

const RIDE_SECONDS := 5.5
const DOOR := Vector3(0.58, 0.62, 0.02)
const FLOOR_AT := 1.0
## What comes up, in turn, when nothing better suits what went down.
const GIFTS: Array[String] = ["note:SENT DOWN: NOTHING. SENT UP: NOTHING.\nPlease advise.   - Kitchen, 23", "warm plate", "token", "bun", "note:One dinner went up at 9:40.\nTwo plates came back.   - Kitchen, 23", "flower", "note:There is no Kitchen on 23.\nWe looked.   - Kitchen, 23", "chocolate", "cork", "note:Tell Ivy the cherries are in.   - 23"]

var busy := false
var sent := 0
## What stands in the car, for saving.
var _holding := ""

var _door: Node3D
var _car: Node3D
var _needle: Node3D
var _lamp: MeshInstance3D
var _shelf: Interactable
var _button: Interactable
var _load: Held
var _rumble: AudioStreamPlayer3D
var _voice: Voice
var _asked := 0


func _ready() -> void:
	remember()
	_car = pivot(Vector3(0, FLOOR_AT, 0.0))
	show_mesh(PenthouseLarder.gather([
		[PenthouseLarder.slab(Vector3(0.56, 0.02, 0.34), 0.004, "#8a6a42 r0.5"), Vector3(0, 0.01, 0)],
		[Blocks.box_mesh(Vector3(0.56, 0.62, 0.012), "#c9bfa6 r0.5"), Vector3(0, 0.31, -0.165)],
		[Blocks.box_mesh(Vector3(0.012, 0.62, 0.34), "#c9bfa6 r0.5"), Vector3(-0.275, 0.31, 0)], [Blocks.box_mesh(Vector3(0.012, 0.62, 0.34), "#c9bfa6 r0.5"), Vector3(0.275, 0.31, 0)],
		[PenthouseLarder.disc(0.035, 0.012, "lamp_glow"), Vector3(0, 0.6, 0)]]), Vector3.ZERO, _car)
	_door = pivot(Vector3(0, FLOOR_AT, 0.2))
	show_mesh(PenthouseLarder.gather([
		[PenthouseLarder.slab(DOOR, 0.005, "pent_brass"), Vector3(0, DOOR.y / 2.0, 0)],
		[Shapes.prism(PenthouseTable.fan(0.2, 180.0), 0.008, Blocks.material("#1c3a32 r0.32")), Vector3(0, 0.12, 0.011)],
		[Shapes.prism(PenthouseTable.fan(0.12, 180.0), 0.008, Blocks.material("pent_brass")), Vector3(0, 0.12, 0.015)],
		[PenthouseLarder.slab(Vector3(0.16, 0.018, 0.024), 0.006, "pent_brass"), Vector3(0, 0.05, 0.02)]]), Vector3.ZERO, _door)
	_needle = pivot(Vector3(0, 1.84, 0.245))
	box(Vector3(0.006, 0.09, 0.004), Vector3(0, 0.04, 0), "#8a2018 r0.5", _needle)
	_needle.rotation.z = -1.2
	_lamp = ball(0.012, Vector3(0.38, 1.44, 0.23), "#5a1810 r0.3")
	_shelf = handle("", Vector3(0.52, 0.5, 0.3), Vector3(0, FLOOR_AT + 0.27, 0.03), _use_shelf)
	_button = handle("Send it down", Vector3(0.1, 0.14, 0.09), Vector3(0.38, 1.33, 0.25), func(_player: Player) -> void: _send())
	handle("Speak into the tube", Vector3(0.13, 0.22, 0.16), Vector3(-0.38, 1.38, 0.28), func(_player: Player) -> void: _ask())
	_rumble = loop("loop_penthouse_kitchen_shaft", Vector3(0, 1.2, 0), -10.0, 16.0)
	_voice = Voice.add_to(self, Vector3(-0.38, 1.4, 0.3), -4.0)
	_raise(true)
	keep_fresh()


func capture() -> Variant:
	return {"sent": sent, "holding": _holding, "asked": _asked}


func restore(state: Variant) -> void:
	sent = int(state.sent)
	_asked = int(state.asked)
	if not String(state.holding).is_empty():
		_place(_gift(String(state.holding)), String(state.holding))


func _refresh() -> void:
	var held := Hands.carried(self)
	_shelf.enabled = not busy and (_load != null or held != null)
	if _load != null:
		_shelf.prompt = "Take the " + _load.title.to_lower()
	elif held != null:
		_shelf.prompt = "Put the %s in" % held.title.to_lower()
	_button.enabled = not busy
	_button.prompt = "Send it down" if _load != null else "Send it down empty"


func _raise(now: bool) -> void:
	_door.position.y = FLOOR_AT + (0.0 if not now else 0.6)
	_door.visible = not now


func _use_shelf(player: Player) -> void:
	var hands := Hands.of(player)
	if _load != null:
		var thing := _load
		_load = null
		_holding = ""
		_car.remove_child(thing)
		hands.take(thing)
	elif hands.item != null:
		_place(hands.give(), "")
	sound("penthouse_kitchen_china" if _load != null and _load.data.has("china") else "click", _shelf.position, -12.0)
	_refresh()


func _place(thing: Held, gift: String) -> void:
	_load = thing
	_holding = gift
	_car.add_child(thing)
	thing.transform = Transform3D(Basis(Vector3.UP, 0.2), Vector3(0, 0.022, 0.03))
	Blocks.light_from_probes(thing)


func _slide_door(open: bool) -> void:
	_door.show()
	sound("penthouse_kitchen_drawer", _door.position, -8.0, 0.8)
	var slide := create_tween()
	slide.tween_property(_door, "position:y", FLOOR_AT + (0.6 if open else 0.0), 0.5).set_trans(Tween.TRANS_SINE)
	if open:
		slide.tween_callback(_door.hide)


func _send() -> void:
	busy = true
	sent += 1
	_refresh()
	sound("button", _button.position, -6.0)
	_lamp.mesh = PenthouseLarder.orb(Vector3.ONE * 0.024, "#ff5a28 r0.3 g3", 12)
	_slide_door(false)
	await pause(0.7)
	if not is_inside_tree():
		return
	var gone := _load
	_load = null
	var gift := _answer(gone)
	_rumble.play()
	var dial := create_tween()
	dial.tween_property(_needle, "rotation:z", 0.35, RIDE_SECONDS * 0.45).set_trans(Tween.TRANS_SINE)
	dial.tween_interval(RIDE_SECONDS * 0.2)
	dial.tween_property(_needle, "rotation:z", -1.2, RIDE_SECONDS * 0.35).set_trans(Tween.TRANS_SINE)
	await pause(RIDE_SECONDS)
	if not is_inside_tree():
		return
	_rumble.stop()
	if gone != null and gift.is_empty():
		_car.remove_child(gone)
		_place(gone, "")
	else:
		if gone != null:
			gone.queue_free()
		_place(_gift(gift), gift)
	sound("order_bell", Vector3(0, 1.8, 0.2), -10.0, 0.8)
	_lamp.mesh = PenthouseLarder.orb(Vector3.ONE * 0.024, "#5a1810 r0.3", 12)
	_slide_door(true)
	busy = false
	_refresh()


## What comes back for what went down. Empty when the same thing returns,
## seen to by somebody.
func _answer(gone: Held) -> String:
	if gone == null:
		return GIFTS[(sent - 1) % GIFTS.size()]
	match gone.id:
		&"kettle":
			gone.data["water"] = 1.0
			gone.data["heat"] = 1.0
			gone.title = "Kettle"
			return ""
		&"cup", &"glass":
			if gone.data.has("dirty") or float(gone.data.level) <= 0.0:
				return "clean " + String(gone.id)
			return "note:Not enough sugar. Thank you.   - 23" if gone.id == &"cup" else "note:We don't drink on duty.\n(It was very good.)   - 23"
		&"plate":
			return "cake" if gone.data.has("dirty") else "eggs on toast"
		&"egg":
			return "fried egg"
		&"bread":
			return "toast"
		&"lemon":
			return "note:For Ivy? We will keep it cold.   - 23"
		&"token":
			return "note:Out of order.   - 23"
	if gone.id == &"held_note":
		return "note:We can read. We can also write.   - Kitchen, 23"
	return GIFTS[(sent - 1) % GIFTS.size()]


func _gift(kind: String) -> Held:
	if kind.begins_with("note:"):
		return _note(kind.trim_prefix("note:"))
	match kind:
		"clean cup":
			var cup := PenthouseLarder.cup()
			cup.title = "Cup, washed and still warm"
			return cup
		"clean glass":
			var glass := PenthouseLarder.glass()
			glass.title = "Glass, polished"
			return glass
		"warm plate":
			return PenthouseLarder.plate("Warm plate")
		"fried egg":
			return PenthouseLarder.fried_egg(1.0)
		"eggs on toast":
			var egg := PenthouseLarder.fried_egg(1.0)
			egg.title = "Egg on toast"
			return egg
		"toast":
			return PenthouseLarder.bread(1.0, true)
		"token":
			var token := Held.new(&"token", "Arcade token", Vector3(0.05, 0.01, 0.05))
			PenthouseLarder.show_mesh(PenthouseLarder.gather([[PenthouseLarder.disc(0.016, 0.003, PenthouseLarder.BRASS), Vector3(0, 0.0015, 0)], [Shapes.prism(PenthouseTable.fan(0.011, 200.0), 0.001, Blocks.material("#6c4a24 r0.35 m0.9")), PenthouseLarder.tilted(Vector3(-PI / 2.0, 0, 0), Vector3(0, 0.0032, 0.004))]]), Vector3.ZERO, token)
			token.verb = "Turn it over"
			token.on_use = func(player: Player) -> void: Captions.say(player, "One play. On the back, scratched small: IVY.")
			return token
		"cork":
			var cork := Held.new(&"cork", "Cork", Vector3(0.04, 0.04, 0.04))
			PenthouseLarder.show_mesh(PenthouseLarder.disc(0.011, 0.04, "#b8854c r0.9"), Vector3(0, 0.02, 0), cork)
			cork.verb = "Smell it"
			cork.on_use = func(player: Player) -> void: Captions.say(player, "Tonight's wine. The bottle has not been opened.")
			return cork
		"flower":
			var flower := Held.new(&"flower", "Lily", Vector3(0.1, 0.06, 0.1))
			PenthouseLarder.show_mesh(PenthouseFlowers.lily(0.3), Vector3(0, 0.03, 0), flower).rotation.z = 1.4
			flower.verb = "Smell it"
			flower.on_use = func(player: Player) -> void: Captions.say(player, "Fresh. There are no flowers on 23.")
			return flower
	return PenthouseLarder.make(kind)


func _note(text: String) -> Held:
	var note := Held.new(&"held_note", "Note", Vector3(0.14, 0.01, 0.1))
	note.pose = Transform3D(Basis(Vector3.RIGHT, 1.05), Vector3(0.0, -0.13, -0.34))
	PenthouseLarder.show_mesh(PenthouseLarder.cached("note", func() -> Mesh: return Blocks.box_mesh(Vector3(0.15, 0.0008, 0.1), "#efe6cc r0.9")), Vector3(0, 0.001, 0), note)
	var label := words(text, 0.02, Vector3(0, 0.002, 0), Color("25356b"), "hand", note)
	label.pixel_size = 0.00018
	label.width = 740.0
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	label.rotation.x = -PI / 2.0
	note.verb = "Read it"
	note.on_use = func(player: Player) -> void: Captions.say(player, text.replace("\n", " "))
	return note


func _ask() -> void:
	if _voice.is_speaking():
		return
	sound("penthouse_kitchen_tube", Vector3(-0.38, 1.4, 0.3), -8.0)
	await pause(1.6)
	if is_inside_tree():
		_voice.speak("penthouse_kitchen/tube_%d" % (_asked % 6 + 1))
		_asked += 1
