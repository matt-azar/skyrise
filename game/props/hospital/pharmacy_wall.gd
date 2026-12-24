class_name HospitalPharmacyWall
extends Prop
## The great wall of shelves, and what is being sorted onto it. Five bays by the color
## of the glass, three shelves by how a thing behaves, and the shorter name of each
## pair on the left. Every thing in its place lights the shelf behind it, and a whole
## bay lights the window in its arch.

signal changed

const GROUP := &"hospital_pharmacy_wall"
const PITCH := 1.15
const ASIDE := 0.26
const SHELVES: Array[float] = [1.01, 1.45, 1.89] ## Tops of the shelves for what stays, flows and goes.
const STOCK := 2.33 ## Lindqvist's own shelf above them, always full.
const BAYS := 5
const PLACES := 30
const SCALE := 1.3
## Notes of a scale without any wrong ones, so that filling the wall makes a tune.
const NOTES: Array[int] = [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24, 26, 28, 31, 33]
const FULL: Array[String] = [
	"The amber bay is full. It looks like five o'clock in there.",
	"The ruby bay is full. That is the sun, going.",
	"The violet bay is full. The last of it.",
	"The cobalt bay is full. Night, in good order.",
	"The milk glass is full. There is the moon.",
]

## Which delivery this is, counting from 0.
var delivery := 0
## What stands in each place, or "". A place is bay * 6 + shelf * 2, plus 1 on the right.
var stands: Array[String] = []
var finished := 0 ## Deliveries put away so far.

var _order: Array[String] = []
var _homes: Dictionary[String, int] = {}
var _handles: Array[Interactable] = []
var _stock: HospitalGlassware
var _fixed: Array[PackedInt32Array] = [] # The small bottles beside each place.
var _above: Array[PackedInt32Array] = [] # Those on the top shelf of each bay.
var _put: Dictionary[String, Node3D] = {}
var _panes: MultiMesh
var _light: Array[float] = []
var _lamp: OmniLight3D
var _is_waiting := false


static func of(node: Node) -> HospitalPharmacyWall:
	return node.get_tree().get_first_node_in_group(GROUP) as HospitalPharmacyWall if node.is_inside_tree() else null


static func bay_x(bay: int) -> float:
	return (bay - 2) * PITCH


static func place_at(place: int) -> Vector3:
	return Vector3((place / 6 - 2) * 1.15 + (0.26 if place % 2 == 1 else -0.26), SHELVES[place % 6 / 2], 0.02)


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	stands.resize(PLACES)
	stands.fill("")
	_light.resize(PLACES + BAYS)
	_light.fill(0.0)
	_deal()
	_build_panes()
	_build_stock()
	await FloorManager.breathe(self)
	for place: int in PLACES:
		var made := handle("", Vector3(0.5, 0.4, 0.22), place_at(place) + Vector3(0, 0.2, 0.05), _use.bind(place))
		made.set_meta(&"place", place)
		made.name = "Place%d" % place
		_handles.append(made)
	for bay: int in BAYS:
		for row: int in 3:
			var tag := words(HospitalPharmacy.ROW_NAMES[row], 0.024, Vector3(bay_x(bay), SHELVES[row] - 0.0165, 0.196), Color("f0ead8"), "sign")
			tag.visibility_range_end = 6.0
	_lamp = lamp(Vector3(0, 2.0, 1.3), Color("ffcf90"), 0.0, 6.5)
	_lamp.visible = false
	FloorManager.when_complete(func() -> void: Hospital.listen_to(_handles[13], "loop_hospital_pharmacy_glass", "Thirty bottles, all humming the same note. They stop when you do."))
	_refresh()


func capture() -> Dictionary:
	return {"delivery": delivery, "stands": stands.duplicate(), "finished": finished}


func restore(state: Variant) -> void:
	var saved: Dictionary = state if state is Dictionary else {}
	delivery = int(saved.get("delivery", 0))
	finished = int(saved.get("finished", 0))
	_deal()
	var were: Array = saved.get("stands", [])
	for place: int in PLACES:
		var id := String(were[place]) if place < were.size() else ""
		stands[place] = id if id in _order else ""
	_refresh()


