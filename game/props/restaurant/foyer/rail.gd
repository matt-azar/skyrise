class_name RestFoyerRail
extends Prop
## Madame Rose's turning rail. Fourteen coats have lost their numbers. The player turns the
## rail, finds the coat each claim describes, brushes it and gives it its number back.
## Whatever the player carries can hang on the two spare hangers.

const STRAIGHT := 1.35 # Half of the straight part, as in tools/floors/restaurant/foyer.py.
const ROUND := 0.3
const HIGH := 1.9
const APART := 0.18 # Extra room on either side of the coat in front.
const SPARE: Array[int] = [6, 13] # Hangers with no coat.
const EYE := Vector3(0, 1.45, 1.98)
const CLAIM_CARD := Vector3(-0.56, 1.42, 1.0)
const MOTES := 9

## The claims that are settled, by number.
var settled: Array[int] = []
## Which hanger is in front. It counts on without going back to 0.
var turned := 0
var claim := 0
var brushing := false

var _station: PropStation
var _hangers: Array[Node3D] = []
var _coats: Array[Dictionary] = [] # The coat on each hanger, or {}.
var _hung: Dictionary[int, Held] = {}
var _where := 0.0
var _moving: Tween
var _hang: Interactable
var _card: Node3D
var _number: Label3D
var _clue: Label3D
var _seen: Label3D
var _motes: Array[MeshInstance3D] = []
var _brush: Node3D
var _mouse := false
var _last_stroke := 0.0
var _crank: Node3D


func _ready() -> void:
	add_to_group(&"rest_foyer_rail")
	remember()
	var coats: Array = RestFoyerCoats.data().coats
	var next := 0
	for i: int in coats.size() + SPARE.size():
		var hanger := pivot(Vector3.ZERO)
		_hangers.append(hanger)
		if SPARE.has(i):
			_coats.append({})
			part(HotelParts.shared("rest_foyer_hanger", RestFoyerCoats.hanger), Vector3.ZERO, hanger)
		else:
			_coats.append(coats[next])
			part(RestFoyerCoats.mesh(coats[next]), Vector3.ZERO, hanger)
			next += 1
			await FloorManager.breathe(self)
	_arrange(0.0)
	_make_card()
	_make_brush()
	_make_crank()
	await FloorManager.breathe(self)
	_station = station("Look through the coats", "", Vector3(3.3, 1.15, 0.1), Vector3(0, 1.3, 0.66), EYE, Vector3(0, 1.27, 0))
	_station.wants_mouse = true
	_station.field_of_view = 56.0
	_station.began.connect(_start)
	_station.finished.connect(_stop)
	_station.pressed.connect(_on_pressed)
	_hang = handle("", Vector3(3.3, 1.15, 0.1), Vector3(0, 1.3, 0.7), func(player: Player) -> void: hang(player))
	HotelPaper.every(self, 0.3, _look_after)
	_look_after()
	_tag_coats()
	set_process(false)
	Blocks.light_from_probes(self)


func _make_card() -> void:
	_card = pivot(CLAIM_CARD)
	_card.rotation.y = 0.3
	rounded(Vector3(0.4, 0.4, 0.006), 0.003, Vector3.ZERO, "#efe6cc r0.85", _card)
	box(Vector3(0.36, 0.003, 0.001), Vector3(0, -0.045, 0.0035), "#4b2440 r0.6", _card)
	_number = words("", 0.05, Vector3(0, 0.152, 0.004), Color("4b2440"), "deco", _card)
	_clue = _text(0.03, 0.115, Color("25356b"), "hand")
	_seen = _text(0.025, -0.062, Color("2a2018"), "serif_italic")
	_card.hide()


func _text(height: float, top: float, color: Color, font: String) -> Label3D:
	var label := words("", height, Vector3(-0.18, top, 0.004), color, font, _card)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.width = 0.36 / label.pixel_size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.line_spacing = -5.0
	return label


func _make_brush() -> void:
	_brush = pivot(Vector3(0.4, 1.0, 0.6))
	rounded(Vector3(0.17, 0.05, 0.024), 0.01, Vector3(0, 0, 0.02), "rest_wood_loose", _brush)
	box(Vector3(0.155, 0.038, 0.02), Vector3(0, 0, 0.0), "#2a1d14 r1", _brush)
	rounded(Vector3(0.12, 0.022, 0.018), 0.008, Vector3(0.13, 0, 0.02), "rest_wood_loose", _brush)
	HotelPaper.merge(_brush)
	_brush.hide()


