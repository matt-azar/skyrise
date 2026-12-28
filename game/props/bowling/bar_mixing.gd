extends Prop
## Where drinks are made. The mat, the dishes and the bottles stand on the bar, and the bartender's side is +Z.
##
## Things go into the mixing glass, or straight into a drinking glass once one has been set out. Choosing a glass
## while the mixing glass has something in it strains the drink. Choosing it again picks the drink up.

const WORK := Vector3(-0.045, 0.012, 0.185) # Where the mixing glass stands.
const OUT := Vector3(0.105, 0.012, 0.185) # And the glass it is strained into.
const POUR := 1.15 # Ounces a second.
const DASH := 0.25 # The least a bottle gives.
const MOST_ICE := 4
const CARD := "bowling_bar/recipes"
const BRASS := "#b08a3c r0.28 m1"

var station_view: PropStation
var mix: Dictionary = {}

var _things: Array[Dictionary] = [] # id, node, home, tall, row
var _chosen := 0
var _vessel: BarGlass
var _glass: BarGlass
var _poured := 0.0 # From the bottle in hand.
var _pouring := "" # Its id, from lifting it to setting it back.
var _tip := 0.0 # How far it is tipped, 0 to 1.
var _mouse := false
var _busy := false
var _ring: MeshInstance3D
var _name_tag: Label3D
var _stream: MeshInstance3D
var _stream_paint: StandardMaterial3D
var _puddle: MeshInstance3D
var _gurgle: AudioStreamPlayer3D
var _spritz: AudioStreamPlayer3D
var _card: Node3D
var _sheet: SubViewport
var _page := 0


func _ready() -> void:
	_lay_out()
	_ring = part(Shapes.lathe(PackedVector2Array([Vector2(0.055, 0), Vector2(0.05, 0.0014), Vector2(0.047, 0)]), Blocks.material("#ffb469 g0.7"), 32), Vector3.ZERO)
	_name_tag = words("", 0.017, Vector3.ZERO, Color("ffe2b8"), "sign")
	_name_tag.outline_size = 14
	_name_tag.outline_modulate = Color("1a1210")
	_name_tag.no_depth_test = true
	_name_tag.render_priority = 10
	_name_tag.outline_render_priority = 9
	_stream = cylinder(0.0028, 1.0, Vector3.ZERO, "#ffffff")
	_stream_paint = StandardMaterial3D.new()
	_stream_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_stream_paint.roughness = 0.08
	_stream.material_override = _stream_paint
	_puddle = cylinder(0.07, 0.0012, WORK, "#d8d0c0 r0.05 a0.35")
	_gurgle = loop("loop_bowling_bar_pour", WORK, -8.0, 9.0)
	_spritz = loop("loop_bowling_bar_siphon", WORK, -10.0, 9.0)
	station_view = _make_station()
	station_view.wants_mouse = true
	station_view.began.connect(_start)
	station_view.finished.connect(_stop)
	station_view.pressed.connect(_on_pressed)
	for node: Node3D in [_ring, _name_tag, _stream, _puddle]:
		node.hide()
	_vessel = BarGlass.make("mixing")
	_vessel.position = WORK
	add_child(_vessel)
	_clear_mix()
	set_process(false)