## The thirty things of this delivery, in the order they were packed.
func order() -> Array[String]:
	return _order


func home_of(id: String) -> int:
	return _homes.get(id, -1)


func is_home(place: int) -> bool:
	return not stands[place].is_empty() and _homes.get(stands[place], -1) == place


func homes() -> int:
	var count := 0
	for place: int in PLACES:
		count += 1 if is_home(place) else 0
	return count


func is_done() -> bool:
	return homes() == PLACES


## Two of the three things that could stand on each shelf, another pair each time.
func _deal() -> void:
	_order.clear()
	_homes.clear()
	var by_shelf: Dictionary[int, Array] = {}
	for each: Dictionary in HospitalPharmacy.data().things:
		var shelf := int(each.color) * 3 + int(each.row)
		if not by_shelf.has(shelf):
			by_shelf[shelf] = []
		by_shelf[shelf].append(each)
	for shelf: int in by_shelf:
		var pair: Array = by_shelf[shelf].duplicate()
		pair.remove_at((delivery + shelf) % 3)
		pair.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return HospitalPharmacy.letters(a.name) < HospitalPharmacy.letters(b.name))
		for side: int in 2:
			_homes[String(pair[side].id)] = shelf * 2 + side
			_order.append(String(pair[side].id))
	var dice := RandomNumberGenerator.new()
	dice.seed = 1951 + delivery * 7
	for i: int in range(_order.size() - 1, 0, -1):
		var other := dice.randi_range(0, i)
		var kept := _order[i]
		_order[i] = _order[other]
		_order[other] = kept


func _use(player: Player, place: int) -> void:
	var tray := Hands.of(player).item as HospitalPharmacyTray
	var here := stands[place]
	if here.is_empty():
		if tray == null or tray.things.is_empty():
			Captions.say(self, "A bare place, dusted. Something in the crates belongs here.")
			return
		put(tray.give_front(), place)
		if tray.things.is_empty():
			Hands.of(player).discard()
		else:
			Hands.of(player).describe()
	elif is_home(place):
		_ring(place, -5.0)
		_flash(place)
		if not is_done():
			Captions.say(self, String(HospitalPharmacy.thing(here).name) + ". At home.")
	else:
		if Hands.of(player).item != null and tray == null:
			Captions.say(self, "Your hands are full.")
			return
		if tray != null and tray.things.size() >= HospitalPharmacyTray.MOST:
			Captions.say(self, "The tray is full.")
			return
		if tray == null:
			tray = HospitalPharmacyTray.new()
			Hands.of(player).take(tray)
		stands[place] = ""
		tray.add(here, true)
		Hands.of(player).describe()
		sound("hospital_pharmacy_set", place_at(place), -8.0, 1.2)
		_refresh()
		changed.emit()


## Stands a thing in a place. Nobody minds if it is the wrong one.
func put(id: String, place: int) -> void:
	stands[place] = id
	var bay := place / 6
	sound("hospital_pharmacy_set", place_at(place), -4.0, randf_range(0.94, 1.06))
	_refresh()
	var stood := _put[id]
	var rest := stood.position
	stood.position = rest + Vector3(0, 0.02, 0.09)
	create_tween().set_trans(Tween.TRANS_QUAD).tween_property(stood, "position", rest, 0.16)
	if is_home(place):
		_ring(place, -3.0)
		var whole := true
		for other: int in range(bay * 6, bay * 6 + 6):
			whole = whole and is_home(other)
		if is_done():
			_finish()
		elif whole:
			sound("hospital_pharmacy_chord", Vector3(bay_x(bay), 2.9, 0.2), -4.0, pow(2.0, NOTES[bay] / 12.0))
			Captions.say(self, FULL[bay], 4.5)
	else:
		var it := HospitalPharmacy.thing(id)
		var why := "It stands there, unlit. Not this place."
		if int(it.color) != bay:
			why = "%s glass, among the %s. It looks embarrassed." % [HospitalPharmacy.GLASS_NAMES[int(it.color)].capitalize(), HospitalPharmacy.GLASS_NAMES[bay]]
		elif int(it.row) != place % 6 / 2:
			why = "The right glass on the wrong shelf. Stays, flows or goes?"
		elif stands[place ^ 1].is_empty() or is_home(place ^ 1):
			why = "The right shelf. The shorter name stands on the left."
		Captions.say(self, why)
	changed.emit()


