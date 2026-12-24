class_name RestCartsCheese
extends RestCartsTrolley
## The cheese trolley. Under its glass roll top are ten cheeses. Take the right knife, choose
## three to five, and they go round the plate from the top, clockwise. They should go from
## mild to strong. The plate leaves as the cheese course.

const LONG := 1.46
const DEEP := 0.8
const MARBLE := TOP + 0.024
const DOME := Vector3(0, TOP + 0.022, -0.13)
const DOME_WIDE := 0.25
const DISH := Vector3(0, TOP, 0.262)
const LEAST := 3
const MOST := 5
const WEDGES := 5 # Before somebody has to bring another.
const WEDGE := 17.0 # Degrees.
## From left to right, the back row and then the front. They stand in no order, on purpose.
const ROWS: Array[String] = ["comte", "roquefort", "valencay", "mimolette", "morbier", "livarot", "brie", "epoisses", "brillat", "reblochon"]
const KNIVES: Array[String] = ["long", "open", "wire", "spoon"]

var picks: Array[String] = []
var clean: Array[bool] = []
## How many wedges are gone from each cheese.
var gone: Dictionary[String, int] = {}
var knife := ""
var is_open := false

var _lid: Node3D
var _lid_handle: Interactable
var _drawn: Dictionary[String, MeshInstance3D] = {}
var _places: Dictionary[String, Vector3] = {}
var _tools: Dictionary[String, Node3D] = {}
var _wedges: Array[Node3D] = []
var _facts: Dictionary = {}


func _ready() -> void:
	remember()
	_set_up(LONG, DEEP)
	_facts = Building.read_json(RestCartsDishCheese.FACTS)
	paper("restaurant_carts/cheese", Vector3(-0.3, 0.545, DEEP / 2.0 + 0.012))
	await FloorManager.breathe(self)
	for i: int in ROWS.size():
		_add_cheese(ROWS[i], Vector3((i % 5 - 2) * 0.252, MARBLE, -0.262 if i < 5 else -0.018))
		await FloorManager.breathe(self)
	_add_lid()
	_add_tools()
	_add_station("Choose the cheese", Vector3(1.3, 0.4, 0.62), Vector3(0, TOP + 0.2, 0.06), Vector3(0, 1.7, 0.94), Vector3(0, 0.88, 0.04), 60.0)
	for id: String in ROWS:
		var facts: Dictionary = RestCartsDishCheese.cheeses()[id]
		thing(id, facts.name, _drawn[id], _places[id] + Vector3(0, 0.05, 0), Vector2(0.23, 0.15))
	for id: String in KNIVES:
		thing(id, _facts.knives[id].name, _tools[id], _tools[id].position + Vector3(0, 0.02, 0), Vector2(0.085, 0.2))
	var plate := pivot(DISH)
	RestDish._turned(plate, [Vector2(0, 0), Vector2(0.075, 0), Vector2(0.09, 0.006), Vector2(0.13, 0.016), Vector2(0.131, 0.019), Vector2(0.088, 0.011), Vector2(0, 0.009)], RestDish.PLATE)
	RestDish._turned(plate, [Vector2(0.116, 0.0158), Vector2(0.126, 0.0188)], RestDish.RIM)
	ball(0.004, Vector3(0, 0.0175, -0.121), RestCartsKit.GILT, plate) # Twelve o'clock.
	thing("dish", "The plate", plate, DISH + Vector3(0, 0.02, 0), Vector2(0.26, 0.13)).lift = 0.1
	_add_bread()
	Blocks.light_from_probes(self)
	_refresh()


# --- Building


