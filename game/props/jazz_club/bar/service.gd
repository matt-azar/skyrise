class_name LullBarService
extends Prop
## The spike by the service end of the bar, and everything that comes of it. Slips arrive on it from the tables, saying
## what somebody would like rather than what it is called. A drink set down at that table is gone when nobody looks,
## and a tip is there instead. Nothing is timed and nothing fails: a wrong drink gets a remark.
##
## Tables are found by name, HallTable1 to HallTable12. Two places at the bar itself always work.

const GROUP := &"jazz_bar_service"
const BAR := 100 ## Numbers above this are places at the bar.
const MOST_OPEN := 3
const REST := 25.0 # Seconds before another slip comes.
const DRINK := 9.0 # Seconds to finish a drink, unwatched.
const ENOUGH := 5
const TITLES: Dictionary[int, String] = {101: "End of the bar", 102: "Third stool"}

## Coasters on the bar, from this prop, each as [x, y, z].
@export var bar_places: Array = [[0.3, 0, 0], [0.6, 0, 0]]

## {"table": number, "order": id, "says": words}, the top slip first.
var open: Array[Dictionary] = []
var served := 0

var _places: Dictionary[int, Place] = {}
var _used: Array = [] # Orders of late, so they come round again only after the others.
var _nines := 0
var _rest := 4.0
var _paper: Node3D
var _handle: Interactable
var _hiding := false
var _restored := false


## Somewhere a drink can be set down.
class Place:
	var number := 0
	var spot: Node3D ## The glass, tip and note hang from this.
	var handle: Interactable
	var glass: BarGlass
	var state := "" ## "", "served" or "finished".
	var grade := 0
	var note := ""
	var tip := 0
	var waited := 0.0
	var left: Node3D
	var tray_index := -1


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.047, 0.006), Vector2(0.012, 0.014), Vector2(0.0022, 0.02), Vector2(0.002, 0.15), Vector2(0, 0.162)], Vector3.ZERO, "#c77a55 r0.3 m0.9")
	_paper = pivot(Vector3.ZERO)
	_handle = handle("Read the slips", Vector3(0.2, 0.17, 0.2), Vector3(0, 0.085, 0), func(_player: Player) -> void: _read())
	for i: int in bar_places.size():
		_add_place(BAR + 1 + i, self, Vector3(bar_places[i][0], bar_places[i][1], bar_places[i][2]), true)
	var clock := Timer.new()
	clock.wait_time = 0.5
	clock.timeout.connect(_tick)
	add_child(clock)
	clock.start()
	FloorManager.when_complete(_settle)
	var club := Lull.of(self)
	if club != null:
		club.raided.connect(_raid)
		_hiding = club.hiding
	_show()


func _settle() -> void:
	find_tables()
	open = open.filter(func(slip: Dictionary) -> bool: return _places.has(int(slip.table)))
	if not _restored and open.is_empty():
		_take_order(9 if _places.has(9) else 0)
		_take_order()
	_restored = true
	_show()


## Looks for the hall's tables. One that is missing simply orders nothing.
func find_tables() -> void:
	var floors := FloorManager.containing(self)
	var root: Node = floors.floor_root.get_node_or_null(^"Generated/Props") if floors != null else get_parent()
	if root == null:
		return
	for number: int in range(1, 13):
		var table := root.get_node_or_null("HallTable%d" % number) as Node3D
		if table == null or _places.has(number):
			continue
		_add_place(number, table, _free_spot(table), false)
	_apply_waiting()


## Where a glass goes on a table: at its "Serve" marker, or else the lowest place found by looking down round the
## lamp in its middle.
func _free_spot(table: Node3D) -> Vector3:
	var marker := table.get_node_or_null(^"Serve") as Node3D
	if marker != null:
		return marker.position
	var best := Vector3(0.2, 0.74, 0.2)
	var found := 0
	var space := table.get_world_3d().direct_space_state
	for reach: float in [0.24, 0.18]:
		for i: int in 12:
			var way := Vector3(sin(i * TAU / 12.0 + 0.4), 0, cos(i * TAU / 12.0 + 0.4)) * reach
			var from := table.global_position + way + Vector3.UP * 1.35
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 1.0, 1))
			if hit.is_empty():
				continue
			var top := (hit.position as Vector3).y - table.global_position.y
			if top > 0.5 and top < 1.0 and (found == 0 or top < best.y - 0.01):
				best = table.to_local(hit.position)
				found += 1
		if found > 0:
			return best
	return best


