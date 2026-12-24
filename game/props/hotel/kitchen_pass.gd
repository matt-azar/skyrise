extends Prop
## The counter where trays are put together: a tray, something to eat, parsley,
## a silver cover, a drink, and the ticket, stamped.

const SPOT := Vector3(0, 0.922, 0.14)
const GARNISH := Vector3(0.44, 0.92, 0.2)
const COVERS := Vector3(0.82, 0.92, 0.0)
const STAMP := Vector3(0.62, 0.92, 0.3)
const TRAYS := Vector3(-0.72, 0.92, 0.06)

var tray: HotelTray

var _place: Interactable
var _stamp: Node3D


func _ready() -> void:
	remember()
	for i: int in 5: # The stack of trays.
		HotelFood.soft(self, Vector3(0.5, 0.01, 0.34), 0.004, TRAYS + Vector3(0.004 * (i % 2), 0.006 + 0.012 * i, 0), "#cfcbbf r0.22 m0.65").rotation.y = 0.02 * (i % 3)
	handle("Take a fresh tray", Vector3(0.5, 0.1, 0.34), TRAYS + Vector3.UP * 0.05, _fresh)
	for i: int in 3:
		HotelTray.cover_mesh(pivot(COVERS + Vector3(0, 0.035 * i, 0)))
	handle("Put a cover on", Vector3(0.3, 0.24, 0.3), COVERS + Vector3.UP * 0.12, _toggle_cover)
	HotelFood.turned(self, [0.0, 0.0, 0.04, 0.0, 0.058, 0.09, 0.054, 0.09, 0.04, 0.06, 0.0, 0.06], GARNISH, "#c4703f r0.3 m0.6")
	for i: int in 9:
		HotelFood.parsley(self, GARNISH + Vector3(cos(i * 2.4) * 0.03, 0.07 + 0.012 * (i % 3), sin(i * 2.4) * 0.03))
	handle("Add parsley", Vector3(0.13, 0.15, 0.13), GARNISH + Vector3.UP * 0.075, _garnish)
	HotelFood.soft(self, Vector3(0.12, 0.018, 0.08), 0.005, STAMP + Vector3(0, 0.01, 0), "#5a1420 r0.6")
	_stamp = pivot(STAMP + Vector3(0, 0.02, 0))
	HotelFood.box(_stamp, Vector3(0.07, 0.016, 0.035), Vector3(0, 0.008, 0), "#201c1a r0.6")
	HotelFood.turned(_stamp, [0.0, 0.0, 0.016, 0.0, 0.009, 0.02, 0.009, 0.045, 0.018, 0.062, 0.014, 0.078, 0.0, 0.083], Vector3(0, 0.016, 0), "hotel_walnut", 18)
	handle("Stamp the ticket", Vector3(0.13, 0.13, 0.1), STAMP + Vector3.UP * 0.06, _stamp_it)
	_place = handle("Tray", Vector3(0.52, 0.17, 0.36), SPOT + Vector3.UP * 0.085, _use_tray)
	_lay(HotelTray.new())
	Blocks.light_from_probes(self)
	HotelFood.rest_when_far(self, 6.0)


func capture() -> Variant:
	return {"tray": tray.data} if tray != null else {}


func restore(state: Variant) -> void:
	if tray != null:
		tray.free()
		tray = null
	if (state as Dictionary).has("tray"):
		_lay(HotelTray.new((state.tray as Dictionary).duplicate(true)))


func _lay(new_tray: HotelTray) -> void:
	tray = new_tray
	add_child(tray)
	tray.transform = Transform3D(Basis.IDENTITY, SPOT)
	Blocks.light_from_probes(tray)


func _changed(noise: String, volume := -10.0) -> void:
	tray.load_up()
	sound(noise, SPOT, volume)