func _add_cheese(id: String, at: Vector3) -> void:
	var facts: Dictionary = RestCartsDishCheese.cheeses()[id]
	var sits: Array = facts.get("sits", [0, 0])
	var node := part(null, at + Vector3(sits[0], 0.0045, sits[1]))
	node.visibility_range_end = 0.0
	_drawn[id] = node
	_places[id] = at
	gone[id] = 0
	if facts.get("boxed", false):
		part(RestCartsKit.turned([Vector2(0, 0), Vector2(0.078, 0), Vector2(0.08, 0.002), Vector2(0.08, 0.026), Vector2(0.077, 0.026), Vector2(0.076, 0.004), Vector2(0, 0.004)], Blocks.material("#d9b98a r0.8"), 28), at + Vector3(0, 0.0045, 0))
	else: # A mat of straw, or a vine leaf.
		part(RestCartsKit.turned([Vector2(0, 0), Vector2(0.112, 0), Vector2(0.113, 0.003), Vector2(0, 0.0042)], Blocks.material("#c9ae74 r0.95" if ROWS.find(id) % 2 == 0 else "#4d6b34 r0.7"), 20), at)
	# Its name, on a little china flag.
	var flag := pivot(at + Vector3(0.0, 0.0, 0.112))
	flag.rotation.x = -0.75
	part(Blocks.rounded_mesh(Vector3(0.098, 0.024, 0.003), 0.0014, RestCartsKit.CHINA), Vector3(0, 0.012, 0), flag)
	words(String(facts.name), 0.0145, Vector3(0, 0.012, 0.0019), Color("14565c"), "script", flag).visibility_range_end = 5.0


func _add_lid() -> void:
	_lid = pivot(DOME)
	var outer := PackedVector2Array()
	for i: int in 9:
		var angle := PI / 2.0 * i / 8.0
		outer.append(Vector2(cos(angle), sin(angle)) * (DOME_WIDE + 0.006))
	for i: int in range(8, -1, -1):
		var angle := PI / 2.0 * i / 8.0
		outer.append(Vector2(cos(angle), sin(angle)) * (DOME_WIDE + 0.0025))
	var glass := part(Shapes.prism(outer, LONG - 0.12, Blocks.material(RestCartsKit.FROST)), Vector3.ZERO, _lid)
	glass.rotation.y = -PI / 2.0
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var gilt := Blocks.material(RestCartsKit.GILT)
	var parts: Array = []
	for x: float in [-0.665, -0.33, 0.0, 0.33, 0.665]: # Ribs.
		var rib := PackedVector3Array()
		for i: int in 11:
			var angle := PI / 2.0 * i / 10.0
			rib.append(Vector3(x, sin(angle) * (DOME_WIDE + 0.006), cos(angle) * (DOME_WIDE + 0.006)))
		parts.append([Shapes.tube(rib, 0.0035, gilt, 6), Vector3.ZERO])
	parts.append([Shapes.tube(PackedVector3Array([Vector3(-0.665, 0.004, DOME_WIDE + 0.006), Vector3(0.665, 0.004, DOME_WIDE + 0.006)]), 0.006, gilt, 8), Vector3.ZERO])
	parts.append([Shapes.tube(RestCartsKit.bend([Vector3(-0.09, 0.05, DOME_WIDE + 0.0), Vector3(-0.06, 0.055, DOME_WIDE + 0.03), Vector3(0.06, 0.055, DOME_WIDE + 0.03), Vector3(0.09, 0.05, DOME_WIDE + 0.0)] as Array[Vector3], 4), 0.006, gilt, 8), Vector3.ZERO])
	part(RestCartsKit.gather(parts), Vector3.ZERO, _lid).visibility_range_end = 0.0


