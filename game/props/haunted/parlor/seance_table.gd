class_name HauntedSeanceTable
extends HauntedProp
## A round table for talking to the dead. The board spells answers, and knows
## which spirits still wait and what they want. The table knocks back, tips
## under your hands, and keeps a trumpet and a tambourine that hang in the air
## while nobody looks. The player's side is +Z.

const GROUP := &"haunted_seance"
const TOP := 0.755
const RADIUS := 0.68
const BOARD := Vector3(0, TOP + 0.02, 0.1)
const HOME := Vector2(0, 0.02)
const PAGE := 8 # Questions offered at once.
const GOLD := "haunted_brass"

var answer := "" ## What it spells, or spelled last.
var typed := ""
var knocks := 0

var _table: Node3D
var _planchette: Node3D
var _station: PropStation
var _page := 0
var _speaker := ""
var _spelling := false
var _turn := 0 # Counts askings, so an old answer stops when a new one starts.
var _places: Dictionary = {}
var _count_down := 0.0
var _tilting := false
var _floaters: Array[Floater] = []
var _alone := 0.0
var _jingle := 6.0


## Something on the table that floats while unseen.
class Floater:
	var node: Node3D
	var rest: Transform3D
	var up := Vector3.ZERO
	var drop := ""
	var aloft := false
	var falling := false
	var seen_for := 0.0
	var wired := 0.0


static func near(node: Node) -> HauntedSeanceTable:
	return node.get_tree().get_first_node_in_group(GROUP) as HauntedSeanceTable


func _ready() -> void:
	add_to_group(GROUP)
	_places = HauntedParlorArt.words().board
	_build_table()
	_build_board()
	_build_floaters()
	_build_hands()
	_station = station("Ask the spirit board", "Pick a question, or type your own and press [Enter]      [Esc]  Leave",
			Vector3(0.62, 0.05, 0.42), BOARD, Vector3(0, 1.36, 0.52), BOARD + Vector3(0, 0, 0.13)) # The questions go below the board.
	_station.field_of_view = 56.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_offer)
	_station.finished.connect(func() -> void: _put_away.call_deferred())
	handle("Knock on the table", Vector3(0.3, 0.07, 0.22), Vector3(0.4, TOP + 0.02, 0.44), func(_by: Player) -> void: knock())
	handle("Lay your hands on the table", Vector3(0.3, 0.07, 0.22), Vector3(-0.4, TOP + 0.02, 0.44), func(_by: Player) -> void: tilt())
	Blocks.light_from_probes(self)


# --- The board


## Answers a question from the list or one the player typed.
func ask(question: Dictionary) -> void:
	_spell(_answer_to(question))


func ask_words(text: String) -> void:
	_spell(_answer_to(_hear(text)))


## Turns words into a question like those in data/haunted_parlor.json.
func _hear(text: String) -> Dictionary:
	var words := text.to_lower().replace("?", " ").replace("'", " ").replace(",", " ").split(" ", false)
	var heard: Dictionary = HauntedParlorArt.words().heard
	for entry: Array in heard.words:
		for word: String in entry[0]:
			if word in words:
				return {"topic": entry[1]} if entry[1] is String else {"say": entry[1]}
	return {"say": heard.get("else")}


func _answer_to(question: Dictionary) -> String:
	var waiting := waiting_spirits()
	var wants: Dictionary = HauntedParlorArt.words().wants
	var topic := String(question.get("topic", ""))
	if topic.begins_with("#"):
		_speaker = topic.substr(1)
		return "AT REST" if _speaker not in waiting else String(wants[_speaker][0])
	if topic.is_empty():
		return (question.say as Array).pick_random()
	if waiting.is_empty():
		return "NONE" if topic == "count" else (HauntedParlorArt.words().peace as Array).pick_random()
	if topic == "count":
		return str(waiting.size())
	if _speaker not in waiting or topic == "who":
		var others := waiting.filter(func(id: String) -> bool: return id != _speaker)
		_speaker = others.pick_random() if not others.is_empty() else waiting[0]
	match topic:
		"who":
			return _speaker.to_upper()
		"want":
			return "%s  %s" % [_speaker.to_upper(), wants[_speaker][0]]
		_:
			return wants[_speaker][1]