func _add_place(number: int, to: Node3D, at: Vector3, coaster: bool) -> void:
	var place := Place.new()
	place.number = number
	place.spot = Node3D.new()
	place.spot.name = "BarPlace%d" % number
	place.spot.position = at
	to.add_child(place.spot)
	if coaster:
		var mat := LullBarCoasters.coaster()
		place.spot.add_child(mat)
	place.handle = handle("", Vector3(0.24, 0.2, 0.24), Vector3(0, 0.09, 0), func(player: Player) -> void: _use(place, player), place.spot)
	_places[number] = place
	_prompt(place)


func place_name(number: int) -> String:
	return TITLES.get(number, "Table %d" % number)


## The slip on top, as {"place", "says", "table"}, or nothing.
func top_slip() -> Dictionary:
	if _hiding:
		return {"place": "Reading room", "says": String(LullBarDrinks.data().sergeant.says), "table": BAR + 1}
	if open.is_empty():
		return {}
	return {"place": place_name(int(open[0].table)), "says": open[0].says, "table": open[0].table}


func next_slip() -> void:
	if open.size() > 1 and not _hiding:
		open.append(open.pop_front())
		_show()


func _read() -> void:
	sound("jazz_bar_slip", Vector3(0, 0.1, 0), -10.0)
	if top_slip().is_empty():
		Captions.say(self, "Nobody is asking for anything.")
		return
	var after := top_slip()
	Captions.say(self, "%s: \"%s\"" % [after.place, after.says], 6.0)
	# The next look shows the next slip.
	get_tree().create_timer(0.4, false).timeout.connect(next_slip)


# --- Orders


func _order(id: String) -> Dictionary:
	var all := LullBarDrinks.data()
	if id in ["nine", "sergeant"]:
		return all[id]
	for order: Dictionary in all.orders:
		if order.id == id:
			return order
	return all.orders[0]


## A new slip, from `number` or from anybody who has none.
func _take_order(number := 0) -> void:
	var free: Array[int] = []
	for each: int in _places:
		if _places[each].state.is_empty() and not open.any(func(slip: Dictionary) -> bool: return int(slip.table) == each):
			free.append(each)
	var at_tables := free.filter(func(each: int) -> bool: return each < BAR)
	if number == 0:
		if free.is_empty():
			return
		number = at_tables.pick_random() if not at_tables.is_empty() and randf() < 0.85 else free.pick_random()
	if number == 9:
		var words_of: Array = LullBarDrinks.data().nine.says
		open.append({"table": 9, "order": "nine", "says": words_of[mini(_nines, words_of.size() - 1)]})
		return
	var fresh: Array = (LullBarDrinks.data().orders as Array).filter(func(order: Dictionary) -> bool: return order.id not in _used)
	if fresh.is_empty():
		_used.clear()
		fresh = LullBarDrinks.data().orders
	var order: Dictionary = fresh.pick_random()
	_used.append(order.id)
	open.append({"table": number, "order": order.id, "says": order.says})


func _slip_for(number: int) -> int:
	for i: int in open.size():
		if int(open[i].table) == number:
			return i
	return -1


## Which of the carried drinks to set down here: the one that answers best, or the newest.
func _best_drink(number: int) -> int:
	var drinks := LullBarDrinks.carried(self)
	var order := _wanted(number)
	var best := drinks.size() - 1
	var most := 0
	for i: int in drinks.size():
		var grade := LullBarDrinks.answers(order, drinks[i].id, drinks[i].tastes) if not order.is_empty() else 0
		if grade > most:
			most = grade
			best = i
	return best


func _wanted(number: int) -> Dictionary:
	if _hiding:
		return LullBarDrinks.data().sergeant if number == BAR + 1 else {}
	var i := _slip_for(number)
	return _order(open[i].order) if i >= 0 else {}


func _use(place: Place, player: Player) -> void:
	if place.state == "finished":
		_collect(place)
		return
	var drinks := LullBarDrinks.carried(self)
	var order := _wanted(place.number)
	if order.is_empty() or drinks.is_empty() or not place.state.is_empty():
		return
	var which := _best_drink(place.number)
	var drink := drinks[which]
	var hands := Hands.of(player)
	if hands.item is LullBarTray:
		drink = (hands.item as LullBarTray).lift(which)
		if (hands.item as LullBarTray).drinks.is_empty():
			hands.discard()
		else:
			hands.describe()
	else:
		var item := hands.give()
		item.remove_child(drink.glass as Node)
		item.queue_free()
	_serve(place, order, drink)