func _add_tools() -> void:
	var steel := Blocks.material(RestCartsKit.STEEL)
	var dark := Blocks.material(RestCartsKit.DARK)
	var gilt := Blocks.material(RestCartsKit.GILT)
	var meshes: Dictionary[String, Mesh] = {
		"long": RestCartsKit.gather([[Shapes.prism(PackedVector2Array([Vector2(-0.013, 0), Vector2(0.013, 0), Vector2(0.013, 0.13), Vector2(0.004, 0.145), Vector2(-0.013, 0.14)]), 0.002, steel), Vector3(0, 0.0, 0)]]),
		"open": RestCartsKit.gather([[Shapes.prism(PackedVector2Array([Vector2(-0.012, 0), Vector2(-0.004, 0), Vector2(-0.004, 0.035), Vector2(0.004, 0.035), Vector2(0.004, 0.0), Vector2(0.012, 0), Vector2(0.012, 0.115), Vector2(-0.002, 0.13), Vector2(0.002, 0.115), Vector2(-0.012, 0.105)]), 0.002, steel), Vector3.ZERO], [Blocks.box_mesh(Vector3(0.024, 0.006, 0.002), RestCartsKit.STEEL), Vector3(0, 0.003, 0)]]),
		"wire": RestCartsKit.gather([[Shapes.tube(RestCartsKit.bend([Vector3(0, 0, 0), Vector3(-0.03, 0.03, 0), Vector3(-0.034, 0.12, 0), Vector3(-0.026, 0.138, 0)] as Array[Vector3], 4), 0.0034, steel, 7), Vector3.ZERO], [Shapes.tube(RestCartsKit.bend([Vector3(0, 0, 0), Vector3(0.03, 0.03, 0), Vector3(0.034, 0.12, 0), Vector3(0.026, 0.138, 0)] as Array[Vector3], 4), 0.0034, steel, 7), Vector3.ZERO], [Shapes.tube(PackedVector3Array([Vector3(-0.03, 0.132, 0), Vector3(0.03, 0.132, 0)]), 0.0009, steel, 5), Vector3.ZERO]]),
		"spoon": RestCartsKit.gather([[Shapes.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, 0.075, 0)]), 0.003, steel, 7), Vector3.ZERO], [RestCartsKit.orb(Vector3(0.036, 0.056, 0.009), steel, 16), Vector3(0, 0.1, 0)]]),
	}
	var spots: Array[Vector3] = [Vector3(-0.29, 0, 0), Vector3(-0.2, 0, 0), Vector3(0.21, 0, 0), Vector3(0.3, 0, 0)]
	for i: int in KNIVES.size(): # They lie on the ledge, with their handles to the front.
		var tool := pivot(Vector3(spots[i].x, TOP + 0.009, 0.31))
		part(RestCartsKit.gather([[meshes[KNIVES[i]], RestCartsKit.set_at(Vector3.ZERO, Vector3(-90, 0, 0))], [RestCartsKit.orb(Vector3(0.017, 0.013, 0.08), dark, 12), Vector3(0, 0, 0.036)], [RestCartsKit.orb(Vector3(0.0185, 0.0145, 0.012), gilt, 10), Vector3(0, 0, 0.004)]]), Vector3.ZERO, tool)
		_tools[KNIVES[i]] = tool
	for x: float in [-0.245, 0.255]: # On two folded napkins.
		part(Blocks.rounded_mesh(Vector3(0.2, 0.004, 0.17), 0.0018, "#eee8da r0.95"), Vector3(x, TOP + 0.002, 0.29))


