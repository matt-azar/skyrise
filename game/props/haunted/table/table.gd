class_name HauntedTable
extends Prop
## The dining table, laid for thirteen but for six things. When all are here,
## lifting the lid of the tureen serves the soup, and everybody comes.
##
## `table_laid`, `table_served` and `table_done` are the news it sends.

const TOP := 0.764
const HEAD := Vector3(-2.0, TOP, 0)
const MISSING: Dictionary[String, Vector3] = {
	"soup_plate": Vector3(-0.32, TOP + 0.009, -0.42), "wine_glass": Vector3(0.88, TOP, -0.25), "silver_spoon": Vector3(0.58, TOP, 0.42),
	"white_candle": Vector3(1.43, TOP + 0.3, 0), "black_rose": Vector3(0.62, TOP + 0.06, 0), "tureen": Vector3(0, TOP + 0.014, 0),
}
const CANDLES: Array[Vector3] = [Vector3(-1.43, TOP + 0.3, 0), Vector3(-1.3, TOP + 0.355, 0), Vector3(-1.17, TOP + 0.3, 0), Vector3(1.17, TOP + 0.3, 0), Vector3(1.3, TOP + 0.355, 0), Vector3(1.43, TOP + 0.3, 0)]
const CARDS: Array[String] = ["Josiah", "Mrs. Merrow", "Dr. Ambrose", "Adelaide", "Pip", "Mlle. Odile", "", "Mr. Finch", "Uncle Obadiah", "Aunt Constance", "The Reverend", "Ivy,\nif she comes", "Mrs. Tansy"]
const YOURS := 6 # The place whose card is blank until the soup is served.
const HERS := 12
const DOORWAY := Vector3(3.35, 0, 0)

var ghost: HauntedGhost

var _spots: Dictionary[String, Node3D] = {}
var _handles: Dictionary[String, Interactable] = {}
var _flames: Array[HauntedFlame] = []
var _candles_lit := true
var _soups: Array[MeshInstance3D] = []
var _your_card: Array[Label3D] = []
var _murmur: AudioStreamPlayer3D
var _voice: Voice
var _supper: Tween
var _fruit := 0


func _ready() -> void:
	remember()
	for id: String in MISSING:
		_add_missing(id)
	for i: int in CANDLES.size():
		var candle := pivot(CANDLES[i])
		if i < 5:
			HauntedSupper.candle(candle, 0.15 - 0.02 * (i * 2 % 3))
			_flames.append(HauntedFlame.add_to(candle, Vector3(0, 0.155 - 0.02 * (i * 2 % 3), 0), 1.1, 0.75 if i in [1, 4] else 0.0, 4.6))
	for side: float in [-1.0, 1.0]:
		handle("Snuff the candles", Vector3(0.34, 0.3, 0.14), Vector3(side * 1.3, TOP + 0.4, 0), func(_by: Player) -> void: light_candles(not _candles_lit, true)).add_to_group(&"table_candle_handles")
	for i: int in 13:
		_add_place(i)
	_add_fruit()
	ghost = HauntedGhost.add_to(self, "tansy", DOORWAY, -PI / 2.0)
	_voice = Voice.add_to(ghost, Vector3(0, 1.5, 0))
	_voice.earshot = 14.0
	_murmur = loop("loop_haunted_table_murmur", Vector3(0, 1.0, 0), -60.0, 16.0)
	HauntedSupper.when_restored(self, _refresh)
	HauntedSupper.hear(self, func(what: StringName, _about: Dictionary) -> void:
		if what == &"table_laid":
			_refresh())
	light_candles(true)


func capture() -> Variant:
	return {"lit": _candles_lit, "eaten": _soups.map(func(soup: MeshInstance3D) -> bool: return not soup.visible)}


func restore(state: Variant) -> void:
	light_candles(bool((state as Dictionary).lit))
	if HauntedSupper.is_served(self):
		var eaten: Array = state.eaten
		for i: int in 13:
			_soups[i].visible = not bool(eaten[i])