func _lay_out() -> void:
	var bottles: Array = _bottles()
	for i: int in bottles.size():
		var entry: Dictionary = bottles[i]
		var stand := pivot(Vector3((i - (bottles.size() - 1) / 2.0) * 0.122, 0.012, -0.12))
		stand.add_child(BarDrinks.one_bottle(entry.shape, Color(String(entry.glass)), int(entry.label), 0.8, 0.25))
		if entry.shape == "siphon":
			_dress_siphon(stand)
			BarMesh.merge(stand)
		_add_thing(entry.id, entry.name, stand, _bottle_height(entry.shape), 0)
	_card = pivot(Vector3(-0.66, 0.0, 0.03))
	_make_card()
	_add_thing("card", "Next card", _card, 0.33, 1)
	_add_thing("ice", "Ice", _make_bucket(), 0.13, 1)
	_add_thing("lemon", "Lemon", _make_dish(Vector3(-0.335, 0.012, 0.05), "lemon"), 0.05, 1)
	_add_thing("cherry", "Cherry", _make_dish(Vector3(-0.225, 0.012, 0.05), "cherry"), 0.05, 1)
	_add_thing("spoon", "Stir", _make_spoon(), 0.24, 1)
	var tin := pivot(Vector3(0.235, 0.012, 0.045))
	_make_tin(tin)
	BarMesh.merge(tin)
	_add_thing("tin", "Shake", tin, 0.17, 1)
	var names: Dictionary = _glasses()
	var at := 0.345
	for kind: String in names:
		var glass := BarGlass.make(kind)
		glass.position = Vector3(at, 0.012, 0.045)
		add_child(glass)
		at += 0.112
		_add_thing(kind, String(names[kind]).capitalize(), glass, BarGlass.height_of(kind), 1)


func _add_thing(id: String, title: String, node: Node3D, tall: float, row: int) -> void:
	_things.append({"id": id, "title": title, "node": node, "home": node.transform, "tall": tall, "row": row})


func _thing(id: String) -> Dictionary:
	for thing: Dictionary in _things:
		if thing.id == id:
			return thing
	return {}


## Picks something by its id, as the mouse or the keys would.
func choose(id: String) -> void:
	for i: int in _things.size():
		if _things[i].id == id and i != _chosen:
			_chosen = i
			sound("click", _things[i].node.position, -30.0, 1.6)
	_describe()


func _start() -> void:
	_mouse = false
	set_process(true)
	_ring.show()
	_name_tag.show()
	_clear_mix()
	choose(_first())


func _stop() -> void:
	set_process(false)
	for node: Node3D in [_ring, _name_tag, _stream, _puddle]:
		node.hide()
	_gurgle.stop()
	_spritz.stop()
	_pouring = ""
	for thing: Dictionary in _things:
		(thing.node as Node3D).transform = thing.home
	if _glass != null and is_inside_tree() and (_glass.total() > 0.1 or _glass.ice + _glass.cherries > 0):
		_take()
	_clear_mix()


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_point_at((event as InputEventMouseMotion).position)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_mouse = event.is_pressed()
		if _mouse:
			_point_at((event as InputEventMouseButton).position)
			_act()
	elif event.is_action_pressed(&"fire"):
		_act()
	elif event.is_action_pressed(&"extra"):
		if not _busy and _pouring.is_empty() and (_vessel.total() + _vessel.ice > 0 or _glass != null):
			sound("splat", WORK, -14.0, 1.4)
			_clear_mix()
			_describe()
	else:
		var step := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
		var over := int(event.is_action_pressed(&"back")) - int(event.is_action_pressed(&"forward"))
		if step != 0:
			var row: int = _things[_chosen].row
			var i := posmod(_chosen + step, _things.size())
			while _things[i].row != row:
				i = posmod(i + step, _things.size())
			choose(_things[i].id)
		elif over != 0:
			_choose_other_row(over)


func _choose_other_row(_way: int) -> void:
	var from := _things[_chosen]
	var best := ""
	var nearest := INF
	for thing: Dictionary in _things:
		var away := absf((thing.home as Transform3D).origin.x - (from.home as Transform3D).origin.x)
		if thing.row != from.row and away < nearest:
			nearest = away
			best = thing.id
	choose(best)


func _point_at(at: Vector2) -> void:
	if not _pouring.is_empty() or _busy:
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var best := ""
	var nearest := get_viewport().get_visible_rect().size.y * 0.13
	for thing: Dictionary in _things:
		var foot := to_global((thing.home as Transform3D).origin)
		var low := camera.unproject_position(foot)
		var high := camera.unproject_position(foot + global_basis.y * float(thing.tall))
		var away := at.distance_to(Geometry2D.get_closest_point_to_segment(at, low, high))
		if away < nearest:
			nearest = away
			best = thing.id
	if not best.is_empty() and best != _things[_chosen].id:
		choose(best)


