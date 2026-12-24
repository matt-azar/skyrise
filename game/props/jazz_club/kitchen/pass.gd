class_name LullKitchenPass
extends Prop
## The pass: a hatch to the hall with its shutter down, a rail of slips from the band, and a
## bell. Put up a plate and ring. When nobody is looking it goes, and later a clean plate
## comes back with a word on it.

const ORDERS := "res://data/jazz_club/kitchen_orders.json"
const TOP := 0.94
const GOES_AFTER := 3.0
const BACK_AFTER := 9.0
const SLIPS := 3

## Which orders hang on the rail, by their place in the list, or -1.
var hung: Array[int] = [0, 1, 2]
var next_order := 3
var served := 0
## {} or {"order": 1, "words": "...", "gone": true}, while a plate is out.
var out := {}
var spot: LullKitchenSpot

var _orders: Array = []
var _slips: Array[Node3D] = []
var _slip_handles: Array[Interactable] = []
var _spike: Node3D
var _spiked: Node3D
var _shutter: Node3D
var _bell: Node3D
var _note: Node3D
var _note_handle: Interactable
var _word := ""
var _wait := 0.0


func _ready() -> void:
	remember()
	_orders = Building.read_json(ORDERS).orders
	spot = LullKitchenSpot.add_to(self, Vector3(-0.1, TOP, 0.12))
	spot.empty_words = "The pass"
	spot.changed.connect(func() -> void:
		if spot.plate == null:
			_word = ""
			_show_note())
	_shutter = pivot(Vector3(0, TOP + 0.02, -0.17))
	part(PenthouseLarder.cached("lull_shutter", func() -> Mesh:
		var parts: Array = []
		for i: int in 13:
			parts.append([PenthouseLarder.slab(Vector3(1.32, 0.042, 0.016), 0.006, "#cfd6b8 r0.5"), Vector3(0, 0.021 + i * 0.0425, 0)])
		parts.append([PenthouseLarder.slab(Vector3(0.24, 0.02, 0.025), 0.007, LullKitchenFood.NICKEL), Vector3(0, 0.04, 0.02)])
		return PenthouseLarder.gather(parts)), Vector3.ZERO, _shutter)
	handle("Knock on the shutter", Vector3(1.3, 0.42, 0.04), Vector3(0, TOP + 0.33, -0.15), func(_player: Player) -> void:
		sound("doors_rattle", Vector3(0, 1.2, -0.17), -16.0, 1.2)
		Captions.say(self, "It opens from the hall side. It’s never open when you look."))
	for i: int in SLIPS:
		var slip := pivot(Vector3(-0.42 + i * 0.42, 1.815, -0.02))
		slip.rotation.x = -0.06
		_slips.append(slip)
		_slip_handles.append(handle("", Vector3(0.2, 0.28, 0.05), Vector3(0, -0.13, 0.01), func(_player: Player) -> void:
			var order: Dictionary = _orders[hung[i]]
			sound("page", slip.position, -16.0)
			Captions.say(self, "%s: %s" % [order.who, order.words], 5.0), slip))
	_bell = pivot(Vector3(0.36, TOP, 0.16))
	part(PenthouseLarder.cached("lull_pass_bell", func() -> Mesh: return PenthouseLarder.gather([
		[PenthouseLarder.turned([Vector2(0, 0), Vector2(0.044, 0), Vector2(0.044, 0.008), Vector2(0.01, 0.012), Vector2(0, 0.012)], "#1a1416 r0.4", 24), Vector3.ZERO], [PenthouseLarder.turned([Vector2(0.041, 0.018), Vector2(0.041, 0.022), Vector2(0.034, 0.038), Vector2(0.018, 0.048), Vector2(0, 0.05)], LullKitchenFood.NICKEL, 24), Vector3.ZERO], [PenthouseLarder.disc(0.005, 0.014, LullKitchenFood.NICKEL), Vector3(0, 0.055, 0)]])), Vector3.ZERO, _bell)
	handle("Ring the bell", Vector3(0.12, 0.11, 0.12), Vector3(0.36, TOP + 0.05, 0.16), func(_player: Player) -> void: ring())
	_spike = pivot(Vector3(0.6, TOP, 0.05))
	part(PenthouseLarder.cached("lull_spike", func() -> Mesh: return PenthouseLarder.gather([[PenthouseLarder.disc(0.04, 0.012, "#1a1416 r0.4"), Vector3(0, 0.006, 0)], [PenthouseLarder.disc(0.0018, 0.13, LullKitchenFood.NICKEL), Vector3(0, 0.07, 0)]])), Vector3.ZERO, _spike)
	_spiked = pivot(Vector3.ZERO, _spike)
	handle("Look at the spike", Vector3(0.1, 0.15, 0.1), Vector3(0.6, TOP + 0.075, 0.05), func(_player: Player) -> void:
		Captions.say(self, "Nothing served yet tonight." if served == 0 else "One plate out tonight." if served == 1 else "%d plates out tonight. Gus will want the slips." % served))
	_note = pivot(Vector3(0.13, TOP, 0.17))
	_note.rotation.y = -0.25
	_note_handle = handle("Read the note", Vector3(0.15, 0.06, 0.15), Vector3(0, 0.03, 0), func(_player: Player) -> void:
		Captions.say(self, _word, 5.0), _note)
	Blocks.light_from_probes(self)
	set_process(false)
	_show()