func _add_bread() -> void:
	var basket := pivot(Vector3(0.56, TOP, 0.24))
	var reed := Blocks.material("#a87a42 r0.85")
	var parts: Array = [[Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.07, 0), Vector2(0.09, 0.05), Vector2(0.093, 0.052), Vector2(0.087, 0.05), Vector2(0.068, 0.005), Vector2(0, 0.005)]), reed, 24, Vector2(1.25, 1)), Vector3.ZERO]]
	for i: int in 3:
		var hoop := PackedVector3Array()
		for j: int in 25:
			hoop.append(Vector3(cos(TAU * j / 24.0) * (0.076 + i * 0.0068) * 1.25, 0.012 + i * 0.018, sin(TAU * j / 24.0) * (0.076 + i * 0.0068)))
		parts.append([Shapes.tube(hoop, 0.0032, reed, 5), Vector3.ZERO])
	for i: int in 7:
		parts.append([_slice_of_bread(), RestCartsKit.set_at(Vector3(-0.07 + i * 0.023, 0.045, 0.004 * (i % 3)), Vector3(8 + i * 3, 72, 14))])
	part(RestCartsKit.gather(parts), Vector3.ZERO, basket)
	handle("Take some bread", Vector3(0.24, 0.12, 0.19), Vector3(0.6, TOP + 0.07, 0.3), func(player: Player) -> void:
		var made := Held.new(&"bread", "Slice of baguette", Vector3(0.07, 0.03, 0.07))
		made.verb = "Eat"
		var mesh := MeshInstance3D.new()
		mesh.mesh = _slice_of_bread()
		mesh.transform = RestCartsKit.set_at(Vector3(0, 0.012, 0), Vector3(-90, 0, 0))
		made.add_child(mesh)
		made.on_use = func(who: Player) -> void:
			sound("bite", Vector3.ZERO, -8.0)
			Captions.say(self, "Crisp. Baked twice a day, for nobody.")
			Hands.of(who).discard()
		Hands.of(player).take(made))
	var fruit := pivot(Vector3(-0.56, TOP, 0.255))
	parts = [[RestCartsKit.turned([Vector2(0, 0), Vector2(0.04, 0), Vector2(0.042, 0.005), Vector2(0.016, 0.014), Vector2(0.016, 0.03), Vector2(0.09, 0.044), Vector2(0.093, 0.048), Vector2(0.088, 0.047), Vector2(0, 0.036)], Blocks.material(RestCartsKit.SILVER), 28), Vector3.ZERO]]
	var grape := Blocks.material("#3c1a3c r0.25")
	for i: int in 44:
		var ring := 0 if i < 20 else 1 if i < 34 else 2
		var turn := i * 2.399
		var far: float = [0.052, 0.036, 0.018][ring] * sqrt(0.12 + 0.88 * fposmod(i * 0.618, 1.0))
		parts.append([RestCartsKit.orb(Vector3(0.02, 0.022, 0.02), grape, 8), Vector3(cos(turn) * far, 0.053 + ring * 0.015, sin(turn) * far)])
	parts.append([Shapes.tube(PackedVector3Array([Vector3(0, 0.08, 0), Vector3(0.012, 0.105, 0.004), Vector3(0.03, 0.112, 0)]), 0.002, Blocks.material("#6a5a2c r0.8"), 5), Vector3.ZERO])
	part(RestCartsKit.gather(parts), Vector3.ZERO, fruit)
	handle("Eat a grape", Vector3(0.22, 0.13, 0.19), Vector3(-0.6, TOP + 0.07, 0.3), func(_player: Player) -> void:
		sound("bite", Vector3(-0.56, TOP, 0.255), -14.0, 1.4)
		Captions.say(self, ["Cold and sweet.", "No seeds. Somebody took them out.", "You count them. One fewer, then not."].pick_random()))


static func _slice_of_bread() -> Mesh:
	return RestCartsKit.cached("bread slice", func() -> Mesh: return RestCartsKit.gather([
		[Shapes.lathe(PackedVector2Array([Vector2(0.029, -0.0065), Vector2(0.0315, -0.004), Vector2(0.0315, 0.004), Vector2(0.029, 0.0065)]), RestCartsKit.food("bread"), 18, Vector2(1, 0.8)), RestCartsKit.set_at(Vector3.ZERO, Vector3(90, 0, 0))],
		[Shapes.lathe(PackedVector2Array([Vector2(0, -0.0065), Vector2(0.0292, -0.0065), Vector2(0.0292, 0.0065), Vector2(0, 0.0065)]), RestCartsKit.food("crumb"), 18, Vector2(1, 0.8)), RestCartsKit.set_at(Vector3.ZERO, Vector3(90, 0, 0))]]))


# --- What it remembers


func _state() -> Dictionary:
	return {"picks": picks.duplicate(), "clean": clean.duplicate(), "gone": gone.duplicate(), "knife": knife}