func _finish() -> void:
	finished += 1
	sound("hospital_pharmacy_finale", Vector3(0, 2.4, 0.3), 0.0)
	Captions.say(self, "Thirty things, thirty places. The whole wall is lit.", 5.0)
	var hospital := Hospital.of(self)
	if hospital != null:
		hospital.remark("Put thirty things exactly where they belong.")
		get_tree().create_timer(5.0, false).timeout.connect(func() -> void:
			if is_inside_tree():
				hospital.page("hospital_pharmacy/sorted" if finished < 2 else "hospital_pharmacy/sorted_again"))


## The wall is emptied and the next delivery comes, once nobody is looking.
func send_for_more(done: Callable) -> void:
	if _is_waiting:
		return
	_is_waiting = true
	var change := func() -> void:
		_is_waiting = false
		delivery += 1
		stands.fill("")
		_deal()
		_refresh()
		changed.emit()
		done.call()
	var hospital := Hospital.of(self)
	if hospital != null:
		hospital.when_unseen(self, Vector3(0, 1.6, 0.2), change)
	else:
		change.call()


func _ring(place: int, loud: float) -> void:
	var note := NOTES[(place / 6 * 2 + place % 6) % NOTES.size()]
	sound("hospital_pharmacy_note", place_at(place), loud, pow(2.0, (note - 12) / 12.0))


func _flash(place: int) -> void:
	var tween := create_tween()
	tween.tween_method(_set_light.bind(place), 2.0, _wanted(place), 0.9)


func _wanted(which: int) -> float:
	if which >= PLACES:
		var bay := which - PLACES
		for place: int in range(bay * 6, bay * 6 + 6):
			if not is_home(place):
				return 0.0
		return 1.0
	return 1.0 if is_home(which) else 0.0


## Shows what stands where, and brings each light to where it should be.
func _refresh() -> void:
	for id: String in _put.keys():
		if not id in stands:
			_put[id].queue_free()
			_put.erase(id)
	for place: int in PLACES:
		var id := stands[place]
		if id.is_empty():
			continue
		if _put.has(id) and int(_put[id].get_meta(&"place")) != place:
			_put[id].queue_free()
			_put.erase(id)
		if not _put.has(id):
			var node := pivot(place_at(place))
			node.set_meta(&"place", place)
			var it := HospitalPharmacy.thing(id)
			var glass := HospitalGlassware.new()
			var where := Transform3D(Basis.from_scale(Vector3.ONE * SCALE), Vector3.ZERO)
			glass.add(int(it.shape), where, HospitalPharmacy.color_of(id), 0.0, 0.78, 2.0)
			glass.finish()
			node.add_child(glass)
			HospitalGlassware.name_on(node, int(it.shape), where, it.name)
			_put[id] = node
	for which: int in PLACES + BAYS:
		var goal := _wanted(which)
		if not is_equal_approx(_light[which], goal):
			create_tween().set_trans(Tween.TRANS_SINE).tween_method(_set_light.bind(which), _light[which], goal, 0.5 if which < PLACES else 1.6)
	var done := is_done()
	if done or _lamp.light_energy > 0.0:
		_lamp.visible = true
		var tween := create_tween()
		tween.tween_property(_lamp, "light_energy", 1.5 if done else 0.0, 2.0)
		tween.tween_callback(func() -> void: _lamp.visible = _lamp.light_energy > 0.01)