## Where things go now: the glass if one is out, or else the mixing glass.
func _target() -> BarGlass:
	return _glass if _glass != null else _vessel


func _clear_mix() -> void:
	mix = {"parts": {}, "method": "build", "glass": "", "garnish": {}, "ice": false, "order": []}
	_vessel.empty()
	_vessel.show()
	_puddle.hide()
	if _glass != null:
		_glass.queue_free()
		_glass = null


func _act() -> void:
	if _busy or not _pouring.is_empty():
		return
	var id: String = _things[_chosen].id
	var target := _target()
	if not _bottle(id).is_empty():
		_pouring = id
		_poured = 0.0
		return
	if _garnishes().has(id):
		_add_garnish(id)
		_describe()
		return
	match id:
		"card":
			_page = (_page + 1) % _recipes().size()
			sound("page", _card.position, -12.0)
			_draw_card()
		"ice":
			if target.ice >= MOST_ICE or target.room_left() < BarGlass.CUBE_OUNCES:
				Captions.say(self, "No room for more.")
			else:
				target.add_ice()
				mix.ice = true
				sound("ice_drop", target.position, -10.0, randf_range(0.95, 1.2))
		"spoon":
			if target.total() > 0.0:
				_stir(target)
			else:
				Captions.say(self, "Nothing to stir yet.")
		"tin":
			if _glass != null:
				Captions.say(self, "Shake it before it goes in the glass.")
			elif _vessel.total() > 0.0:
				_shake()
			else:
				Captions.say(self, "Nothing to shake yet.")
		_:
			_use_glass(id)
	_describe()


func _add_garnish(id: String) -> void:
	if _glass == null:
		Captions.say(self, "It goes on last. Pick a glass first.")
	elif int((mix.garnish as Dictionary).get(id, 0)) < 3:
		_glass.add_garnish(id)
		mix.garnish[id] = int((mix.garnish as Dictionary).get(id, 0)) + 1
		sound("bowling_bar_clink", _glass.position, -22.0, 1.5)


func _use_glass(kind: String) -> void:
	if _glass != null and _glass.total() > 0.1:
		station_view.leave()
		return
	if _glass != null:
		_glass.queue_free()
		_glass = null
	_glass = BarGlass.make(kind)
	_glass.position = OUT
	add_child(_glass)
	mix.glass = kind
	mix.garnish = {}
	sound("bowling_bar_set", OUT, -12.0)
	if _vessel.total() > 0.0:
		_strain()
	else:
		_vessel.hide()
		_vessel.empty()
		mix.ice = false


## Tips the mixing glass over the drinking glass. The ice only follows into a glass that is served over ice.
func _strain() -> void:
	_busy = true
	if mix.method == "build":
		mix.method = "dump"
	var into := _glass
	for i: int in (0 if into.kind == "coupe" else mini(_vessel.ice, 4)):
		into.add_ice()
	var all := _vessel.blended()
	var look := _look_of_right_one()
	if not look.is_empty():
		all.tint = Color(String(look.tint)).lerp(all.tint as Color, 0.15)
		all.stops = look.stops
	var start := _vessel.position
	var tall := BarGlass.height_of("mixing")
	var turn := Basis(Vector3.BACK, -1.75)
	var mouth := into.position + Vector3(-0.012, BarGlass.height_of(into.kind) + 0.035, 0)
	var over := mouth - turn * Vector3(0.042, tall, 0)
	var move := func(part_done: float) -> void:
		_vessel.position = start.lerp(over, part_done) + Vector3.UP * sin(part_done * PI) * 0.05
		_vessel.rotation.z = -1.75 * part_done
		_vessel.level_off()
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_method(move, 0.0, 1.0, 0.45)
	tween.tween_callback(_gurgle.play)
	var before := _vessel.total()
	tween.tween_method(func(left: float) -> void:
		var step := _vessel.sip(maxf(_vessel.total() - left, 0.0))
		into.pour(all.tint, all.stops, minf(step, into.room_left()))
		_show_stream(mouth, into, all.tint, all.stops), before, 0.0, 0.25 + before * 0.2)
	tween.tween_callback(func() -> void:
		_gurgle.stop()
		_stream.hide()
		_vessel.empty())
	tween.tween_method(move, 1.0, 0.0, 0.4)
	tween.tween_callback(func() -> void:
		_vessel.hide()
		_busy = false
		_describe())


