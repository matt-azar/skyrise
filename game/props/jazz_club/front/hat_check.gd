class_name LullFrontHatCheck
extends Prop
## The hat check. The player can check a hat and get a tag for it, or stand behind the
## counter: tags come up when nobody looks, and whoever sent them wants their hat.
##
## The origin is on the floor at the middle of the back wall. +Z is the foyer and -X is south.
## The rack, the counter and its half door are the prop's boxes.

const COLUMNS := 11
const PITCH := 0.32
const ROWS: Array[float] = [1.74, 1.36, 0.98, 0.6] # The floors of the pigeonholes.
const LEFT := -1.6 # The middle of the first column.
const DEEP := 0.2 # Where the hats sit.
const COUNTER := Vector3(0.1, 1.06, 1.38)
const NAIL := Vector3(-1.93, 1.92, 0.12) # Beside the rack: number 45.
const FORTY_FOUR := 43
const HATS: Array[String] = [
	"fedora/gray/black", "homburg/black/gray", "cloche/plum/cream", "fedora/navy/coral", "boater/straw/red", "bowler/black/black", "picture/cream/navy", "fedora/brown/tan", "porkpie/black/red", "beret/navy/navy", "fedora/green/brown",
	"topper/black/black", "fedora/tan/brown", "pillbox/coral/navy", "homburg/gray/black", "fedora/black/white", "picture/black/coral", "porkpie/tan/black", "fedora/gray/coral", "cloche/copper/black", "bowler/brown/black", "boater/straw/blue",
	"fedora/copper/black", "homburg/navy/navy", "fedora/brown/green", "beret/red/red", "porkpie/gray/navy", "cloche/navy/copper", "fedora/cream/black", "topper/gray/black", "picture/navy/white", "fedora/black/black", "boater/straw/green",
	"pillbox/black/cream", "fedora/plum/black", "bowler/gray/black", "fedora/tan/red", "homburg/brown/copper", "cloche/coral/cream", "porkpie/green/cream", "fedora/navy/navy", "beret/black/black", "fedora/gray/navy", "fedora/dove/blue",
]
## What the tags say, the hat they mean, and cents left in the dish.
const ORDERS: Array[Array] = [
	["Straw, red band. I know what month it is.", 4, 10], ["Gray fedora. The band matches the lamps.", 18, 25], ["Pillbox, coral. It goes on at an angle and so do I.", 13, 25],
	["The gray topper. I came with the black one but I have reconsidered.", 29, 50], ["Porkpie, black, red band. Careful, it is still thinking.", 8, 15], ["Plum cloche. It has been here since cloches.", 2, 25],
	["A bowler. Not black, not gray.", 20, 10], ["Wide brim, black, coral band. Two hands, please.", 16, 35], ["Navy fedora, navy band. I would rather not be noticed.", 40, 25], ["Green porkpie. No, I will not be explaining it.", 39, 20],
]

var order := -1 # On the counter now, or -1.
var next := 0
var served := 0
var tips := 0
var mine := "" # The player's hat on the nail, or "?" for something else.
var behind := false # Whether the player has worked here, so that tags come by themselves.

var _here: Array[bool] = []
var _show_hat: Callable
var _handles: Array[Interactable] = []
var _tag: Node3D
var _tag_words: Label3D
var _tray: Interactable
var _dish: MultiMesh
var _my_node: Node3D
var _my_thing: Held
var _handed := -1
var _voice: Voice
var _waiting := false