func light_candles(now: bool, heard := false) -> void:
	_candles_lit = now
	for flame: HauntedFlame in _flames:
		flame.lit = now
	for node: Node in get_tree().get_nodes_in_group(&"table_candle_handles"):
		(node as Interactable).prompt = "Snuff the candles" if now else "Light the candles"
	if heard:
		sound("hotel_match" if now else "hotel_snuff", Vector3(0, 1.1, 0), -12.0)


# --- What is missing


func _add_missing(id: String) -> void:
	var spot := pivot(MISSING[id])
	_spots[id] = spot
	HauntedSupper.draw(spot, id)
	if id == "white_candle":
		_flames.append(HauntedFlame.add_to(spot, Vector3(0, 0.175, 0), 1.1))
	spot.hide()
	var size := Vector3(0.3, 0.12, 0.3) if id == "soup_plate" else Vector3(0.14, 0.3, 0.14)
	if id == "tureen":
		size = Vector3(0.42, 0.34, 0.34)
	elif id == "silver_spoon":
		size = Vector3(0.12, 0.1, 0.24)
	_handles[id] = handle("", size, spot.position + Vector3(0, size.y / 2.0, 0), func(player: Player) -> void: _use(id, player))


func _process(_delta: float) -> void:
	for id: String in _handles: # The words follow what is in hand.
		var title := String(HauntedSupper.want(id).title).to_lower()
		if HauntedSupper.is_laid(self, id):
			if id != "tureen": # Out of the way of what is behind it.
				_handles[id].enabled = false
				_handles[id].collision_layer = 0
				_handles[id].prompt = title
				continue
			_handles[id].prompt = "Look at the tureen" if HauntedSupper.is_served(self) else "Lift the lid and serve" if HauntedSupper.left(self) == 0 else "Peek at the soup"
		else:
			_handles[id].prompt = ("Lay the " if id != "tureen" else "Set down the ") + title if Hands.has(self, id) else "Missing: " + title


func _use(id: String, player: Player) -> void:
	if id == "tureen" and HauntedSupper.is_laid(self, id):
		if HauntedSupper.is_served(self):
			Captions.say(self, "Scraped clean.")
		elif HauntedSupper.left(self) == 0:
			serve()
		else:
			Captions.say(self, "Still hot. It waits for the rest: %d to go." % HauntedSupper.left(self))
		return
	if not Hands.has(self, id):
		var want := HauntedSupper.want(id)
		var where := "in the " + String(want.where) if id != "tureen" else "on the range, in the kitchen"
		Captions.say(self, "%s, for %s. Mrs. Tansy keeps it %s." % [want.title, want.at, where])
		return
	Hands.of(player).discard()
	sound("hotel_silver" if id == "silver_spoon" else "hotel_china", MISSING[id], -10.0, 0.7 if id == "tureen" else 1.0)
	HauntedSupper.lay(self, id)
	var left := HauntedSupper.left(self)
	var house := HauntedHouse.of(self)
	if house != null:
		house.gutter(global_position, 5.0, 1.0)
	Captions.say(self, "That is everything. Lift the lid of the tureen." if left == 0 else "Somewhere, a slate is wiped. %d to go." % left)


func _refresh() -> void:
	for id: String in _spots:
		_spots[id].visible = HauntedSupper.is_laid(self, id)
	var served := HauntedSupper.is_served(self)
	for label: Label3D in _your_card:
		label.text = "You" if served else ""
	if served and _supper == null: # They were eating when the game was saved.
		for i: int in 13:
			_soups[i].visible = i == YOURS and _soups[i].visible
		_done()


# --- Places