## The tint of the recipe these parts belong to, so a right drink always looks its best.
func _look_of_right_one() -> Dictionary:
	for entry: Dictionary in _recipes():
		if entry.has("tint") and BarDrinks._same_parts(entry.parts, mix.parts):
			return entry
	return {}


func _stir(target: BarGlass) -> void:
	_busy = true
	mix.method = "stir"
	sound("bowling_bar_stir", target.position, -8.0)
	var spoon := _thing("spoon").node as Node3D
	var home: Transform3D = _thing("spoon").home
	var tween := create_tween()
	var over := Transform3D(Basis(Vector3.BACK, 0.12), target.position + Vector3(0.0, 0.02, 0))
	tween.tween_method(func(part_done: float) -> void: spoon.transform = home.interpolate_with(over, part_done).translated(Vector3.UP * sin(part_done * PI) * 0.16), 0.0, 1.0, 0.3)
	tween.tween_method(func(turn: float) -> void:
		spoon.position = over.origin + Vector3(cos(turn), 0, sin(turn)) * 0.014
		spoon.rotation = Vector3(-sin(turn) * 0.13, 0, cos(turn) * -0.13), 0.0, TAU * 5.0, 1.3)
	tween.parallel().tween_callback(func() -> void:
		target.stir()
		var look := _look_of_right_one()
		if not look.is_empty():
			target.bands[0].tint = Color(String(look.tint)).lerp(target.bands[0].tint as Color, 0.15)
			target.bands[0].stops = look.stops
			target.refresh()).set_delay(0.6)
	tween.tween_method(func(part_done: float) -> void: spoon.transform = over.interpolate_with(home, part_done).translated(Vector3.UP * sin(part_done * PI) * 0.16), 0.0, 1.0, 0.3)
	tween.tween_callback(func() -> void:
		_busy = false
		_describe())


func _shake() -> void:
	_busy = true
	mix.method = "shake"
	var tin := _thing("tin").node as Node3D
	var home: Transform3D = _thing("tin").home
	# Upside down over the mixing glass, then both go up together.
	var lid := Transform3D(Basis(Vector3.BACK, PI), WORK + Vector3(0, 0.245, 0))
	var up := Vector3(0, 0.17, 0.12)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_method(func(part_done: float) -> void:
		tin.position = home.origin.lerp(lid.origin, part_done) + Vector3.UP * sin(part_done * PI) * 0.12
		tin.rotation.z = PI * part_done, 0.0, 1.0, 0.35)
	tween.tween_callback(func() -> void:
		sound("bowling_bar_tin", WORK, -12.0)
		sound("bowling_bar_shake", WORK + up, -5.0))
	var both := func(at: Vector3, lean: float) -> void:
		var turn := Basis(Vector3.BACK, lean)
		_vessel.transform = Transform3D(turn, WORK + at)
		tin.transform = Transform3D(turn * lid.basis, WORK + at + turn * Vector3(0, 0.245, 0))
	tween.tween_method(func(part_done: float) -> void: both.call(up * part_done, 0.7 * part_done), 0.0, 1.0, 0.25)
	tween.tween_method(func(time: float) -> void: both.call(up + Vector3(0.6, 0.8, 0) * sin(time * TAU * 5.0) * 0.045, 0.7 + sin(time * TAU * 5.0 + 0.6) * 0.18), 0.0, 1.4, 1.4)
	tween.tween_callback(func() -> void:
		_vessel.stir()
		_vessel.foam = 0.004)
	tween.tween_method(func(part_done: float) -> void: both.call(up * part_done, 0.7 * part_done), 1.0, 0.0, 0.3)
	tween.tween_method(func(part_done: float) -> void:
		tin.position = home.origin.lerp(lid.origin, part_done) + Vector3.UP * sin(part_done * PI) * 0.12
		tin.rotation.z = PI * part_done, 1.0, 0.0, 0.35)
	tween.tween_callback(func() -> void:
		tin.transform = home
		_vessel.transform = Transform3D(Basis.IDENTITY, WORK)
		_busy = false
		_describe())