func _make_crank() -> void:
	_crank = pivot(Vector3(1.92, 1.03, 0.48))
	cylinder(0.09, 0.014, Vector3.ZERO, "#1e1f21 r0.55 m0.5", _crank).rotation.x = PI / 2.0
	box(Vector3(0.02, 0.12, 0.014), Vector3(0, 0.05, 0.012), "#b99a55 r0.28 m0.9", _crank)
	cylinder(0.014, 0.06, Vector3(0, 0.1, 0.04), "rest_wood_loose", _crank).rotation.x = PI / 2.0
	handle("Turn the rail", Vector3(0.24, 0.3, 0.2), Vector3(1.92, 1.05, 0.5), func(_player: Player) -> void: turn(3))


# --- Where the hangers are


## A place on the rail, `along` meters from the middle of the front. The way out is +Z.
static func spot(along: float) -> Transform3D:
	var whole := 4.0 * STRAIGHT + TAU * ROUND
	along = fposmod(along + whole / 2.0, whole) - whole / 2.0
	var side := 1.0 if along >= 0.0 else -1.0
	var far := absf(along)
	if far <= STRAIGHT:
		return Transform3D(Basis.IDENTITY, Vector3(along, HIGH, ROUND))
	var bend := (far - STRAIGHT) / ROUND
	if bend <= PI:
		return Transform3D(Basis(Vector3.UP, side * bend), Vector3(side * (STRAIGHT + sin(bend) * ROUND), HIGH, cos(bend) * ROUND))
	return Transform3D(Basis(Vector3.UP, PI), Vector3(side * (STRAIGHT - (far - STRAIGHT - PI * ROUND)), HIGH, -ROUND))


func _arrange(where: float) -> void:
	_where = where
	var count := _hangers.size()
	var step := (4.0 * STRAIGHT + TAU * ROUND - 2.0 * APART) / count
	for i: int in count:
		var off := fposmod(i - where + count / 2.0, count) - count / 2.0
		var near := clampf(off, -1.0, 1.0)
		var place := spot(off * step + near * APART)
		# Side by side they overlap like shingles. The one in front faces the player.
		_hangers[i].transform = Transform3D(place.basis * Basis(Vector3.UP, 0.62 * near), place.origin)


func front() -> int:
	return posmod(turned, _hangers.size())


func turn(steps: int) -> void:
	if brushing:
		return
	turned += steps
	var from := _where
	if _moving != null:
		_moving.kill()
	_moving = create_tween().set_trans(Tween.TRANS_SINE)
	_moving.tween_method(_arrange, from, float(turned), 0.32 + 0.1 * absi(steps))
	_crank.rotation.z = -from * 0.7
	_moving.parallel().tween_property(_crank, "rotation:z", -turned * 0.7, 0.32 + 0.1 * absi(steps))
	sound("hotel_coat_rail", Vector3(0, HIGH, 0), -11.0, randf_range(1.1, 1.25))
	_tell()


# --- What the player hangs up


func _free_hanger() -> int:
	for i: int in SPARE:
		if not _hung.has(i):
			return i
	return -1


func _look_after() -> void:
	var held := Hands.carried(self) if HotelPaper.is_near(self, 4.0) else null
	var may := held != null and _free_hanger() >= 0
	HotelPaper.allow(_hang, may)
	if may:
		_hang.prompt = "Hang up the " + held.title.to_lower()


func hang(player: Player) -> void:
	var at := _free_hanger()
	var hands := Hands.of(player)
	if at < 0 or hands.item == null:
		return
	var held := hands.give()
	_hung[at] = held
	_hangers[at].add_child(held)
	held.show()
	held.transform = Transform3D(Basis.IDENTITY, Vector3(0, -0.2 - held.size.y, 0.03))
	var count := _hangers.size()
	turn(posmod(at - turned + count / 2, count) - count / 2)
	sound("hotel_coat", Vector3(0, 1.4, 0.3), -8.0)
	_look_after()


# --- Using it


func capture() -> Dictionary:
	return {"settled": settled, "turned": posmod(turned, _hangers.size())}


func restore(state: Dictionary) -> void:
	settled.clear()
	for number: float in state.get("settled", []):
		settled.append(int(number))
	turned = int(state.get("turned", 0))
	_arrange(turned)
	_tag_coats()


func claims() -> Array:
	return RestFoyerCoats.data().claims