## The spirits that still want something.
func waiting_spirits() -> Array[String]:
	var house := HauntedHouse.of(self)
	var found: Array[String] = []
	for id: String in HauntedHouse.data().spirits:
		if house == null or not house.is_rested(id):
			found.append(id)
	return found


func _spell(text: String) -> void:
	_turn += 1
	var mine := _turn
	answer = text
	_spelling = true
	Captions.offer(self, [])
	HauntedParlorFire.turn_blue(self, 4.0 + text.length() * 0.5)
	var house := HauntedHouse.of(self)
	if house != null:
		house.tell(&"seance", {"answer": text})
		house.gutter(global_position, 5.0, 2.0)
	var stops: Array = [text] if _places.has(text) else Array(text.split(""))
	var shown := ""
	await _wait(0.5)
	for stop: String in stops:
		if mine != _turn:
			return
		if stop == " ":
			await _glide(HOME + Vector2(randf_range(-0.05, 0.05), 0.0), 0.16)
		elif _places.has(stop):
			await _glide(Vector2(_places[stop][0], _places[stop][1]), 0.12 + 0.16 * randf())
			await _wait(0.13)
		if mine != _turn:
			return
		shown += stop
		Captions.say(self, shown, 5.0)
	await _wait(0.8)
	if mine == _turn:
		_spelling = false
		_glide(HOME, 0.6)
		if _station.in_use():
			_offer()


func _glide(to: Vector2, seconds: float) -> void:
	var from := Vector2(_planchette.position.x, _planchette.position.z)
	seconds += from.distance_to(to) * 0.9
	sound("haunted_parlor_glide", BOARD, -15.0, clampf(0.4 / seconds, 0.7, 1.4))
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_planchette, ^"position", Vector3(to.x, _planchette.position.y, to.y), seconds)
	tween.parallel().tween_property(_planchette, ^"rotation:y", -to.x * 1.1 + randf_range(-0.12, 0.12), seconds)
	await tween.finished


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


func _offer() -> void:
	typed = ""
	var questions: Array = HauntedParlorArt.words().questions
	var lines := questions.slice(_page * PAGE, (_page + 1) * PAGE).map(func(q: Dictionary) -> String: return q.ask)
	Captions.offer(self, lines + ["Other questions"])


## Takes the questions off the screen, unless the whole floor is going.
func _put_away() -> void:
	if is_inside_tree() and not _station.in_use():
		Captions.offer(self, [])


func _on_pressed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	var pick := Captions.picked(event)
	if typed.is_empty() and pick >= 0:
		var questions: Array = HauntedParlorArt.words().questions
		if pick == PAGE:
			_page = (_page + 1) % ceili(questions.size() / float(PAGE))
			_offer()
		elif _page * PAGE + pick < questions.size():
			ask(questions[_page * PAGE + pick])
		return
	if key.keycode == KEY_ENTER or key.keycode == KEY_KP_ENTER:
		if not typed.strip_edges().is_empty():
			var asked := typed
			typed = ""
			ask_words(asked)
		return
	if key.keycode == KEY_BACKSPACE:
		typed = typed.left(-1)
	elif key.unicode >= 32 and typed.length() < 60 and not (typed.is_empty() and key.unicode == 32):
		typed += char(key.unicode)
	else:
		return
	Captions.offer(self, [])
	Captions.say(self, typed + "_", 60.0)


# --- Knocking and tipping


func knock() -> void:
	knocks += 1
	_count_down = 1.25
	sound("haunted_parlor_rap", Vector3(0.4, TOP, 0.44), -5.0, randf_range(1.25, 1.35))


## Raps from underneath.
func rap(times: int) -> void:
	for i: int in times:
		if not is_inside_tree():
			return
		sound("haunted_parlor_rap", Vector3(0, 0.35, 0), -1.0, randf_range(0.8, 0.86))
		_planchette.position.x += randf_range(-0.004, 0.004)
		await _wait(0.42)