func _serve(place: Place, order: Dictionary, drink: Dictionary) -> void:
	var words_of := LullBarDrinks.data()
	place.grade = LullBarDrinks.answers(order, drink.id, drink.tastes)
	place.state = "served"
	place.waited = 0.0
	if (drink.glass as BarGlass).total() < 0.3:
		place.grade = 0
		place.note = words_of.remarks.empty[0]
	elif place.grade == 2:
		place.note = String(order.right[_nines % (order.right as Array).size()]) if order.id == "nine" else String(order.right)
	else:
		place.note = LullBarDrinks.pick(words_of.remarks["near" if place.grade == 1 else "wrong"], served + place.number)
	place.tip = [5, 25, int(order.tip)][place.grade]
	if order.id == "nine":
		_nines += 1
	served += 1
	_set_glass(place, drink.glass as BarGlass)
	sound_at(place, "bowling_bar_set", -8.0)
	var slip := _slip_for(place.number)
	if slip >= 0 and not _hiding:
		open.remove_at(slip)
	_rest = minf(_rest, 6.0)
	var kept := LullBarDrinks.memory(self)
	kept["served"] = served
	var club := Lull.of(self)
	if club != null:
		club.tell(&"served", {"table": place.number, "drink": drink.id, "right": place.grade == 2})
	if served >= ENOUGH:
		Lull.mark(self, "tables")
	_prompt(place)
	_show()


func _collect(place: Place) -> void:
	var kept := LullBarDrinks.memory(self)
	kept["cents"] = int(kept.get("cents", 0)) + place.tip
	sound_at(place, "bowling_bar_coin", -6.0)
	Captions.say(self, "%s. %s" % [money(place.tip), "\"%s\"" % place.note if not place.note.is_empty() else "No note."], 4.5)
	var club := Lull.of(self)
	if club != null:
		club.tell(&"tip", {"cents": place.tip, "table": place.number})
	place.state = ""
	_set_glass(place, null)
	_show_left(place)
	_prompt(place)


static func money(cents: int) -> String:
	return "%d cents" % cents if cents < 100 else "$%d.%02d" % [cents / 100, cents % 100]


func sound_at(place: Place, id: String, volume_db: float) -> void:
	Sounds.play(place.spot, id, Vector3.ZERO, volume_db, randf_range(0.95, 1.05))


# --- What happens while nobody looks


func _tick() -> void:
	for number: int in _places:
		var place := _places[number]
		if not is_instance_valid(place.spot):
			continue
		if place.state == "served":
			if not _watched(place.spot.global_position):
				place.waited += 0.5
				if place.waited >= DRINK:
					_finish(place)
			else: # Nobody drinks while stared at, but nobody starts again either.
				place.waited = minf(place.waited, DRINK - 1.0)
		_prompt(place)
	if _hiding:
		return
	_rest -= 0.5
	if _rest <= 0.0 and open.size() < MOST_OPEN and _restored and not _watched(global_position + Vector3.UP * 0.1):
		_rest = REST
		_take_order()
		sound("jazz_bar_slip", Vector3(0, 0.1, 0), -6.0)
		_show()


func _watched(at: Vector3) -> bool:
	var club := Lull.of(self)
	if club != null:
		return club.is_watched(at)
	var camera := get_viewport().get_camera_3d()
	return camera != null and camera.is_position_in_frustum(at)


func _finish(place: Place) -> void:
	place.state = "finished"
	if place.glass != null:
		place.glass.sip(place.glass.total())
		place.glass.ice = mini(place.glass.ice, 1)
		place.glass.cherries = 0
		place.glass.lemons = 0
		place.glass.extras.clear()
		place.glass.foam = 0.0
		place.glass._dress()
		place.glass.refresh()
	_show_left(place)
	_prompt(place)


func _set_glass(place: Place, glass: BarGlass) -> void:
	if place.glass != null:
		place.glass.queue_free()
	place.glass = glass
	if glass != null:
		if glass.get_parent() != null:
			glass.get_parent().remove_child(glass)
		glass.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.004, 0))
		place.spot.add_child(glass)
		Blocks.light_from_probes(glass)


## Coins, a bill and a word on a napkin.
func _show_left(place: Place) -> void:
	if place.left != null:
		place.left.queue_free()
		place.left = null
	if place.state != "finished":
		return
	place.left = pivot(Vector3.ZERO, place.spot)
	if place.tip >= 100:
		rounded(Vector3(0.078, 0.0014, 0.033), 0.0005, Vector3(0.075, 0.0009, -0.03), "#7f9070 r0.85", place.left).rotation.y = 0.35
	for i: int in clampi(place.tip / 25, 1, 3):
		cylinder(0.012, 0.0022, Vector3(0.066 + 0.016 * i, 0.0022 + 0.0018 * i, 0.03 + 0.009 * (i % 2)), "#c9ccd0 r0.25 m1", place.left)
	if place.note.is_empty():
		return
	var napkin := pivot(Vector3(-0.09, 0.001, 0.02), place.left)
	napkin.rotation.y = 0.18
	box(Vector3(0.105, 0.0008, 0.105), Vector3.ZERO, "#efe8d6 r0.95", napkin)
	var written := words(place.note, 0.0105, Vector3(0, 0.001, 0), Color("2a3568"), "hand", napkin)
	written.rotation.x = -PI / 2.0
	written.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	written.width = 0.094 / written.pixel_size
	written.line_spacing = -8.0
	written.visibility_range_end = 5.0
	Blocks.light_from_probes(place.left)


