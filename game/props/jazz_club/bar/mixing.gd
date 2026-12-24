class_name LullBarMixing
extends "res://game/props/bowling/bar_mixing.gd"
## Where Sal mixed drinks. It works as the bowling lounge's bar does, with the Lull's own shelf: two rows of bottles,
## a row of tools and garnishes, the recipe cards and the slip on top of the spike. What is made goes on a tray.
## In a raid it is gone, and the soda fountain (soda.gd) stands in its place.

const PLACES := [Vector3(-0.42, 0.172, -0.225), Vector3(-0.42, 0.012, -0.105)] # Where each row of bottles starts.
const STEP := 0.105

var _slip: Node3D
var _slip_words: Label3D
var _slip_table: Label3D
var _own: Dictionary = {} # What the player's own gin was when its bottle was set out.
var _own_things: Array[Node3D] = []


func _ready() -> void:
	super()
	var club := Lull.of(self)
	if club != null:
		club.raided.connect(_hide_or_show)
		club.restored.connect(_set_out_own)
		club.news.connect(func(_what: StringName, _about: Dictionary) -> void: _set_out_own())
		_hide_or_show(club.hiding)
	else:
		_hide_or_show(false)


## True while the thing this belongs to is the one on show.
func _belongs(hiding: bool) -> bool:
	return not hiding


func _hide_or_show(hiding: bool) -> void:
	var here := _belongs(hiding)
	if not here and station_view.in_use():
		station_view.leave()
	visible = here
	station_view.enabled = here
	station_view.collision_layer = Interactable.LAYER if here else 0


func _lay_out() -> void:
	var bottles := _bottles()
	var half := ceili(bottles.size() / 2.0)
	for i: int in bottles.size():
		_stand_bottle(bottles[i], i / half, i % half)
	_card = pivot(Vector3(-0.7, 0.0, 0.02))
	_make_card()
	_add_thing("card", "Next card", _card, 0.33, 2)
	_set_out_tools()
	_make_slip()
	_add_thing("slip", "Next slip", _slip, 0.24, 2)


func _stand_bottle(entry: Dictionary, row: int, place: int) -> Node3D:
	var stand := pivot(PLACES[row] + Vector3(place * STEP, 0, 0))
	stand.add_child(LullBarStock.bottle(entry.shape, Color(String(entry.glass)), int(entry.label)))
	if entry.shape == "siphon":
		_dress_siphon(stand)
		BarMesh.merge(stand)
	_add_thing(entry.id, entry.name, stand, _bottle_height(entry.shape), row)
	return stand


func _set_out_tools() -> void:
	var bucket := _make_bucket()
	bucket.position = Vector3(-0.53, 0.012, 0.05)
	_add_thing("ice", "Ice", bucket, 0.13, 2)
	var at := -0.41
	for id: String in _garnishes():
		_add_thing(id, String(_garnish_names()[id]).capitalize(), _dish(Vector3(at, 0.012, 0.05), id), 0.05, 2)
		at += 0.088
	_add_thing("spoon", "Stir", _make_spoon(), 0.24, 2)
	var tin := pivot(Vector3(0.135, 0.012, 0.045))
	_make_tin(tin)
	BarMesh.merge(tin)
	_add_thing("tin", "Shake", tin, 0.17, 2)
	_set_out_glasses([0.245, 0.345, 0.435, 0.515])


func _set_out_glasses(places: Array) -> void:
	var kinds := _glasses().keys()
	for i: int in kinds.size():
		var glass := BarGlass.make(kinds[i])
		glass.position = Vector3(places[i], 0.012, 0.045)
		add_child(glass)
		_add_thing(kinds[i], String(_glasses()[kinds[i]]).capitalize(), glass, BarGlass.height_of(kinds[i]), 2)


func _make_spoon() -> Node3D:
	var before := get_child_count()
	var spoon := super()
	for i: int in range(before, get_child_count()): # The tumbler it stands in, and the spoon.
		(get_child(i) as Node3D).position.x = 0.045
	return spoon


func _dish(at: Vector3, id: String) -> Node3D:
	if id == "cherry":
		return _make_dish(at, id)
	var stand := pivot(at)
	var bowl := part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.03, 0.004), Vector2(0.041, 0.03), Vector2(0.0395, 0.0305), Vector2(0.028, 0.007), Vector2(0, 0.006)]), null, 24), Vector3.ZERO, stand)
	bowl.material_override = BarGlass.clear_glass()
	for i: int in 5:
		var bit: Node3D = BarGlass.lemon_wheel("lime") if id == "lime" else HotelGlass.garnish(id)
		bit.position = Vector3(cos(i * 2.4) * 0.013 * minf(i, 1), 0.014 + i * 0.005, sin(i * 2.4) * 0.013 * minf(i, 1))
		bit.rotation = Vector3(-1.35 if id in ["lime", "orange"] else 0.2 * i, i * 1.4, 0.0)
		stand.add_child(bit)
	return stand