func _knocked_enough() -> void:
	var times := knocks
	knocks = 0
	var house := HauntedHouse.of(self)
	if times == 13:
		if house != null:
			house.gutter(global_position, 9.0, 4.0)
		HauntedParlorFire.turn_blue(self, 9.0)
		Captions.say(self, "Nobody answers that one.")
		return
	# Once in a while there is one more than you gave.
	await rap(times + (1 if times > 2 and randf() < 0.3 else 0))


## The table leans over on two feet and comes back down.
func tilt() -> void:
	if _tilting:
		return
	_tilting = true
	var way := -1.0 if randf() < 0.5 else 1.0
	HauntedParlorFire.turn_blue(self, 6.0)
	await _wait(1.0)
	sound("haunted_parlor_groan", Vector3(0, 0.5, 0), -4.0, randf_range(0.9, 1.05))
	# It turns about the feet on one side.
	var edge := Vector3(way * 0.36, 0, 0)
	var lean := func(angle: float) -> void:
		_table.transform = Transform3D(Basis(Vector3.BACK, angle), edge - Basis(Vector3.BACK, angle) * edge)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_method(lean, 0.0, -way * 0.13, 1.5)
	tween.tween_method(lean, -way * 0.13, -way * 0.08, 0.5)
	tween.tween_method(lean, -way * 0.08, -way * 0.15, 0.6)
	tween.tween_method(lean, -way * 0.15, 0.0, 0.28).set_ease(Tween.EASE_IN)
	await tween.finished
	sound("haunted_parlor_thump", Vector3(-way * 0.4, 0.1, 0), -2.0)
	_tilting = false


# --- The trumpet and the tambourine


## A lever in the medium's cabinet hoists one up on a wire, for all to see.
func hoist(which: int) -> void:
	var thing := _floaters[which]
	thing.wired = 5.0
	if not thing.aloft:
		thing.aloft = true
		var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tween.tween_property(thing.node, ^"position", thing.up, 0.8)
		sound("haunted_parlor_jingle" if which == 1 else "haunted_parlor_lever", thing.rest.origin, -10.0)


func _process(delta: float) -> void:
	if _count_down > 0.0:
		_count_down -= delta
		if _count_down <= 0.0:
			_knocked_enough()
	var house := HauntedHouse.of(self)
	if house == null or house.distance(global_position) > 12.0:
		return
	var watched := house.is_watched(to_global(Vector3(0, 1.45, -0.2)))
	_alone = 0.0 if watched or _station.in_use() else _alone + delta
	var clock := Time.get_ticks_msec() / 1000.0
	for i: int in _floaters.size():
		var thing := _floaters[i]
		if thing.falling:
			continue
		if not thing.aloft:
			if _alone > 5.0:
				thing.aloft = true
				thing.seen_for = 0.0
				thing.node.position = thing.up
			continue
		thing.wired = maxf(thing.wired - delta, 0.0)
		if thing.wired <= 4.0: # Bobbing, once it is up there.
			var sway := Vector3(sin(clock * 0.7 + i * 2.0) * 0.06, sin(clock * 1.1 + i) * 0.05, cos(clock * 0.5 + i) * 0.05)
			thing.node.position = thing.node.position.lerp(thing.up + sway, 1.0 - exp(-2.0 * delta))
			thing.node.rotation.y += delta * (0.35 if i == 0 else -0.5)
		thing.seen_for = thing.seen_for + delta if watched else 0.0
		if thing.seen_for > 1.5 + i * 0.45 and thing.wired <= 0.0:
			_fall(thing, house.is_at_peace())
	if _alone > 5.0 and house.player_place() == "parlor":
		_jingle -= delta
		if _jingle < 0.0:
			_jingle = randf_range(7.0, 15.0)
			sound("haunted_parlor_jingle", Vector3(0, 1.5, -0.2), -16.0, randf_range(0.9, 1.05))


func _fall(thing: Floater, gently: bool) -> void:
	thing.falling = true
	var tween := create_tween().set_trans(Tween.TRANS_SINE if gently else Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT if gently else Tween.EASE_IN)
	tween.tween_property(thing.node, ^"transform", thing.rest, 2.2 if gently else 0.36)
	tween.tween_callback(func() -> void:
		sound(thing.drop, thing.rest.origin, -16.0 if gently else -5.0)
		thing.falling = false
		thing.aloft = false)