func _process(delta: float) -> void:
	if not station_view.in_use():
		return
	var thing := _things[_chosen]
	var node := thing.node as Node3D
	var ground: Vector3 = (thing.home as Transform3D).origin
	_ring.position = Vector3(ground.x, 0.013, ground.z)
	_ring.scale = Vector3.ONE * (1.35 if thing.id == "ice" else 1.0)
	_name_tag.position = ground + Vector3(0, float(thing.tall) + 0.03, 0.02)
	_name_tag.rotation.x = -0.55
	for other: Dictionary in _things: # What is chosen stands a little forward.
		if other.id != _pouring and not _busy:
			var home: Transform3D = other.home
			var wanted := home.origin + (Vector3(0, 0.006, 0.012) if other.id == thing.id and other.id != "card" else Vector3.ZERO)
			(other.node as Node3D).position = (other.node as Node3D).position.lerp(wanted, 1.0 - exp(-14.0 * delta))
	if not _pouring.is_empty():
		_pour(delta, node, thing)


func _pour(delta: float, node: Node3D, thing: Dictionary) -> void:
	var entry := _bottle(_pouring)
	var target := _target()
	var held := (station_view.is_held() or _mouse) and target.room_left() > 0.0
	var wanted := held or _poured < DASH and target.room_left() > 0.0
	_tip = move_toward(_tip, 1.0 if wanted else 0.0, delta * 4.0)
	var home: Transform3D = thing.home
	var side := 1.0 if home.origin.x > target.position.x else -1.0
	var spritz: bool = _pouring == "seltzer"
	var turn := Basis(Vector3.BACK, side * (0.35 if spritz else 1.95) * smoothstep(0.2, 1.0, _tip))
	var mouth := target.position + Vector3(0, BarGlass.height_of(target.kind) + 0.045, 0)
	var lip := Vector3(-0.085 * side, 0.225, 0) if spritz else Vector3(0, _bottle_height(entry.shape), 0)
	var over := mouth - turn * lip
	node.basis = turn
	if spritz: # Its spout turns toward the glass.
		node.basis = turn * Basis(Vector3.UP, 0.0 if side < 0.0 else PI)
	node.position = home.origin.lerp(over, smoothstep(0.0, 0.8, _tip)) + Vector3.UP * sin(_tip * PI) * 0.06
	var running := _tip >= 1.0 and target.room_left() > 0.0
	var speaker := _spritz if spritz else _gurgle
	if running:
		var tint := Color(String(entry.tint))
		var gain := minf(delta * POUR * (2.0 if spritz else 1.0), target.room_left())
		target.pour(tint, float(entry.stops), gain)
		target.fizz = 1.0 if entry.get("fizz", false) else target.fizz
		_poured += gain
		mix.parts[_pouring] = float((mix.parts as Dictionary).get(_pouring, 0.0)) + gain
		if (mix.order as Array).is_empty() or mix.order.back() != _pouring:
			mix.order.append(_pouring)
		_show_stream(mouth, target, tint, float(entry.stops))
		speaker.pitch_scale = 0.9 + 0.35 * target.total() / BarGlass.room_in(target.kind)
		if target.room_left() <= 0.0:
			_puddle.position = target.position
			_puddle.show()
			Captions.say(self, "That's all it holds.")
		_describe()
	_stream.visible = running
	if running != speaker.playing:
		if running:
			speaker.play()
		else:
			speaker.stop()
	if _tip <= 0.0 and not wanted:
		node.transform = home
		sound("bowling_bar_set", home.origin, -18.0, 1.1)
		_pouring = ""
		_describe()


