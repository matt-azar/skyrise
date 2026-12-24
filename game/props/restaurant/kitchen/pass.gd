class_name RestKitchenPass
extends Prop
## The pass, where the kitchen ends. Orders hang on the rail, dishes wait under the lamps,
## and once the bell is rung they are taken to a table as soon as nobody looks.

const TOP := 0.952
const SPOTS: Array[Vector3] = [Vector3(-0.75, TOP, 0.1), Vector3(0, TOP, 0.1), Vector3(0.75, TOP, 0.1)]
const BELL := Vector3(0.38, TOP, 0.26)
const HOLDS := 7
const TIDY: Dictionary[String, String] = {"oysters": "OYSTERS", "consomme": "CONSOMMÉ", "sole": "SOLE", "sorbet": "SORBET", "duck": "DUCK", "cheese": "CHEESE", "souffle": "SOUFFLÉ"}

var tickets: Array[String] = ["consomme", "sole"]
## Which spots have been rung for.
var rung: Array[bool] = [false, false, false]
var lit := true
var sent := 0

var _places: Array[RestPlace] = []
var _covers: Array[Node3D] = []
var _papers: Array[Node3D] = []
var _rail: Interactable
var _lamp: OmniLight3D
var _shades: Array[MeshInstance3D] = []
var _bell: Node3D
var _voice: Voice


func _ready() -> void:
	remember()
	for i: int in SPOTS.size():
		var place := RestPlace.add_to(self, "Place%d" % (i + 1), SPOTS[i], false)
		place.empty_prompt = "The pass"
		place.restore({}) # It was made with another prompt.
		place.set_down.connect(func(_data: Dictionary) -> void: Captions.say(self, "Under the lamps. Ring for it."))
		_places.append(place)
		_covers.append(_cloche(SPOTS[i]))
		_covers[i].hide()
	_add_cloche(Vector3(-1.25, TOP, 0.1), "One pea, keeping warm.", func(under: Node3D) -> void: ball(0.005, Vector3(0, 0.005, 0), "#5c9a3a r0.3", under))
	_add_cloche(Vector3(1.25, TOP, 0.1), "Nothing, beautifully presented.", func(_under: Node3D) -> void: pass)
	_bell = pivot(BELL)
	part(RestKitchen.kept("pass_bell", func() -> Mesh:
		return RestKitchen.join([[RestKitchen.turned([0, 0, 0.045, 0, 0.045, 0.012, 0, 0.014], RestKitchen.DARK), Vector3.ZERO], [RestKitchen.turned([0.042, 0.018, 0.042, 0.022, 0.034, 0.044, 0.014, 0.056, 0, 0.058], RestKitchen.BRASS), Vector3.ZERO], [RestKitchen.turned([0, 0.056, 0.006, 0.056, 0.006, 0.066, 0.011, 0.068, 0, 0.074], RestKitchen.BRASS, 12), Vector3.ZERO]])), Vector3.ZERO, _bell)
	handle("Ring for service", Vector3(0.14, 0.14, 0.14), BELL + Vector3(0, 0.05, 0), func(_player: Player) -> void: ring())
	_rail = handle("Read the tickets", Vector3(2.0, 0.26, 0.14), Vector3(-0.3, 1.85, -0.28), func(_player: Player) -> void: _read())
	for x: float in [-0.75, 0.0, 0.75]:
		part(RestKitchen.kept("pass_shade", func() -> Mesh:
			return RestKitchen.join([[RestKitchen.turned([0.1, 0, 0.102, 0.004, 0.07, 0.05, 0.022, 0.075, 0.018, 0.1, 0, 0.1], RestKitchen.COPPER, 20), Vector3.ZERO], [RestKitchen.bar([Vector3(0, 0.1, 0), Vector3(0, 0.42, 0)], 0.005, RestKitchen.BRASS), Vector3.ZERO]])), Vector3(x, 1.6, -0.02))
		_shades.append(part(RestKitchen.turned([0, 0, 0.09, 0.002, 0.06, 0.04, 0, 0.05], RestKitchen.CHINA, 18), Vector3(x, 1.603, -0.02)))
	_lamp = lamp(Vector3(0, 1.5, 0.05), Color("ffb066"), 0.7, 2.2)
	handle("", Vector3(0.12, 0.2, 0.12), Vector3(1.38, 1.72, 0.0), func(_player: Player) -> void:
		sound("click", Vector3(1.38, 1.7, 0), -10.0)
		_light(not lit)).name = "Switch"
	tube([Vector3(1.38, 2.03, 0), Vector3(1.38, 1.7, 0)], 0.003, RestKitchen.BRASS)
	ball(0.014, Vector3(1.38, 1.69, 0), RestKitchen.CHINA)
	_voice = Voice.add_to(self, Vector3(-2.5, 1.5, 2.6))
	FloorManager.when_complete(_listen)
	Blocks.light_from_probes(self)
	_light(true)
	_hang()