## The plate of a place, on the table's top. See PLACES in tools/floors/haunted/table.py.
static func place_at(i: int) -> Transform3D:
	if i == 0:
		return Transform3D(Basis(Vector3.UP, PI / 2.0), HEAD)
	if i <= 6:
		return Transform3D(Basis.IDENTITY, Vector3(-1.72 + 0.7 * (i - 1), TOP, -0.42))
	return Transform3D(Basis(Vector3.UP, PI), Vector3(1.78 - 0.7 * (i - 7), TOP, 0.42))


func _add_place(i: int) -> void:
	var at := place_at(i)
	var place := Node3D.new()
	place.transform = at
	add_child(place)
	var soup := cylinder(0.082, 0.002, Vector3(0, 0.032, 0), "#96642e r0.15", place)
	soup.hide()
	_soups.append(soup)
	handle("", Vector3(0.24, 0.05, 0.24), Vector3(0, 0.035, 0), func(_by: Player) -> void: eat(i), place)
	# A tent card, whose name both the guest and the table can read.
	var card := Node3D.new()
	card.position = Vector3(0.0, 0.0, 0.17)
	place.add_child(card)
	for side: float in [-1.0, 1.0]:
		var leaf := box(Vector3(0.14, 0.055, 0.001), Vector3(0, 0.026, side * 0.013), "#d8ceb0 r1", card)
		leaf.rotation.x = -side * 0.5
		var label := words(CARDS[i], 0.019 if CARDS[i].contains("\n") else minf(0.024, 0.22 / maxi(CARDS[i].length(), 1)), Vector3(0, 0.026, side * 0.0145), Color("2a1a1c"), "script", card)
		label.rotation = Vector3(-0.5, 0.0 if side > 0.0 else PI, 0)
		label.visibility_range_end = 6.0
		if i == YOURS:
			_your_card.append(label)


## Tastes the soup at a place.
func eat(i: int) -> void:
	if not _soups[i].visible:
		Captions.say(self, "Not a crumb left." if HauntedSupper.is_served(self) else "%s place. The plate is warm." % ("Your" if i == YOURS else CARDS[i].get_slice(",", 0) + "'s"))
		return
	sound("slurp", place_at(i).origin, -8.0)
	Captions.say(self, HauntedSupper.taste(self))
	if HauntedSupper.is_served(self) and (_supper == null or not _supper.is_running()):
		_soups[i].hide()


# --- Wax fruit


func _add_fruit() -> void:
	var at := Vector3(-0.62, TOP + 0.17, 0)
	var bowl := pivot(at)
	for piece: Array in [["food_apple_01", Vector3(0.05, 0, 0.04), []], ["food_apple_01", Vector3(-0.05, 0, 0.05), []], ["lemon", Vector3(0.02, 0.045, -0.07), []], ["food_pears_asian_01", Vector3(-0.05, 0.0, -0.04), []]]:
		HotelFood.model(bowl, piece[0], piece[1])
	for i: int in 16: # Grapes.
		HotelFood.ball(bowl, Vector3.ONE * 0.021, Vector3(0.1 + sin(i * 2.4) * 0.02, 0.03 - 0.007 * i + 0.01 * cos(i * 1.7), cos(i * 2.4) * 0.022), "#2e1430 r0.25", 8)
	handle("Try the fruit", Vector3(0.32, 0.2, 0.3), at + Vector3(0, 0.05, 0), func(_by: Player) -> void:
		sound("bite", at, -10.0)
		Captions.say(self, ["Wax.", "Wax. Somebody has bitten the other side.", "Still wax. The tooth marks are very small.", "The grape was not wax."][_fruit % 4])
		_fruit += 1)


# --- Supper