func aloft() -> bool:
	return _floaters[0].aloft


# --- Building


func _build_table() -> void:
	_table = pivot(Vector3.ZERO)
	var wood := "haunted_wood"
	lathe([Vector2(0, TOP - 0.03), Vector2(RADIUS - 0.05, TOP - 0.032), Vector2(RADIUS - 0.012, TOP - 0.026), Vector2(RADIUS, TOP - 0.014), Vector2(RADIUS - 0.004, TOP - 0.004), Vector2(RADIUS - 0.012, TOP), Vector2(0, TOP)], Vector3.ZERO, wood, _table)
	lathe([Vector2(RADIUS - 0.06, TOP - 0.1), Vector2(RADIUS - 0.055, TOP - 0.1), Vector2(RADIUS - 0.05, TOP - 0.03)], Vector3.ZERO, wood, _table)
	for ring: Array in [[RADIUS - 0.075, 0.006, GOLD], [RADIUS - 0.09, 0.002, "#1a0f0a r0.3"]]:
		lathe([Vector2(float(ring[0]) + float(ring[1]), TOP), Vector2(ring[0], TOP + 0.0012), Vector2(float(ring[0]) - float(ring[1]), TOP)], Vector3.ZERO, ring[2], _table)
	lathe([Vector2(0, 0.17), Vector2(0.05, 0.17), Vector2(0.085, 0.2), Vector2(0.1, 0.24), Vector2(0.07, 0.28), Vector2(0.045, 0.32), Vector2(0.05, 0.36), Vector2(0.088, 0.44), Vector2(0.092, 0.5), Vector2(0.06, 0.57), Vector2(0.045, 0.6), Vector2(0.06, 0.63), Vector2(0.14, 0.7), Vector2(0.16, TOP - 0.03)], Vector3.ZERO, wood, _table)
	for i: int in 4:
		var foot := pivot(Vector3.ZERO, _table)
		foot.rotation.y = PI / 4.0 + i * PI / 2.0
		tube([Vector3(0.05, 0.24, 0), Vector3(0.16, 0.235, 0), Vector3(0.27, 0.15, 0), Vector3(0.36, 0.06, 0), Vector3(0.44, 0.045, 0)], 0.032, wood, foot)
		ball(0.045, Vector3(0.45, 0.045, 0), wood, foot)
		for toe: float in [-0.4, 0.0, 0.4]:
			tube([Vector3(0.45, 0.06, 0), Vector3(0.45 + 0.05 * cos(toe), 0.05, 0.05 * sin(toe)), Vector3(0.45 + 0.06 * cos(toe), 0.01, 0.06 * sin(toe))], 0.01, wood, foot)


func _build_board() -> void:
	var board := pivot(BOARD, _table)
	rounded(Vector3(0.63, 0.016, 0.43), 0.005, Vector3(0, -0.009, 0), "haunted_wood", board)
	part(HauntedParlorArt.picture(Vector2(0.62, 0.42), "board.jpg"), Vector3(0, 0.0005, 0), board).rotation.x = -PI / 2.0
	_planchette = pivot(Vector3(HOME.x, 0.016, HOME.y), board)
	var ring: Array[Vector3] = []
	for i: int in 25:
		ring.append(Vector3(cos(TAU * i / 24.0) * 0.027, 0, sin(TAU * i / 24.0) * 0.027))
	tube(ring, 0.0045, GOLD, _planchette)
	cylinder(0.024, 0.0015, Vector3.ZERO, "#dff2f0 r0.05 a0.12", _planchette)
	var outline := PackedVector2Array()
	for i: int in 21: # A teardrop with its point cut out by the ring.
		var t := i / 20.0
		outline.append(Vector2(lerpf(0.022, 0.062, smoothstep(0.0, 0.8, t)) * (1.0 if t < 0.86 else sqrt(maxf(1.0 - pow((t - 0.86) / 0.14, 2.0), 0.0))), -0.018 - t * 0.1))
	for i: int in range(20, -1, -1):
		if i < 20:
			outline.append(Vector2(-outline[i].x, outline[i].y))
	var body := part(HauntedShapes.prism(outline, 0.008, Blocks.material("#caa878 r0.35")), Vector3.ZERO, _planchette)
	body.rotation.x = -PI / 2.0
	lathe([Vector2(0.012, 0.004), Vector2(0.004, 0.009), Vector2(0.005, 0.016), Vector2(0, 0.022)], Vector3(0, 0, 0.074), GOLD, _planchette)
	for foot: Vector3 in [Vector3(0, -0.01, 0.105), Vector3(0.04, -0.01, 0.05), Vector3(-0.04, -0.01, 0.05)]:
		ball(0.006, foot, "haunted_bone", _planchette)