func capture() -> Variant:
	return {"tickets": tickets, "rung": rung, "lit": lit, "sent": sent, "places": _places.map(func(place: RestPlace) -> Dictionary: return place.data)}


func restore(state: Variant) -> void:
	var was: Dictionary = state
	tickets.assign((was.get("tickets", []) as Array).filter(func(course: String) -> bool: return TIDY.has(course)))
	sent = int(was.get("sent", 0))
	_light(bool(was.get("lit", true)))
	_hang()
	for i: int in SPOTS.size():
		rung[i] = bool((was.get("rung", [false, false, false]) as Array)[i])
		_places[i].restore((was.get("places", [{}, {}, {}]) as Array)[i])
		if rung[i] and _places[i].is_full():
			_cover(i, true)
			_send(i)
		else:
			rung[i] = false


func _listen() -> void:
	var restaurant := Personne.of(self)
	if restaurant == null:
		return
	restaurant.news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"ticket" and TIDY.has(String(about.get("course", ""))):
			order(String(about.course)))


## A new order comes in on the rail.
func order(course: String) -> void:
	if tickets.size() >= HOLDS:
		tickets.pop_front()
	tickets.append(course)
	sound("restaurant_kitchen_ticket", Vector3(0, 1.9, -0.28), -4.0)
	sound("order_bell", BELL, -10.0)
	_hang()


## Rings the bell. Whatever stands under the lamps will be fetched.
func ring() -> void:
	sound("desk_bell", BELL, -4.0)
	var press := create_tween()
	press.tween_property(_bell, "scale:y", 0.9, 0.05)
	press.tween_property(_bell, "scale:y", 1.0, 0.1)
	var restaurant := Personne.of(self)
	if restaurant != null:
		restaurant.tell(&"bell", {"at": "pass"})
	var any := false
	for i: int in SPOTS.size():
		if _places[i].is_full() and not rung[i]:
			any = true
			rung[i] = true
			_cover(i)
			_send(i)
	if any:
		_voice.speak("restaurant_kitchen/rung")
	elif not true in rung:
		Captions.say(self, "It rings beautifully. There is nothing to fetch.")


## Takes a covered dish to its table once nobody is looking.
func _send(i: int) -> void:
	var restaurant := Personne.of(self)
	if restaurant == null:
		return
	await get_tree().create_timer(2.0, false).timeout
	restaurant.when_unseen(self, SPOTS[i] + Vector3(0, 0.08, 0), func() -> void:
		if not rung[i]:
			return
		rung[i] = false
		_covers[i].hide()
		var data := _places[i].data
		_places[i].restore({})
		if data.is_empty():
			return
		sent += 1
		tickets.erase(String(data.course))
		_hang()
		sound("restaurant_kitchen_swing", Vector3(3.9, 1.0, 2.9), -10.0)
		if float(data.left) > 0.0:
			restaurant.serve(String(data.course), float(data.quality))
		restaurant.tell(&"plate_back", {"course": data.course}))