## Serves the soup. Everybody comes, and Mrs. Tansy sits down.
func serve() -> void:
	if HauntedSupper.is_served(self) or HauntedSupper.left(self) > 0:
		return
	HauntedSupper.memory(self)["served"] = true
	var house := HauntedHouse.of(self)
	sound("hotel_cloche", MISSING.tureen, -8.0)
	light_candles(true)
	_steam(MISSING.tureen + Vector3.UP * 0.2, 12.0)
	var color := HauntedSupper.soup_color(self)
	var paint := Blocks.paint("#%s r0.15" % color.to_html(false))
	_supper = create_tween()
	_supper.tween_callback(func() -> void:
		if house != null:
			house.gutter(global_position, 9.0, 3.0)
		HauntedSupper.tell(self, &"table_served"))
	_supper.tween_interval(1.4)
	for i: int in 13:
		_supper.tween_callback(func() -> void:
			_soups[i].material_override = paint
			_soups[i].show()
			_soups[i].scale = Vector3(0.6, 1, 0.6)
			create_tween().tween_property(_soups[i], ^"scale", Vector3.ONE, 0.7)
			sound("hotel_pour", place_at(i).origin, -22.0, 1.4)
			if i % 4 == 1:
				_steam(place_at(i).origin + Vector3.UP * 0.04, 20.0)
			if i == YOURS:
				for label: Label3D in _your_card:
					label.text = "You")
		_supper.tween_interval(0.32)
	_supper.tween_callback(func() -> void:
		_murmur.volume_db = -30.0
		_murmur.play()
		create_tween().tween_property(_murmur, ^"volume_db", -7.0, 5.0)
		ghost.position = DOORWAY
		ghost.appear(3.0))
	_supper.tween_interval(3.0)
	_supper.tween_callback(_voice.speak.bind("haunted_table/tansy_come"))
	_supper.tween_interval(4.5)
	var chair := place_at(HERS).origin * Vector3(1, 0, 1) + Vector3(0, 0, 0.95)
	_supper.tween_callback(func() -> void: ghost.glide(Vector3(2.9, 0, 1.35), 2.6))
	_supper.tween_interval(2.6)
	_supper.tween_callback(func() -> void:
		ghost.glide(chair + Vector3(0, 0, 0.12), 3.2)
		create_tween().tween_property(ghost, ^"rotation:y", -PI, 2.0))
	_supper.tween_interval(3.0)
	_supper.tween_callback(_voice.speak.bind("haunted_table/tansy_sit"))
	_supper.tween_interval(4.6)
	_supper.tween_callback(func() -> void: ghost.glide(chair + Vector3(0, -0.38, -0.12), 1.8)) # She sits.
	_supper.tween_interval(2.2)
	_supper.tween_callback(_voice.speak.bind("haunted_table/tansy_eat"))
	_supper.tween_interval(3.6)
	for i: int in 13: # The soup goes down in the plates.
		if i == YOURS:
			continue
		_supper.tween_callback(func() -> void:
			sound("hotel_silver", place_at(i).origin, -20.0, randf_range(0.9, 1.2))
			var down := create_tween()
			down.tween_property(_soups[i], ^"scale", Vector3(0.3, 1, 0.3), 3.0 + randf() * 2.0)
			down.tween_callback(_soups[i].hide))
		_supper.tween_interval(0.45)
	_supper.tween_interval(3.5)
	_supper.tween_callback(func() -> void: create_tween().tween_property(_murmur, ^"volume_db", -50.0, 5.0))
	_supper.tween_interval(2.0)
	_supper.tween_callback(_voice.speak.bind("haunted_table/tansy_bye"))
	_supper.tween_interval(2.4)
	_supper.tween_callback(_done)


func _done() -> void:
	if ghost.is_here():
		ghost.fade(4.0)
	_murmur.stop()
	var house := HauntedHouse.of(self)
	if house != null and not house.is_rested("tansy"):
		house.rest("tansy")
		HauntedSupper.tell(self, &"table_done")


func _steam(at: Vector3, seconds: float) -> void:
	var puffs := HotelFood.steam(self, at, 0.05, 10, 0.25)
	create_tween().tween_callback(func() -> void: puffs.emitting = false).set_delay(seconds)