func current() -> Dictionary:
	return claims()[claim]


func _claim_of(coat: String) -> Dictionary:
	for one: Dictionary in claims():
		if one.coat == coat:
			return one
	return {}


func _start() -> void:
	_card.show()
	_next_claim(0)
	_say_hint()


func _stop() -> void:
	_card.hide()
	_brush.hide()
	_mouse = false
	brushing = false
	for mote: MeshInstance3D in _motes:
		mote.queue_free()
	_motes.clear()


func _say_hint() -> void:
	if brushing:
		_station.say_hint("Hold the mouse button and brush, or press Space")
	elif settled.size() == claims().size():
		_station.say_hint("[A] [D]  Turn the rail      [Q]  Step back")
	else:
		_station.say_hint("[A] [D]  Turn the rail      [E]  This one      [W] [S]  Another claim      [Q]  Step back")


## Goes on to a claim that is still open, or stays if there is none.
func _next_claim(step: int) -> void:
	for i: int in claims().size():
		var there := posmod(claim + step + i * (1 if step >= 0 else -1), claims().size())
		if not settled.has(int(claims()[there].number)):
			claim = there
			break
	_tell()


func _tell() -> void:
	if _number == null:
		return
	if settled.size() == claims().size():
		_number.text = "All claimed"
		_clue.text = "Eight coats, eight numbers, and not a hair on any of them."
	else:
		_number.text = "No. %d" % int(current().number)
		_clue.text = current().clue
	var coat := _coats[front()]
	if coat.is_empty():
		_seen.text = "In front: a %s, hanging very straight." % _hung[front()].title.to_lower() if _hung.has(front()) else "In front: a spare hanger."
		return
	var own := _claim_of(coat.id)
	var tagged := not own.is_empty() and settled.has(int(own.number))
	_seen.text = "In front: %s%s. %s" % [String(coat.name).to_lower(), ", No. %d" % int(own.number) if tagged else "", coat.look]


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		if brushing:
			_move_brush((event as InputEventMouseMotion).position)
		return
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_WHEEL_UP and button.pressed:
			turn(1)
		elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN and button.pressed:
			turn(-1)
		elif button.button_index == MOUSE_BUTTON_LEFT:
			_mouse = button.pressed
			if brushing:
				_move_brush(button.position)
			elif button.pressed: # A click to one side turns the rail that way.
				var part_ := button.position.x / get_viewport().get_visible_rect().size.x
				if part_ < 0.35 or part_ > 0.65:
					turn(-1 if part_ < 0.35 else 1)
				else:
					choose()
		return
	if event.is_action_pressed(&"extra"):
		_station.leave()
	elif event.is_action_pressed(&"right", true):
		turn(1)
	elif event.is_action_pressed(&"left", true):
		turn(-1)
	elif event.is_echo():
		return
	elif event.is_action_pressed(&"forward") and not brushing:
		_next_claim(1)
	elif event.is_action_pressed(&"back") and not brushing:
		_next_claim(-1)
	elif brushing and event.is_action_pressed(&"fire"):
		_brush_nearest()
	elif event.is_action_pressed(&"fire") or event.is_action_pressed(&"interact"):
		choose()


## Takes the coat in front for the claim on the card.
func choose() -> void:
	if brushing:
		return
	var at := front()
	var coat := _coats[at]
	if coat.is_empty():
		if _hung.has(at):
			var held := _hung[at]
			_hung.erase(at)
			var player := _station.player
			_station.leave()
			_hangers[at].remove_child(held)
			if player != null:
				Hands.of(player).take(held)
			sound("hotel_coat", Vector3(0, 1.4, 0.3), -8.0)
		else:
			Captions.say(self, "A hanger with nothing on it. Not the famous one.")
		return
	if settled.size() == claims().size():
		Captions.say(self, coat.look)
		return
	if coat.id != current().coat:
		sound("hotel_coat", Vector3(0, 1.3, 0.3), -14.0, 0.85)
		var sway := create_tween().set_trans(Tween.TRANS_SINE)
		for lean: float in [0.07, -0.06, 0.04, -0.02, 0.0]:
			sway.tween_property(_hangers[at], "rotation:z", lean, 0.16)
		Captions.say(self, "Not this one. " + String(coat.look))
		return
	brushing = true
	_say_hint()
	sound("hotel_coat", Vector3(0, 1.3, 0.3), -6.0)
	Captions.say(self, "That's the one. But look at the state of it.")
	_make_motes(coat)
	_brush.show()