func _ready() -> void:
	remember()
	var places: Array[Transform3D] = []
	var numbers: Array[Array] = []
	for i: int in HATS.size():
		var at := spot(i)
		places.append(Transform3D(Basis.from_euler(Vector3(0.12, 0.25 * sin(i * 2.7), 0)), at))
		_here.append(true)
		numbers.append([str(i + 1), 0.026, Vector3(at.x, ROWS[floori(float(i) / COLUMNS)] - 0.018, 0.357)])
		_handles.append(handle("Take hat %d" % (i + 1), Vector3(0.28, 0.26, 0.1), at + Vector3(0, 0.1, 0.12), func(player: Player) -> void: _use_peg(player, i)))
	_show_hat = LullFrontHats.crowd(self, HATS, places)
	part(LullFront.lettering(numbers, "#1d1812 r0.8", "bold"), Vector3.ZERO)
	_make_nail()
	_make_tag()
	_tray = handle("Check your hat", Vector3(0.44, 0.2, 0.42), COUNTER + Vector3(0, 0.1, 0), _use_tray)
	_voice = Voice.add_to(self, Vector3(-0.8, 1.5, 0.7))
	var ding := handle("Ring for the next tag", Vector3(0.14, 0.12, 0.14), COUNTER + Vector3(0.5, 0.05, 0), _ring)
	var bell := pivot(COUNTER + Vector3(0.5, 0, 0))
	lathe([Vector2(0.046, 0), Vector2(0.05, 0.008), Vector2(0.042, 0.016), Vector2(0.041, 0.03), Vector2(0.028, 0.044), Vector2(0, 0.052)], Vector3.ZERO, LullFront.COPPER, bell)
	ball(0.008, Vector3(0, 0.056, 0), LullFront.NICKEL, bell)
	ding.name = "Bell"
	_make_dish()
	LullFront.on_raid(self, func(_hiding: bool) -> void: _describe())
	_describe()


static func spot(i: int) -> Vector3:
	return Vector3(LEFT + (i % COLUMNS) * PITCH, ROWS[floori(float(i) / COLUMNS)] + 0.035, DEEP)


func _make_nail() -> void:
	tube([NAIL + Vector3(0, 0, -0.03), NAIL + Vector3(0, 0.01, 0.05)], 0.006, LullFront.COPPER)
	words("45", 0.06, NAIL + Vector3(0, 0.17, 0.0), Color("d8c9a4"), "hand")
	_my_node = pivot(NAIL + Vector3(0, 0.0, 0.07))
	_my_node.rotation.x = 1.15


func _make_tag() -> void:
	_tag = pivot(COUNTER + Vector3(0, 0.004, 0.02))
	rounded(Vector3(0.07, 0.003, 0.04), 0.0014, Vector3(-0.13, 0.002, 0.02), LullFront.BRASS, _tag)
	var card := pivot(Vector3(0.0, 0.0, 0), _tag)
	card.rotation.y = PI - 0.08 # It is read from behind the counter.
	box(Vector3(0.2, 0.0012, 0.12), Vector3(0, 0.001, 0), "#efe6cc r0.9", card)
	_tag_words = words("", 0.0135, Vector3(0, 0.0022, 0), LullFront.INK, "hand", card)
	_tag_words.rotation.x = -PI / 2.0
	_tag_words.width = 0.18 / _tag_words.pixel_size
	_tag_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tag.hide()


func _make_dish() -> void:
	var at := COUNTER + Vector3(-0.52, 0, 0.04)
	lathe([Vector2(0, 0.0), Vector2(0.05, 0), Vector2(0.082, 0.02), Vector2(0.085, 0.026), Vector2(0.078, 0.022), Vector2(0.048, 0.006), Vector2(0, 0.005)], at, "#2c3a66 r0.12 m0.2")
	_dish = MultiMesh.new()
	_dish.transform_format = MultiMesh.TRANSFORM_3D
	_dish.mesh = Blocks.cylinder_mesh(Vector3(0.022, 0.002, 0.022), LullFront.NICKEL)
	_dish.instance_count = 24
	var dice := RandomNumberGenerator.new()
	dice.seed = 45
	for i: int in 24:
		var way := Vector2.from_angle(dice.randf() * TAU) * dice.randf_range(0.0, 0.045)
		_dish.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(dice.randf_range(-0.2, 0.2), 0, dice.randf_range(-0.2, 0.2))), at + Vector3(way.x, 0.008 + i * 0.0011, way.y)))
	var coins := MultiMeshInstance3D.new()
	coins.multimesh = _dish
	add_child(coins)
	handle("Count the tips", Vector3(0.2, 0.1, 0.2), at + Vector3(0, 0.04, 0), func(_player: Player) -> void:
		sound("jazz_front_tag", at, -10.0, 1.2)
		Captions.say(self, "$%d.%02d. Dolly counts it twice and splits it with the kitchen." % [tips / 100, tips % 100] if tips > 0 else "One button and a peppermint. A slow night."))


# --- Behind the counter