func _cover(i: int, at_once := false) -> void:
	_covers[i].show()
	_covers[i].position = SPOTS[i]
	if at_once:
		return
	_covers[i].position.y += 0.35
	var drop := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	drop.tween_property(_covers[i], "position:y", SPOTS[i].y, 0.3)
	drop.tween_callback(func() -> void: sound("hotel_cloche", SPOTS[i], -10.0))


func _cloche(at: Vector3) -> Node3D:
	var node := pivot(at)
	part(RestKitchen.kept("cloche", func() -> Mesh:
		return RestKitchen.turned([0.15, 0.002, 0.155, 0.006, 0.146, 0.02, 0.138, 0.07, 0.1, 0.118, 0.05, 0.14, 0.01, 0.146, 0.009, 0.158, 0.018, 0.17, 0.01, 0.182, 0, 0.184], RestKitchen.SILVER, 30)), Vector3.ZERO, node)
	return node


## A cloche that is only there to be lifted.
func _add_cloche(at: Vector3, line: String, fill: Callable) -> void:
	var under := pivot(at)
	part(RestKitchen.kept("plate", RestKitchenSink.plate_mesh), Vector3.ZERO, under)
	fill.call(pivot(Vector3(0, 0.01, 0), under))
	var cover := _cloche(at + Vector3(0, 0.012, 0))
	var use := handle("Lift the cloche", Vector3(0.32, 0.22, 0.32), at + Vector3(0, 0.11, 0), func(_player: Player) -> void: pass)
	use.used.connect(func(_player: Player) -> void:
		if not use.enabled:
			return
		use.enabled = false
		sound("hotel_cloche", at, -10.0, 1.1)
		Captions.say(self, line)
		var lift := create_tween().set_trans(Tween.TRANS_SINE)
		lift.tween_property(cover, "position", at + Vector3(0, 0.26, -0.12), 0.4)
		lift.parallel().tween_property(cover, "rotation:x", -0.6, 0.4)
		lift.tween_interval(1.8)
		lift.tween_property(cover, "position", at + Vector3(0, 0.012, 0), 0.4)
		lift.parallel().tween_property(cover, "rotation:x", 0.0, 0.4)
		lift.tween_callback(func() -> void:
			sound("hotel_cloche", at, -14.0, 0.9)
			use.enabled = true))


func _light(now: bool) -> void:
	lit = now
	_lamp.visible = now
	(get_node(^"Switch") as Interactable).prompt = "Turn off the lamps" if now else "Light the lamps"
	for shade: MeshInstance3D in _shades:
		shade.material_override = Blocks.material("#ffc27a r0.5 g2.2" if now else "#d8c8a8 r0.4")


func _read() -> void:
	if tickets.is_empty():
		Captions.say(self, "The rail is empty. He will think of something.")
		return
	var names: Array = tickets.map(func(course: String) -> String: return String(Personne.COURSES[course][0]).to_lower())
	Captions.say(self, "Table one, one cover, M. Personne: " + ", ".join(names) + ".", 5.0)


func _hang() -> void:
	for old: Node3D in _papers:
		old.queue_free()
	_papers.clear()
	for i: int in tickets.size():
		var paper := pivot(Vector3(0.62 - i * 0.29, 1.93, -0.285))
		paper.rotation = Vector3(0.05, PI, 0.03 * sin(i * 2.4))
		box(Vector3(0.125, 0.19, 0.0015), Vector3(0, -0.09, 0), "#f0e8cf r0.9", paper)
		words("TABLE 1", 0.02, Vector3(0, -0.025, 0.0014), Color("7a2a22"), "deco", paper)
		words(TIDY[tickets[i]], 0.0215 if TIDY[tickets[i]].length() < 8 else 0.018, Vector3(0, -0.075, 0.0014), Color("1d1a18"), "typed", paper)
		words("1 cover\nM. Personne", 0.023, Vector3(0, -0.132, 0.0014), Color("25356b"), "hand", paper).line_spacing = -14.0
		_papers.append(paper)
	Blocks.light_from_probes(self)