func _show_stream(from: Vector3, into: BarGlass, tint: Color, stops: float) -> void:
	var low := into.position.y + into.surface()
	_stream.visible = true
	_stream.position = Vector3(into.position.x, (from.y + low) / 2.0, into.position.z)
	_stream.scale.y = maxf(from.y - low, 0.01)
	_stream_paint.albedo_color = Color(tint, clampf(0.35 + stops, 0.0, 0.95))
	_stream_paint.emission_enabled = true
	_stream_paint.emission = tint
	_stream_paint.emission_energy_multiplier = 0.15


func _describe() -> void:
	if not station_view.in_use():
		return
	var thing := _things[_chosen]
	var words_now: String = thing.title
	var verb := "Use"
	var kind_of_glass: bool = _glasses().has(thing.id)
	if not _bottle(thing.id).is_empty():
		verb = "Hold to pour"
		var there := float((mix.parts as Dictionary).get(thing.id, 0.0))
		if there > 0.05:
			words_now += "   " + ounces(there)
	elif kind_of_glass:
		verb = "Pick it up" if _glass != null and _glass.total() > 0.1 else "Strain" if _vessel.total() > 0.0 else "Set out"
	_name_tag.text = words_now
	station_view.say_hint("[A] [D] [W] [S]  Choose      [Space]  %s      [Q]  Start over      [Esc]  %s" % [
			verb, "Pick up the drink" if _glass != null and _glass.total() > 0.1 else "Step away"])


## "1½ oz", to the nearest quarter.
static func ounces(amount: float) -> String:
	var quarters := roundi(amount * 4.0)
	var text: String = ["", "¼", "½", "¾"][quarters % 4]
	var whole := quarters / 4
	return ("%d%s" % [whole, text] if whole > 0 and not text.is_empty() else str(whole) if text.is_empty() else text) + " oz"


func _take() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var result := _judge(mix)
	var glass := _glass
	_glass = null
	remove_child(glass)
	glass.position = Vector3.ZERO
	_hand_over(player, glass, result)
	if not String(result.id).is_empty():
		_remember(result.id)
		_draw_card()
		sound("bowling_bar_clink", OUT, -10.0, 0.8)
		fact("mixed:" + String(result.id))
	Captions.say(self, String(result.name) + "." if String(result.note).is_empty() else String(result.note))


## Puts the finished drink in the player's hands.
func _hand_over(player: Player, glass: BarGlass, result: Dictionary) -> void:
	Hands.of(player).take(BarDrinks.held(glass, result.name, result.taste, result.id))


# What a bar keeps. Another bar can extend this script and answer these for itself.

func _bottles() -> Array:
	return BarDrinks.data().bottles


func _bottle(id: String) -> Dictionary:
	return BarDrinks.bottle(id)


func _bottle_height(shape: String) -> float:
	return BarDrinks.bottle_height(shape)


func _recipes() -> Array:
	return BarDrinks.data().recipes


func _glasses() -> Dictionary:
	return BarDrinks.data().glasses


func _garnishes() -> Array:
	return ["lemon", "cherry"]


func _judge(made: Dictionary) -> Dictionary:
	return BarDrinks.judge(made)


func _made() -> Array:
	return BarDrinks.made()


func _remember(id: String) -> void:
	BarDrinks.remember(id)


func _card_text() -> String:
	return CARD


## What the hand is on when somebody steps up.
func _first() -> String:
	return "rye"