## A clip on a copper foot, with the slip from the top of the spike in it.
func _make_slip() -> void:
	_slip = pivot(Vector3(0.665, 0.0, 0.03))
	_slip.rotation.y = -0.35
	lathe([Vector2(0, 0), Vector2(0.04, 0), Vector2(0.042, 0.005), Vector2(0.008, 0.014), Vector2(0, 0.014)], Vector3(0, 0.012, 0), "#c77a55 r0.3 m0.9", _slip)
	var lean := pivot(Vector3(0, 0.022, 0), _slip)
	lean.rotation.x = -0.25
	box(Vector3(0.15, 0.2, 0.001), Vector3(0, 0.105, 0), "#ece2c4 r0.9 g0.06", lean)
	rounded(Vector3(0.05, 0.022, 0.008), 0.003, Vector3(0, 0.2, 0.001), "#c77a55 r0.3 m0.9", lean)
	_slip_table = words("", 0.021, Vector3(0, 0.172, 0.0015), Color("b4532f"), "typed", lean)
	_slip_words = words("", 0.0185, Vector3(0, 0.09, 0.0015), Color("1f2a52"), "hand", lean)
	_slip_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_slip_words.width = 0.134 / _slip_words.pixel_size
	_slip_words.line_spacing = -10.0


func _service() -> LullBarService:
	return get_tree().get_first_node_in_group(LullBarService.GROUP) as LullBarService if is_inside_tree() else null


func _show_slip() -> void:
	var spike := _service()
	var top: Dictionary = spike.top_slip() if spike != null else {}
	_slip_table.text = String(top.get("place", "")).to_upper()
	_slip_words.text = String(top.get("says", "Nobody is asking for anything."))


func _act() -> void:
	if _things[_chosen].id == "slip" and not _busy and _pouring.is_empty():
		var spike := _service()
		if spike != null:
			spike.next_slip()
		sound("page", _slip.position, -14.0, 1.2)
		_show_slip()
		_describe()
		return
	super()


func _start() -> void:
	_set_out_own()
	_show_slip()
	super()


## The gin from the cellar gets a place at the end of the front row, with its own name on the bottle.
func _set_out_own() -> void:
	var club := Lull.of(self)
	if club == null or not _belongs(false):
		return
	var kept: Variant = (club.memory.get("cellar", {}) as Dictionary).get("bottle")
	if not kept is Dictionary or (kept as Dictionary).is_empty() or kept == _own:
		return
	_own = (kept as Dictionary).duplicate(true)
	for i: int in range(_things.size() - 1, -1, -1):
		if _things[i].id == "own":
			(_things[i].node as Node).queue_free()
			_things.remove_at(i)
			_chosen = mini(_chosen, _things.size() - 1)
	var entry: Dictionary = LullBarDrinks.bottle("own").duplicate()
	entry.name = String(_own.get("name", entry.name))
	var tint := Color.from_string(String(_own.get("color", "")), Color(String(entry.tint)))
	entry.glass = tint.lerp(Color("a9c8c0"), 0.35).to_html(false)
	var stand := _stand_bottle(entry, 1, 8)
	var name_on := words(entry.name, 0.012, Vector3(0, 0.07, 0.0425), Color("26304a"), "hand", stand)
	name_on.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_on.width = 0.058 / name_on.pixel_size
	name_on.line_spacing = -8.0


func _bottles() -> Array:
	return LullBarDrinks.data().bottles


func _bottle(id: String) -> Dictionary:
	if id == "own" and not _own.is_empty():
		var mine: Dictionary = LullBarDrinks.bottle(id).duplicate()
		mine.tint = Color.from_string(String(_own.get("color", "")), Color(String(mine.tint))).to_html(false)
		return mine
	return LullBarDrinks.bottle(id) if _holds(id) else {}


func _holds(id: String) -> bool:
	return _bottles().any(func(entry: Dictionary) -> bool: return entry.id == id)


func _bottle_height(shape: String) -> float:
	return LullBarStock.tall(shape)


func _recipes() -> Array:
	return LullBarDrinks.data().recipes


func _glasses() -> Dictionary:
	return LullBarDrinks.data().glasses


func _garnish_names() -> Dictionary:
	return LullBarDrinks.data().garnishes


func _garnishes() -> Array:
	return _garnish_names().keys()


func _judge(made: Dictionary) -> Dictionary:
	return LullBarDrinks.judge(made)


func _made() -> Array:
	return LullBarDrinks.memory(self).get("made", [])


func _remember(id: String) -> void:
	var list := LullBarDrinks.memory(self).get_or_add("made", []) as Array
	if id not in list:
		list.append(id)


func _card_text() -> String:
	return "jazz_bar/recipes"


func _first() -> String:
	return "gin"


func _hand_over(player: Player, glass: BarGlass, result: Dictionary) -> void:
	LullBarDrinks.serve(player, {"glass": glass, "id": result.id, "name": result.name, "taste": result.taste, "tastes": LullBarDrinks.tastes(mix), "sips": 0})
	if not (mix.parts as Dictionary).is_empty():
		Lull.mark(self, "drink")


func _choose_other_row(way: int) -> void:
	var from := _things[_chosen]
	var best := ""
	var nearest := INF
	for thing: Dictionary in _things:
		var away := absf((thing.home as Transform3D).origin.x - (from.home as Transform3D).origin.x)
		if int(thing.row) == int(from.row) + way and away < nearest:
			nearest = away
			best = thing.id
	if not best.is_empty():
		choose(best)


func _make_station() -> PropStation:
	var made := station("Mix a drink", "", Vector3(1.5, 0.5, 0.56), Vector3(0, 0.24, 0), Vector3(0, 0.74, 0.86), Vector3(0, 0.13, -0.05))
	made.field_of_view = 54.0
	return made