## Calls the hall. Any plate with food on it will go.
func ring() -> void:
	sound("jazz_kitchen_bell", _bell.position, -4.0)
	var press_ := create_tween()
	press_.tween_property(_bell, "scale:y", 0.93, 0.05)
	press_.tween_property(_bell, "scale:y", 1.0, 0.12)
	if not out.is_empty():
		Captions.say(self, "They’ve got it. Give them a minute.")
	elif spot.plate == null or spot.plate.foods().is_empty():
		Captions.say(self, "The bell says there’s food. There isn’t." if served == 0 else "Nothing up there yet.")
	else:
		var which := _best_match()
		out = {"order": which, "words": reply(_orders[hung[which]] as Dictionary, spot.plate), "gone": false}
		if spot.plate.count("waffle") > 0 and spot.plate.count("chicken") > 0:
			out["breakfast"] = true
		_wait = GOES_AFTER
		spot.busy = true
		set_process(true)
		Captions.say(self, "It will go. It only goes when you’re not looking.")


func _process(delta: float) -> void:
	_wait -= delta
	if out.is_empty():
		set_process(false)
	elif _wait <= 0.0:
		_wait = 0.4
		var club := Lull.of(self)
		if club != null and club.is_watched(to_global(spot.position + Vector3.UP * 0.05)):
			return
		if not bool(out.gone):
			_carry_off()
		else:
			_bring_back()


func _carry_off() -> void:
	sound("jazz_kitchen_shutter", Vector3(0, 1.3, -0.17), -8.0)
	sound("jazz_kitchen_plate", spot.position, -12.0)
	spot.clear()
	spot.busy = false
	var order := hung[int(out.order)]
	hung[int(out.order)] = next_order % _orders.size()
	next_order += 1
	served += 1
	out["gone"] = true
	_wait = BACK_AFTER
	_show()
	if bool(out.get("breakfast", false)):
		Lull.mark(self, "breakfast")
	var club := Lull.of(self)
	if club != null:
		club.memory["kitchen"] = {"served": served}
		club.tell(&"served", {"who": _orders[order].who})
	Facts.announce(&"device_used", "lull_kitchen:served")


func _bring_back() -> void:
	if spot.plate != null: # Somebody has put another one up. It can wait.
		return
	sound("jazz_kitchen_shutter", Vector3(0, 1.3, -0.17), -10.0, 1.05)
	sound("jazz_kitchen_plate", spot.position, -10.0, 1.1)
	spot.lay(LullKitchenPlate.new())
	_word = out.words
	out = {}
	_show_note()


# --- Orders


## The slip that the plate on the pass comes nearest to.
func _best_match() -> int:
	var best := 0
	var least := INF
	for i: int in SLIPS:
		var wrong := faults(_orders[hung[i]] as Dictionary, spot.plate).size()
		if wrong < least:
			least = wrong
			best = i
	return best


## What is not as the slip says.
static func faults(order: Dictionary, plate: LullKitchenPlate) -> Array[String]:
	var wrong: Array[String] = []
	var wants: Dictionary = order.wants
	for id: String in LullKitchenFood.NAMES:
		var asked := int(wants.get(id, 0))
		var got := plate.count(id)
		if got < asked:
			wrong.append("no_" + id if got == 0 else "few_" + id)
		elif asked == 0 and got > 0:
			wrong.append("extra_" + id)
	var meat: String = wants.get("meat", "")
	if not meat.is_empty() and plate.foods().any(func(food: Dictionary) -> bool: return food.id == "chicken" and food.kind != meat):
		wrong.append("meat")
	if wants.has("syrup") and bool(wants.syrup) != (float(plate.data.get("syrup", 0.0)) > 0.0):
		wrong.append("syrup")
	return wrong