func _make_station() -> PropStation:
	var made := station("Mix a drink", "", Vector3(1.5, 0.36, 0.5), Vector3(0, 0.17, 0), Vector3(-0.06, 0.6, 0.78), Vector3(-0.06, 0.115, -0.04))
	made.field_of_view = 52.0
	return made


# What stands on the bar.

func _dress_siphon(stand: Node3D) -> void:
	lathe([Vector2(0.0215, 0.222), Vector2(0.0225, 0.25), Vector2(0.018, 0.27), Vector2(0.008, 0.276), Vector2(0, 0.276)], Vector3.ZERO, "chrome", stand)
	tube([Vector3(0.012, 0.258, 0), Vector3(0.06, 0.262, 0), Vector3(0.08, 0.252, 0), Vector3(0.085, 0.225, 0)], 0.0065, "chrome", stand)
	tube([Vector3(-0.004, 0.272, 0), Vector3(0.03, 0.292, 0), Vector3(0.062, 0.284, 0)], 0.005, "chrome", stand)


func _make_bucket() -> Node3D:
	var stand := pivot(Vector3(-0.462, 0.012, 0.05))
	lathe([Vector2(0.045, 0), Vector2(0.05, 0.002), Vector2(0.062, 0.112), Vector2(0.065, 0.115), Vector2(0.063, 0.118), Vector2(0.058, 0.112), Vector2(0.047, 0.01), Vector2(0, 0.01)], Vector3.ZERO, "#c9ccd0 r0.22 m1", stand)
	lathe([Vector2(0.0535, 0.036), Vector2(0.0555, 0.038), Vector2(0.0565, 0.05), Vector2(0.0553, 0.052)], Vector3.ZERO, BRASS, stand)
	ice_heap(self, stand, Vector3(0, 0.085, 0), 0.044, 14)
	return stand


## A loose pile of cubes, drawn in one call.
static func ice_heap(_owner: Node3D, parent: Node3D, at: Vector3, radius: float, count: int) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = Blocks.rounded_mesh(Vector3.ONE * 0.024, 0.005, "#dfeaf0 r0.12")
	many.instance_count = count
	for i: int in count:
		var out := sqrt((i + 0.5) / count) * radius
		var angle := i * 2.4
		var spot := at + Vector3(cos(angle) * out, 0.016 * (1.0 - out / radius) + 0.004 * (i % 3), sin(angle) * out)
		many.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(i * 0.9, i * 1.7, i * 0.5)), spot))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = ice_paint()
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
	return node


static func ice_paint() -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.72, 0.82, 0.88)
	paint.roughness = 0.08
	paint.metallic_specular = 0.8
	paint.rim_enabled = true
	paint.rim = 0.8
	paint.emission_enabled = true
	paint.emission = Color(0.5, 0.62, 0.7)
	paint.emission_energy_multiplier = 0.12
	return paint


func _make_dish(at: Vector3, what: String) -> Node3D:
	var stand := pivot(at)
	var glass := part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.03, 0.004), Vector2(0.044, 0.034), Vector2(0.0425, 0.0345), Vector2(0.028, 0.007), Vector2(0, 0.006)]), null, 28), Vector3.ZERO, stand)
	glass.material_override = BarGlass.clear_glass()
	for i: int in (9 if what == "cherry" else 4):
		if what == "cherry":
			var spot := Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * (0.021 if i < 6 else 0.008) + Vector3.UP * (0.016 if i < 6 else 0.029)
			ball(0.0088, spot, "#8a0f1a r0.12", stand)
			if i % 2 == 0:
				tube([spot, spot + Vector3(0.004, 0.014, 0.002), spot + Vector3(0.011, 0.027, 0.004)], 0.0007, "#6a3a1a", stand)
		else:
			var wheel := BarGlass.lemon_wheel()
			wheel.position = Vector3(0.004 * i - 0.004, 0.013 + i * 0.0065, 0.005 * (i % 2))
			wheel.rotation = Vector3(-PI / 2.0 + 0.12 * (i % 3), i * 0.8, 0.1)
			stand.add_child(wheel)
	if what == "cherry":
		BarMesh.merge(stand)
	return stand