func _use_peg(player: Player, i: int) -> void:
	var held := Hands.carried(self)
	var id := String(held.data.get("hat", "")) if held != null and held.id == &"jazz_hat" else ""
	if _here[i]:
		if id != "" and held.data.has("peg"): # One at a time.
			_put_back(int(held.data.peg))
			Hands.of(player).discard()
		_here[i] = false
		_show_hat.call(i, false)
		var item := LullFrontHats.held(HATS[i])
		item.data["peg"] = i
		Hands.of(player).take(item)
		sound("jazz_front_fold", spot(i), -14.0, 1.4)
		if i == FORTY_FOUR:
			Captions.say(self, "Hat 44. Never collected. There is no dust on it, and a leaf of ivy inside the band.", 6.0)
			await get_tree().create_timer(4.5, false).timeout
			if is_inside_tree() and not _here[FORTY_FOUR]:
				_voice.speak("jazz_front/dolly_44")
		else:
			Captions.say(self, item.title + ".")
	elif id == HATS[i] and held.data.has("peg"):
		Hands.of(player).discard()
		_put_back(i)
	else:
		Captions.say(self, "Out dancing.")
	_describe()


func _put_back(i: int) -> void:
	_here[i] = true
	_show_hat.call(i, true)
	sound("jazz_front_fold", spot(i), -14.0, 1.3)
	_describe()


func _ring(_player: Player) -> void:
	sound("desk_bell", COUNTER + Vector3(0.5, 0, 0), -8.0, 1.12)
	behind = true
	if order >= 0:
		_read()
	elif not _waiting:
		Captions.say(self, "They never send one up while you are looking.")
		_call_next()


## The next tag comes up once nobody is looking at the counter.
func _call_next(wait := 1.0) -> void:
	if _waiting or order >= 0:
		return
	_waiting = true
	await get_tree().create_timer(wait, false).timeout
	if not is_inside_tree():
		return
	LullFront.unseen(self, COUNTER + Vector3(0, 0.05, 0), func() -> void:
		_waiting = false
		order = next % ORDERS.size()
		next += 1
		sound("jazz_front_tag", COUNTER, -4.0)
		_describe())


func _read() -> void:
	Captions.say(self, "The number is worn off. It says: “%s”" % ORDERS[order][0], 7.0)


# --- The counter

func _use_tray(player: Player) -> void:
	var held := Hands.carried(self)
	if _handed >= 0:
		Captions.say(self, "It is on its way out. Look somewhere else.")
	elif held == null:
		if order >= 0:
			_read()
		elif mine != "": # No tag, but Dolly knows a face.
			_voice.speak("jazz_front/dolly_no_tag")
			_give_mine(player)
		else:
			_voice.speak("jazz_front/dolly_empty")
	elif held.id == &"jazz_tag" and mine != "":
		Hands.of(player).discard()
		sound("jazz_front_tag", COUNTER, -4.0)
		_voice.speak("jazz_front/dolly_back")
		_give_mine(player)
	elif held.data.has("peg"):
		if order >= 0:
			_hand_over(player)
		else:
			Captions.say(self, "Nobody has asked for that one.")
	else:
		_check(player)


func _hand_over(player: Player) -> void:
	var held := Hands.of(player).give()
	var peg := int(held.data.peg)
	held.queue_free()
	if peg == FORTY_FOUR:
		_voice.speak("jazz_front/dolly_not_that")
		_put_back(peg)
		return
	_handed = peg
	var hat := LullFrontHats.node(HATS[peg])
	hat.position = COUNTER + Vector3(0, 0.012, -0.03)
	hat.rotation.y = 0.2
	add_child(hat)
	sound("jazz_front_fold", COUNTER, -8.0, 1.2)
	_tag.hide()
	_describe()
	Captions.say(self, "You set it on the counter.")
	await get_tree().create_timer(0.8, false).timeout
	if not is_inside_tree():
		return
	LullFront.unseen(self, COUNTER + Vector3(0, 0.08, 0), func() -> void:
		hat.queue_free()
		_handed = -1
		if peg == int(ORDERS[order][1]):
			_paid(peg)
		else:
			_put_back(peg)
			_voice.speak("jazz_front/dolly_wrong_%d" % (served % 2 + 1))
			_describe())


func _paid(peg: int) -> void:
	served += 1
	tips += int(ORDERS[order][2])
	order = -1
	sound("jazz_front_tip", COUNTER + Vector3(-0.52, 0, 0), -2.0)
	Lull.mark(self, "hat")
	_describe()
	if served % 3 == 1:
		_voice.speak("jazz_front/dolly_good_%d" % (floori(served / 3.0) % 2 + 1))
	_call_next(4.0)
	await get_tree().create_timer(45.0, false).timeout
	if is_inside_tree() and not _here[peg]: # They come back. They always do.
		LullFront.unseen(self, spot(peg), func() -> void: _put_back(peg))