## The word that comes back.
static func reply(order: Dictionary, plate: LullKitchenPlate) -> String:
	var wrong := faults(order, plate)
	var who: String = order.who
	var worst := 0.0
	var least := 2.0
	for food: Dictionary in plate.foods():
		if not food.id in ["pie", "grits"]:
			worst = maxf(worst, float(food.get("done", 1.0)))
			least = minf(least, float(food.get("done", 1.0)))
	if "syrup" in wrong:
		return order.get("syrup_words", "“You forgot the syrup. I found it. No hard feelings.” %s" % who)
	if "meat" in wrong:
		return "“Wrong end of the chicken. Ate it anyway.” %s" % who
	for fault: String in wrong:
		if fault.begins_with("no_") or fault.begins_with("few_"):
			return "“Good. Where’s the %s?” %s" % [LullKitchenFood.NAMES[fault.get_slice("_", 1)].to_lower(), who]
	if worst > 1.65:
		return "“I like it burnt. I must, I’ve eaten it.” %s" % who
	if least < 0.6:
		return "“A little lively in the middle. Two more minutes.” %s" % who
	return order.thanks


# --- What shows


func _show() -> void:
	for i: int in SLIPS:
		for old: Node in _slips[i].get_children():
			if not old is Interactable:
				old.queue_free()
		_draw_slip(_slips[i], _orders[hung[i]] as Dictionary)
		_slip_handles[i].prompt = "Read %s’s slip" % _orders[hung[i]].who
	for old: Node in _spiked.get_children():
		old.queue_free()
	for i: int in mini(served, 12):
		var paper := box(Vector3(0.1, 0.0012, 0.14), Vector3(0, 0.018 + i * 0.006, 0), "#f3ead2 r0.95", _spiked)
		paper.rotation.y = i * 1.1
	_show_note()


static func _draw_slip(root: Node3D, order: Dictionary) -> void:
	HotelFood.box(root, Vector3(0.17, 0.25, 0.0012), Vector3(0, -0.125, 0), "#f3ead2 r0.95")
	HotelFood.box(root, Vector3(0.17, 0.026, 0.0014), Vector3(0, -0.013, 0), "#18203f r0.8")
	HotelFood.paper(root, "THE LULL", 0.0125, Vector3(0, -0.013, 0.0012), Color("f0dca8"), "deco")
	HotelFood.paper(root, order.who, 0.032, Vector3(0, -0.05, 0.0012), Color("a83c28"), "hand")
	HotelFood.paper(root, order.slip, 0.02, Vector3(0, -0.15, 0.0012), Color("2c3a72"), "hand").line_spacing = -6


func _show_note() -> void:
	var there := not _word.is_empty() and spot.plate != null
	for old: Node in _note.get_children():
		if not old is Interactable:
			old.queue_free()
	_note_handle.enabled = there
	_note_handle.collision_layer = Interactable.LAYER if there else 0
	if there:
		var sheet := box(Vector3(0.12, 0.0012, 0.1), Vector3(0, 0.003, 0), "#f3ead2 r0.95", _note)
		var scrawl := HotelFood.paper(sheet, "Read me", 0.026, Vector3(0, 0.001, 0), Color("2c3a72"), "hand")
		scrawl.rotation.x = -PI / 2.0
		Blocks.light_from_probes(_note)


func capture() -> Variant:
	return {"hung": hung.duplicate(), "next": next_order, "served": served, "out": out.duplicate(), "spot": spot.state(), "word": _word}


func restore(state: Variant) -> void:
	var was: Dictionary = state
	hung.assign((was.hung as Array).map(func(order: Variant) -> int: return int(order) % _orders.size()))
	next_order = int(was.next)
	served = int(was.served)
	out = (was.out as Dictionary).duplicate()
	spot.set_state(was.spot as Dictionary)
	spot.busy = not out.is_empty() and not bool(out.gone)
	_word = String(was.word)
	_wait = GOES_AFTER
	set_process(not out.is_empty())
	_show()