func _set_light(amount: float, which: int) -> void:
	_light[which] = amount
	_panes.set_instance_custom_data(which, Color(amount, 1.0 if which >= PLACES else 0.0, 0, 0))
	if which >= PLACES:
		for bottle: int in _above[which - PLACES]:
			_stock.glow(bottle, 0.16 + 0.8 * amount)
		return
	for bottle: int in _fixed[which]:
		_stock.glow(bottle, 0.05 + 0.75 * amount)
	var id := stands[which]
	if _put.has(id):
		(_put[id].get_child(0) as HospitalGlassware).glow(0, 0.2 + 0.85 * amount if is_home(which) else 0.12)


func _build_panes() -> void:
	var quad := QuadMesh.new()
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://game/props/hospital/pharmacy_pane.gdshader")
	quad.material = paint
	_panes = MultiMesh.new()
	_panes.transform_format = MultiMesh.TRANSFORM_3D
	_panes.use_colors = true
	_panes.use_custom_data = true
	_panes.mesh = quad
	_panes.instance_count = PLACES + BAYS
	for which: int in PLACES + BAYS:
		var bay := which / 6 if which < PLACES else which - PLACES
		var size := Vector3(0.53, 0.41, 1) if which < PLACES else Vector3(1.06, 0.55, 1)
		var at := place_at(which) + Vector3(0, 0.205, 0) if which < PLACES else Vector3(bay_x(bay), 2.66 + 0.275, 0)
		at.x = bay_x(bay) + (which % 2 - 0.5) * 0.53 if which < PLACES else bay_x(bay)
		at.z = -0.148 if which < PLACES else 0.02
		_panes.set_instance_transform(which, Transform3D(Basis.from_scale(size), at))
		_panes.set_instance_color(which, HospitalPharmacy.GLASS[bay].srgb_to_linear())
		_panes.set_instance_custom_data(which, Color(0, 0 if which < PLACES else 1, 0, 0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = _panes
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(node)


## Bottles that were always here: two small ones behind each place and a row above.
func _build_stock() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 39
	_stock = HospitalGlassware.new()
	add_child(_stock)
	for place: int in PLACES:
		var bay := place / 6
		var mine := PackedInt32Array()
		for side: float in [-1.0, 1.0]:
			var at := place_at(place) + Vector3(side * 0.155 + dice.randf_range(-0.012, 0.012), 0, -0.095 + dice.randf_range(-0.01, 0.015))
			var size := dice.randf_range(0.8, 1.05)
			mine.append(_stock.add(dice.randi_range(0, 4), Transform3D(Basis.from_euler(Vector3(0, dice.randf_range(-0.4, 0.4), 0)).scaled(Vector3.ONE * size), at), HospitalPharmacy.GLASS[bay], 0.05, dice.randf_range(0.3, 0.9), 1.0))
		_fixed.append(mine)
	for bay: int in BAYS:
		var mine := PackedInt32Array()
		var shape := [0, 1, 3, 1, 4][bay] as int
		for i: int in 7:
			var size := 1.05 if i % 2 == 0 else 0.82
			var at := Vector3(bay_x(bay) + (i - 3) * 0.143, STOCK, -0.01 + 0.03 * (i % 2))
			mine.append(_stock.add(shape if i % 2 == 0 else 3, Transform3D(Basis.from_scale(Vector3.ONE * size), at), HospitalPharmacy.GLASS[bay], 0.16, dice.randf_range(0.5, 0.9), 1.0))
		_above.append(mine)
	_stock.finish()


## The words for whichever place the player looks at.
func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and player.target != null and player.target.has_meta(&"place") and player.target.get_parent() == self:
		player.target.prompt = prompt_for(int(player.target.get_meta(&"place")), player)


func prompt_for(place: int, player: Player) -> String:
	var here := stands[place]
	if not here.is_empty():
		return ("Tap " if is_done() else "") + String(HospitalPharmacy.thing(here).name) if is_home(place) else "Take back " + String(HospitalPharmacy.thing(here).name)
	var tray := Hands.of(player).item as HospitalPharmacyTray
	if tray != null and not tray.things.is_empty():
		return "Set down " + String(HospitalPharmacy.thing(tray.things[0]).name)
	return "Look at the bare place"