func _take_state(saved: Dictionary) -> void:
	picks.clear()
	clean.clear()
	for id: String in saved.get("picks", []):
		if RestCartsDishCheese.cheeses().has(id):
			picks.append(id)
	for one: bool in saved.get("clean", []):
		clean.append(one)
	clean.resize(picks.size())
	var cuts: Dictionary = saved.get("gone", {})
	for id: String in ROWS:
		gone[id] = int(cuts.get(id, 0))
	knife = String(saved.get("knife", ""))
	_refresh()


# --- Using it


func _started() -> void:
	open(true)
	_station.say_hint("Take a knife, then point and cut. Mild first, clockwise from the top.   [Q]  Step back")


func _stopped() -> void:
	open.call_deferred(false)
	# A cheese that is nearly gone is replaced, by nobody, once nobody looks.
	var restaurant := Personne.of(self)
	for id: String in ROWS:
		if gone[id] >= WEDGES and restaurant != null:
			restaurant.when_unseen(self, _places[id], func() -> void:
				if not _station.in_use() and gone[id] >= WEDGES:
					gone[id] = 0
					_draw_cheese(id))


func open(now: bool) -> void:
	if now == is_open or not is_inside_tree():
		return
	is_open = now
	sound("restaurant_carts_rolltop", DOME + Vector3(0, 0.2, 0), -6.0, 1.0 if now else 0.92)
	create_tween().tween_property(_lid, "rotation:x", -1.52 if now else 0.0, 0.85).set_trans(Tween.TRANS_SINE)


func _is_there(which: Thing) -> bool:
	return true if _drawn.has(which.id) else super(which)


func _action_of(which: Thing) -> String:
	if _drawn.has(which.id):
		var facts: Dictionary = RestCartsDishCheese.cheeses()[which.id]
		if picks.size() >= MOST:
			return String(facts.about)
		if gone[which.id] >= WEDGES:
			return "Only the rind is left"
		return String(facts.about) + ("" if knife.is_empty() else "\nCut some")
	if _tools.has(which.id):
		return "In your hand" if which.id == knife else String(_facts.knives[which.id]["for"])
	if picks.is_empty():
		return "Empty. Three to five would be polite"
	return "Take the plate" if picks.size() >= LEAST else "%s more, at least" % ["", "One", "Two"][LEAST - picks.size()]


func _press(which: Thing) -> void:
	if _tools.has(which.id):
		_take_knife("" if knife == which.id else which.id)
	elif _drawn.has(which.id):
		_cut(which.id)
	elif picks.size() >= LEAST:
		_serve()
	elif not picks.is_empty():
		Captions.say(self, "Three at least. This is a course, not an opinion.")


func _take_knife(id: String) -> void:
	knife = id
	sound("hotel_silver", Vector3(0, TOP, 0.3), -14.0, randf_range(0.95, 1.1))
	_show_knives()


func _cut(id: String) -> void:
	var facts: Dictionary = RestCartsDishCheese.cheeses()[id]
	if knife.is_empty():
		Captions.say(self, String(facts.remark))
		return
	if picks.size() >= MOST:
		Captions.say(self, "Five is a plate. Six is a siege.")
		return
	if gone[id] >= WEDGES:
		Captions.say(self, "Leave that for the kitchen cat.")
		return
	var right := String(facts.knife) == knife
	picks.append(id)
	clean.append(right)
	gone[id] += 1
	var tool := _tools[knife]
	var home := find(knife).home
	var over := RestCartsKit.set_at(_places[id] + Vector3(0, 0.13, 0.12), Vector3(-28, 0, 0))
	var down := RestCartsKit.set_at(_places[id] + Vector3(0, 0.055, 0.1), Vector3(12, 0, 0))
	_pause = 1.0
	var tween := create_tween()
	tween.tween_property(tool, "transform", over, 0.28).set_trans(Tween.TRANS_SINE)
	tween.tween_property(tool, "transform", down, 0.2 if right else 0.4).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(func() -> void:
		sound("restaurant_carts_cut" if String(facts.knife) != "spoon" else "restaurant_carts_plop", _places[id], -7.0, randf_range(0.92, 1.08) * (1.0 if right else 0.7))
		_draw_cheese(id)
		_draw_plate(id))
	tween.tween_property(tool, "transform", home.translated(Vector3(0, 0.03, 0)), 0.3).set_trans(Tween.TRANS_SINE)
	Captions.say(self, String(facts.remark) if right else "It drags. That is not the knife for %s." % facts.name)