## A long twisted spoon standing in a tumbler.
func _make_spoon() -> Node3D:
	var tumbler := part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.018, 0), Vector2(0.021, 0.075), Vector2(0.0198, 0.075), Vector2(0.017, 0.006), Vector2(0, 0.005)]), null, 24), Vector3(-0.13, 0.012, 0.05))
	tumbler.material_override = BarGlass.clear_glass()
	var spoon := pivot(Vector3(-0.13, 0.019, 0.05))
	tube([Vector3(0, 0.014, 0), Vector3(0, 0.235, 0)], 0.0018, "chrome", spoon)
	part(Shapes.sphere(Vector3(0.017, 0.026, 0.006), Blocks.material("chrome"), 14), Vector3(0, 0.013, 0), spoon)
	ball(0.0045, Vector3(0, 0.238, 0), "#a81424 r0.2", spoon)
	BarMesh.merge(spoon)
	spoon.rotation.z = 0.1
	return spoon


func _make_tin(parent: Node3D) -> void:
	lathe([Vector2(0, 0), Vector2(0.032, 0), Vector2(0.036, 0.004), Vector2(0.0465, 0.165), Vector2(0.0475, 0.167), Vector2(0.0462, 0.168), Vector2(0.045, 0.164), Vector2(0.034, 0.008), Vector2(0, 0.006)], Vector3.ZERO, "#c9ccd0 r0.2 m1", parent)
	for height: float in [0.05, 0.056, 0.062]:
		var radius := lerpf(0.036, 0.0465, height / 0.165)
		lathe([Vector2(radius - 0.0005, height), Vector2(radius + 0.0008, height + 0.0012), Vector2(radius - 0.0002, height + 0.0024)], Vector3.ZERO, BRASS, parent)


func _make_card() -> void:
	_card.rotation = Vector3(0, 0.42, 0)
	var lean := pivot(Vector3(0, 0.012, 0), _card)
	lean.rotation.x = -0.3
	rounded(Vector3(0.235, 0.316, 0.008), 0.004, Vector3(0, 0.158, -0.006), "bowling_walnut", lean)
	rounded(Vector3(0.235, 0.012, 0.022), 0.004, Vector3(0, 0.004, 0.004), BRASS, lean)
	tube([Vector3(0, 0.2, -0.078), Vector3(0, 0.012, -0.14)], 0.004, BRASS, _card)
	_sheet = SubViewport.new()
	_sheet.size = DocumentPage.pixels(Document.find(_card_text()))
	_sheet.disable_3d = true
	_sheet.render_target_update_mode = SubViewport.UPDATE_DISABLED
	SecondView.start_dark(_sheet)
	add_child(_sheet)
	BarMesh.merge(lean)
	var paper := StandardMaterial3D.new()
	paper.roughness = 0.75
	paper.albedo_texture = _sheet.get_texture()
	paper.emission_enabled = true
	paper.emission_texture = _sheet.get_texture()
	paper.emission_energy_multiplier = 0.16
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var page := QuadMesh.new()
	page.size = Vector2(0.222, 0.296)
	page.material = paper
	part(page, Vector3(0, 0.16, -0.001), lean)
	FloorManager.when_complete(_draw_card)


func _draw_card() -> void:
	for old: Node in _sheet.get_children():
		old.queue_free()
	var page := DocumentPage.new(Document.find(_card_text()), _page)
	_sheet.add_child(page)
	var entry: Dictionary = _recipes()[_page]
	if entry.id in _made():
		var tick := Label.new()
		tick.text = "MADE"
		tick.position = Vector2(520, 880)
		tick.rotation = -0.2
		Lettering.apply(tick, "bold", 96, Color("a8322a", 0.8))
		page.add_child(tick)
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