## Takes in whatever the player hands over the counter.
func _check(player: Player) -> void:
	if mine != "":
		Captions.say(self, "One nail to a customer.")
		return
	_my_thing = Hands.of(player).give()
	mine = "?"
	if _my_thing.id == &"jazz_hat": # One like it comes back.
		mine = String(_my_thing.data.hat)
		_my_thing.queue_free()
		_my_thing = null
	_hang()
	sound("jazz_front_tag", COUNTER, -4.0)
	Hands.of(player).take(_brass())
	_voice.speak("jazz_front/dolly_check")
	Lull.mark(self, "hat")
	_describe()


func _hang() -> void:
	for old: Node in _my_node.get_children():
		if old != _my_thing:
			old.queue_free()
	if mine == "?" and _my_thing != null:
		_my_thing.transform = Transform3D(Basis(Vector3.RIGHT, -1.15), Vector3.ZERO)
		_my_node.add_child(_my_thing)
	elif mine != "":
		_my_node.add_child(LullFrontHats.node(mine))


func _give_mine(player: Player) -> void:
	var item := _my_thing
	if item == null:
		item = LullFrontHats.held(mine)
	mine = ""
	_my_thing = null
	for old: Node in _my_node.get_children():
		_my_node.remove_child(old)
		if old != item:
			old.queue_free()
	Hands.of(player).take(item)
	_describe()


func _brass() -> Held:
	var held := Held.new(&"jazz_tag", "Tag 45", Vector3(0.06, 0.004, 0.09))
	held.data = {"number": 45}
	part(Shapes.prism(PackedVector2Array([Vector2(-0.024, -0.04), Vector2(0.024, -0.04), Vector2(0.028, 0.02), Vector2(0.014, 0.04), Vector2(-0.014, 0.04), Vector2(-0.028, 0.02)]), 0.003, Blocks.material(LullFront.BRASS)), Vector3(0, 0.0015, 0), held).rotation.x = -PI / 2.0
	cylinder(0.005, 0.0034, Vector3(0, 0.0017, -0.028), LullFront.BLACK, held)
	words("45", 0.026, Vector3(0, 0.0034, 0.012), Color("3a2a14"), "bold", held).rotation.x = -PI / 2.0
	words("THE LULL", 0.0085, Vector3(0, 0.0034, -0.012), Color("3a2a14"), "deco", held).rotation.x = -PI / 2.0
	held.pose = Transform3D(Basis.from_euler(Vector3(1.15, 0.1, 0)), Vector3(0.1, -0.1, -0.28))
	held.mass = 0.03
	return held


func _process(_delta: float) -> void:
	var held := Hands.carried(self)
	if held == null:
		_tray.prompt = "Read the tag" if order >= 0 else "Ask for your things" if mine != "" else "Check your hat"
	elif held.id == &"jazz_tag":
		_tray.prompt = "Hand in your tag"
	elif held.data.has("peg"):
		_tray.prompt = "Hand over the hat"
	else:
		_tray.prompt = "Check the " + held.title.get_slice(",", 0).to_lower()


func _describe() -> void:
	_tag.visible = order >= 0 and _handed < 0
	if order >= 0:
		_tag_words.text = ORDERS[order][0]
	for i: int in _handles.size():
		_handles[i].prompt = "Take hat %d" % (i + 1) if _here[i] else "Put it back"
	_dish.visible_instance_count = clampi(tips / 10, 0, 24)


func capture() -> Dictionary:
	return {"order": order, "next": next, "served": served, "tips": tips, "mine": mine if mine != "?" else "", "behind": behind}


func restore(state: Dictionary) -> void:
	order = clampi(int(state.get("order", -1)), -1, ORDERS.size() - 1)
	next = int(state.get("next", 0))
	served = int(state.get("served", 0))
	tips = int(state.get("tips", 0))
	mine = String(state.get("mine", ""))
	if _my_thing != null:
		_my_thing.queue_free()
	behind = bool(state.get("behind", false))
	_my_thing = null
	_hang()
	_describe()
	if behind and order < 0:
		FloorManager.when_complete(func() -> void:
			if is_instance_valid(self):
				_call_next(3.0))