func _build_floaters() -> void:
	# A séance trumpet is a plain tin cone, for voices.
	var horn := pivot(Vector3.ZERO, _table)
	lathe([Vector2(0.016, 0), Vector2(0.019, 0.004), Vector2(0.017, 0.14), Vector2(0.026, 0.145), Vector2(0.034, 0.3), Vector2(0.043, 0.305), Vector2(0.072, 0.5), Vector2(0.077, 0.503), Vector2(0.069, 0.498), Vector2(0.03, 0.29), Vector2(0.013, 0.0)], Vector3.ZERO, "#6f6a5e r0.45 m0.7", horn)
	for band: Vector2 in [Vector2(0.027, 0.15), Vector2(0.044, 0.31), Vector2(0.076, 0.5)]:
		lathe([Vector2(band.x, band.y - 0.004), Vector2(band.x + 0.003, band.y), Vector2(band.x, band.y + 0.004)], Vector3.ZERO, "#d8dcd0 r0.6 g0.35", horn) # Luminous paint, to be seen in the dark.
	# It stands on its bell.
	horn.transform = Transform3D(Basis(Vector3.RIGHT, PI), Vector3(-0.32, TOP + 0.503, -0.36))
	_float(horn, Vector3(-0.42, 1.72, -0.42), "haunted_parlor_clatter")
	var drum := pivot(Vector3.ZERO, _table)
	lathe([Vector2(0.118, 0), Vector2(0.124, 0), Vector2(0.124, 0.045), Vector2(0.118, 0.045), Vector2(0.118, 0)], Vector3.ZERO, "haunted_wood", drum)
	cylinder(0.119, 0.002, Vector3(0, 0.044, 0), "#d9c8a0 r0.6", drum)
	for i: int in 8:
		var around := Basis(Vector3.UP, TAU * i / 8.0)
		for y: float in [0.017, 0.027]:
			cylinder(0.014, 0.0016, around * Vector3(0.124, y, 0), GOLD, drum)
	drum.transform = Transform3D(Basis(Vector3.UP, 0.4), Vector3(0.34, TOP, -0.34))
	_float(drum, Vector3(0.46, 1.5, -0.38), "haunted_parlor_jingle_drop")


func _float(node: Node3D, up: Vector3, drop: String) -> void:
	var thing := Floater.new()
	thing.node = node
	thing.rest = node.transform
	thing.up = up
	thing.drop = drop
	_floaters.append(thing)


## Hands laid flat around the rim, seen only by spirit light.
func _build_hands() -> void:
	var prints := pivot(Vector3(0, TOP + 0.003, 0), _table)
	var pale := "#a8f5d4 r1 g0.9 a0.55"
	for sitter: int in 5:
		var place := pivot(Vector3.ZERO, prints)
		place.rotation.y = PI / 3.0 * (sitter + 1)
		for side: float in [-1.0, 1.0]:
			var hand := pivot(Vector3(side * 0.1, 0, RADIUS - 0.13), place)
			hand.rotation.y = side * 0.18
			part(HauntedShapes.sphere(Vector3(0.075, 0.001, 0.085), Blocks.material(pale), 14), Vector3.ZERO, hand)
			for finger: int in 4:
				var x := (finger - 1.5) * 0.019
				tube([Vector3(x, 0, -0.035), Vector3(x * 1.25, 0, -0.1 + absf(finger - 1.4) * 0.009)], 0.0065, pale, hand).scale.y = 0.1
			tube([Vector3(-side * 0.03, 0, 0.01), Vector3(-side * 0.068, 0, -0.028)], 0.007, pale, hand).scale.y = 0.1
	HauntedVeil.over(prints)