## Draws the wedges on the plate. The last one flies there from its cheese.
func _draw_plate(newest := "") -> void:
	for old: Node3D in _wedges:
		old.queue_free()
	_wedges.clear()
	for i: int in picks.size():
		var wedge := RestCartsDishCheese.portion(picks[i])
		add_child(wedge)
		var there := RestCartsDishCheese.place(i, MOST if picks.size() < MOST else picks.size())
		there.origin += DISH
		wedge.transform = there
		_wedges.append(wedge)
		if i == picks.size() - 1 and not newest.is_empty():
			wedge.position = _places[newest] + Vector3(0, 0.03, 0.05)
			fly(wedge, there, 0.5, 0.1)
	if not newest.is_empty() and picks.size() == LEAST:
		_station.say_hint("Take the plate, or add up to two more.   [Q]  Step back")


func _draw_cheese(id: String) -> void:
	var facts: Dictionary = RestCartsDishCheese.cheeses()[id]
	var missing := float(facts.gone) + gone[id] * (WEDGE if float(facts.gone) < 200.0 else 9.0)
	var key := "cheese %s %d" % [id, gone[id]]
	if facts.get("boxed", false):
		_drawn[id].mesh = RestCartsKit.cached(key, func() -> Mesh: # Each spoonful leaves a hollow that fills again, almost.
			var points := RestCartsDishCheese.outline(id)
			for i: int in points.size():
				points[i].y *= 1.0 - 0.11 * gone[id]
			return RestCartsKit.cut(points, 0.0, 360.0, RestCartsDishCheese.skin(id), RestCartsDishCheese.inside(id)))
		return
	_drawn[id].mesh = RestCartsKit.cached(key, func() -> Mesh:
		return RestCartsKit.cut(RestCartsDishCheese.outline(id), missing / 2.0, 360.0 - missing / 2.0, RestCartsDishCheese.skin(id), RestCartsDishCheese.inside(id), bool(facts.get("square", false))))


func _show_knives() -> void:
	for id: String in KNIVES:
		var home := find(id).home if find(id) != null else _tools[id].transform
		_tools[id].transform = home.translated(Vector3(0, 0.03 if id == knife else 0.0, 0))


func _refresh() -> void:
	for id: String in ROWS:
		_draw_cheese(id)
	_draw_plate()
	_show_knives()


func _serve() -> void:
	var player := _station.player
	var plain: Array = []
	for id: String in picks:
		plain.append(id)
	var made := RestDish.held("cheese", RestCartsDishCheese.judge(picks, clean), {"picks": plain})
	picks.clear()
	clean.clear()
	_draw_plate()
	sound("hotel_china", DISH, -8.0)
	fact("cheese_chosen")
	if player != null:
		_station.leave()
		Hands.of(player).take(made)
	else:
		made.free()


## Goes to a moment of the work, for pictures. See data/views.json.
func moment(which: String) -> void:
	_lid.rotation.x = -1.52
	if which == "plate":
		picks = ["brillat", "comte", "brie", "morbier", "roquefort"]
		clean = [true, true, true, true, true]
		knife = "wire"
		for id: String in picks:
			gone[id] = 2
		_look(Vector3(0, 1.34, 0.72), Vector3(0, 0.86, 0.16))
		_station.view.transform = _eye_at
	_refresh()
	_point_at(find("dish" if which == "plate" else "roquefort"))