func _make_motes(coat: Dictionary) -> void:
	var small: bool = coat.id == "sailor"
	for i: int in MOTES:
		var x := sin(i * 2.4) * (0.1 if small else 0.15)
		var y := -0.3 - (0.42 if small else 0.72) * (i + 0.5) / MOTES
		var mote := part(Shapes.sphere(Vector3(0.034, 0.02, 0.012), Blocks.material(String(coat.get("dust", "#e8e0cc")) + " r1 g0.25"), 8), Vector3(x, y, _depth(String(coat.id), y)), _hangers[front()])
		mote.rotation = Vector3(0, x * 2.0, i * 1.1)
		_motes.append(mote)


## How far the front of a coat stands out at a height.
static func _depth(id: String, y: float) -> float:
	var full := {"opera": 0.15, "peacock": 0.15, "ermine": 0.14, "shawl": 0.135, "oilskin": 0.125}
	return lerpf(0.1, float(full.get(id, 0.118)), clampf((-0.25 - y) / 0.5, 0.0, 1.0)) + 0.012


func _move_brush(mouse: Vector2) -> void:
	var camera := get_viewport().get_camera_3d()
	var from := to_local(camera.project_ray_origin(mouse))
	var way := global_basis.inverse() * camera.project_ray_normal(mouse)
	if way.z > -0.05:
		return
	var at := from + way * ((ROUND + 0.17 - from.z) / way.z)
	_brush.position = at
	if not _mouse:
		return
	for mote: MeshInstance3D in _motes.duplicate():
		var flat := to_local(mote.global_position) - at
		if absf(flat.x) < 0.1 and absf(flat.y) < 0.05:
			_sweep(mote)


func _brush_nearest() -> void:
	if not _motes.is_empty():
		var mote := _motes[0]
		var to := to_local(mote.global_position) + Vector3(0, 0, 0.035)
		var stroke := create_tween().set_trans(Tween.TRANS_SINE)
		stroke.tween_property(_brush, "position", to + Vector3(0, 0.04, 0), 0.07)
		stroke.tween_property(_brush, "position", to - Vector3(0, 0.05, 0), 0.09)
		_sweep(mote)


func _sweep(mote: MeshInstance3D) -> void:
	_motes.erase(mote)
	var now := Time.get_ticks_msec() / 1000.0
	if now - _last_stroke > 0.12:
		_last_stroke = now
		sound("bowling_brush", Vector3(0, 1.2, 0.4), -8.0, randf_range(0.9, 1.15))
	var fall := create_tween().set_parallel()
	fall.tween_property(mote, "position", mote.position + Vector3(randf_range(-0.12, 0.12), -0.45, 0.12), 0.6).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	fall.tween_property(mote, "scale", Vector3.ONE * 0.1, 0.6)
	fall.chain().tween_callback(mote.queue_free)
	if _motes.is_empty():
		_settle()


func _settle() -> void:
	brushing = false
	_mouse = false
	_brush.hide()
	var done := current()
	settled.append(int(done.number))
	_tag_coats()
	sound("hotel_china", Vector3(0, 1.6, 0.3), -14.0, 1.6)
	Captions.say(self, "No. %d. %s" % [int(done.number), done.done], 4.5)
	if settled.size() == claims().size():
		var restaurant := Personne.of(self)
		if restaurant != null:
			restaurant.memory["coats"] = true
			restaurant.tell(&"coats")
	_next_claim(1)
	_say_hint()


## A brass number on every coat that has been claimed.
func _tag_coats() -> void:
	for i: int in _hangers.size():
		if _coats[i].is_empty() or _hangers[i].has_node(^"Tag"):
			continue
		var own := _claim_of(_coats[i].id)
		if own.is_empty() or not settled.has(int(own.number)):
			continue
		var tag := pivot(Vector3(0.1, -0.27, 0.15), _hangers[i])
		tag.name = "Tag"
		cylinder(0.032, 0.003, Vector3.ZERO, "#b99a55 r0.28 m0.9", tag).rotation.x = PI / 2.0
		words(str(int(own.number)), 0.034, Vector3(0, 0, 0.0025), Color("2c2010"), "deco", tag)
		Blocks.light_from_probes(tag)
	for i: int in range(settled.size() - 1, -1, -1): # A save may name a claim that is gone.
		if not claims().any(func(one: Dictionary) -> bool: return int(one.number) == settled[i]):
			settled.remove_at(i)