func _prompt(place: Place) -> void:
	var say := ""
	if place.state == "finished":
		say = "Take the tip"
	elif place.state.is_empty():
		var drinks := LullBarDrinks.carried(self)
		if not drinks.is_empty() and not _wanted(place.number).is_empty():
			say = "Set down the " + String(drinks[_best_drink(place.number)].name).trim_prefix("The ")
	var active := not say.is_empty() and (not _hiding or place.number == BAR + 1)
	place.handle.prompt = say
	place.handle.enabled = active
	place.handle.collision_layer = Interactable.LAYER if active else 0


## Slips stuck on the spike, newest at the bottom, each turned a little.
func _show() -> void:
	for old: Node in _paper.get_children():
		old.queue_free()
	var slips := open.slice(0, 4)
	if _hiding:
		slips = [top_slip()]
	for i: int in slips.size():
		var up := 0.03 + (slips.size() - 1 - i) * 0.02
		var sheet := pivot(Vector3(0, up, 0), _paper)
		sheet.rotation = Vector3(0.1 * (1 if i % 2 else -1), 0.35 - i * 0.5, 0.05)
		box(Vector3(0.105, 0.0006, 0.145), Vector3(0, 0, 0.03), ["#ece2c4 r0.9", "#e6dcc0 r0.9", "#efe6cc r0.9"][i % 3], sheet)
		if i > 0:
			continue
		var head := words(place_name(int(slips[i].table)).to_upper(), 0.012, Vector3(0, 0.0008, 0.022), Color("b4532f"), "typed", sheet)
		var body := words(String(slips[i].says), 0.0125, Vector3(0, 0.0008, 0.066), Color("1f2a52"), "hand", sheet)
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.width = 0.095 / body.pixel_size
		body.line_spacing = -10.0
		for label: Label3D in [head, body]:
			label.rotation.x = -PI / 2.0
			label.visibility_range_end = 5.0
	Blocks.light_from_probes(_paper)
	if _handle != null:
		_handle.prompt = "Read the slip" if slips.size() == 1 else "Read the slips"


## In a raid there are no drinks on the tables, and one honest slip.
func _raid(hiding: bool) -> void:
	_hiding = hiding
	for number: int in _places:
		var place := _places[number]
		if not is_instance_valid(place.spot):
			continue
		if number == BAR + 1: # The Sergeant's coaster is put away with whatever it held.
			if place.state == "served":
				_finish(place)
		elif place.glass != null:
			place.glass.visible = not hiding
			if place.left != null:
				place.left.visible = not hiding
		_prompt(place)
	_show()


# --- Saving


var _waiting: Dictionary = {} # Saved places whose tables are not here yet.


func capture() -> Variant:
	var kept: Dictionary = {}
	for number: int in _places:
		var place := _places[number]
		if not place.state.is_empty():
			kept[str(number)] = {"state": place.state, "grade": place.grade, "note": place.note, "tip": place.tip, "glass": place.glass.capture() if place.glass != null else {}}
	return {"open": open.duplicate(true), "served": served, "used": _used.duplicate(), "nines": _nines, "places": kept}


func restore(state: Variant) -> void:
	_restored = true
	open.clear()
	for slip: Dictionary in state.get("open", []):
		open.append({"table": int(slip.table), "order": String(slip.order), "says": String(slip.says)})
	served = int(state.get("served", 0))
	_used = (state.get("used", []) as Array).duplicate()
	_nines = int(state.get("nines", 0))
	_waiting = (state.get("places", {}) as Dictionary).duplicate(true)
	_apply_waiting()
	_show()


func _apply_waiting() -> void:
	for key: String in _waiting.keys():
		var number := key.to_int()
		if not _places.has(number):
			continue
		var place := _places[number]
		var kept: Dictionary = _waiting[key]
		_waiting.erase(key)
		place.state = String(kept.state)
		place.grade = int(kept.grade)
		place.note = String(kept.note)
		place.tip = int(kept.tip)
		_set_glass(place, BarGlass.from_state(kept.glass) if not (kept.glass as Dictionary).is_empty() else null)
		if place.state == "served": # The player went to another floor.
			_finish(place)
		_show_left(place)
		if _hiding:
			_raid(true)
		_prompt(place)