func _fresh(player: Player) -> void:
	if Hands.of(player).item is HotelTray and (Hands.of(player).item as HotelTray).is_empty():
		Hands.of(player).discard()
	elif tray == null:
		_lay(HotelTray.new())
	else:
		Captions.say(self, "There is a tray laid already.")
		return
	sound("hotel_cloche", TRAYS, -14.0, 0.8)


func _toggle_cover(_player: Player) -> void:
	if tray == null or not tray.data.has("dish"):
		Captions.say(self, "There is no plate to cover yet.")
		return
	tray.data["cover"] = not tray.data.get("cover", false)
	_changed("hotel_cloche")


func _garnish(_player: Player) -> void:
	if tray == null or not tray.data.has("dish"):
		Captions.say(self, "There is no food on the tray yet.")
	elif tray.data.get("cover", false):
		Captions.say(self, "The cover is on.")
	else:
		tray.data["garnish"] = not tray.data.get("garnish", false)
		_changed("page", -16.0)


func _stamp_it(_player: Player) -> void:
	var down := create_tween()
	down.tween_property(_stamp, "position", SPOT + Vector3(0.17, 0.05, 0.03) if tray != null and tray.data.has("ticket") else STAMP + Vector3(0, 0.05, 0), 0.15)
	down.tween_property(_stamp, "position:y", 0.94, 0.06)
	down.tween_callback(func() -> void:
		sound("hotel_stamp", STAMP, -6.0)
		if tray != null and tray.data.has("ticket"):
			tray.data.ticket["stamped"] = true
			tray.load_up()
		else:
			Captions.say(self, "The tray needs a ticket first."))
	down.tween_interval(0.15)
	down.tween_property(_stamp, "position", STAMP + Vector3(0, 0.02, 0), 0.25).set_trans(Tween.TRANS_SINE)


## Puts whatever is carried on the tray, or takes the tray.
func _use_tray(player: Player) -> void:
	var hands := Hands.of(player)
	var held := hands.item
	if held is HotelTray:
		if tray != null and not tray.is_empty():
			Captions.say(self, "One tray at a time.")
			return
		if tray != null:
			tray.free()
		_lay(hands.give() as HotelTray)
		sound("hotel_cloche", SPOT, -14.0, 0.8)
		return
	if tray == null:
		Captions.say(self, "Lay a fresh tray first.")
		return
	if held == null or not (held.data.has("food") or held.data.has("drink") or held.data.has("ticket")):
		if held != null:
			Captions.say(self, "That doesn't go on a tray.")
			return
		var taken := tray
		tray = null
		remove_child(taken)
		hands.take(taken)
		sound("hotel_cloche", SPOT, -14.0, 0.9)
		return
	var kind := "dish" if held.data.has("food") else "drink" if held.data.has("drink") else "ticket"
	if tray.data.has(kind):
		Captions.say(self, {"dish": "There is a plate on it already.", "drink": "There is a drink on it already.", "ticket": "It has a ticket."}[kind])
		return
	tray.data[kind] = held.data["food" if kind == "dish" else kind]
	hands.discard()
	_changed("page" if kind == "ticket" else "hotel_china")
	Captions.say(self, _advice())


## What the tray still needs, going by its ticket.
func _advice() -> String:
	if not tray.data.has("ticket"):
		return "Now add a ticket from the rail."
	var ticket: Dictionary = tray.data.ticket
	if not tray.data.has("dish"):
		return "Room %s is waiting for %s." % [ticket.room, HotelFood.title_of({"id": ticket.dish, "count": 2}).to_lower()]
	if not tray.data.has("drink") and HotelFood.DRINKS.has(ticket.drink):
		return "It still needs %s." % HotelFood.title_of({"id": ticket.drink}).to_lower()
	return "The tray is ready to go up." if tray.data.get("cover", false) else "It still needs a cover."


func _process(_delta: float) -> void:
	var held := Hands.carried(self)
	if tray == null:
		_place.prompt = "Put the tray down" if held is HotelTray else "Room for a tray"
	elif held == null:
		_place.prompt = "Pick up the tray"
	else:
		_place.prompt = "Put it on the tray"
