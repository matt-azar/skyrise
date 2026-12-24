class_name LibDeskStamper
extends LibDeskProp
## The blotter where books are lent. Lay a book down, turn the rollers of the date stamp
## and bring it down on the book's card. The one book that has been out since 1931 comes
## back here too.

const HINT := "[A] [D]  Choose a roller      [W] [S]  Turn it      [Space]  Stamp      [Esc]  Stop"
const BOOK := Vector3(-0.22, 0.018, 0.02)
const CARD := Vector3(0.06, 0.0185, 0.03)
const REST := Vector3(0.3, 0.05, -0.17)
const READY := Vector3(0.235, 0.017, 0.045)
const WHEEL := 0.0125

var month := 0
var day := 1
var year := 2026
var roller := 1
var is_busy := false

var _station: PropStation
var _book: Node3D
var _volume: Held
var _card: Node3D
var _face: LibDeskBookCard
var _sheet: SubViewport
var _dater: Node3D
var _wheels: Array[Node3D] = []
var _labels: Array[Label3D] = []
var _is_stamped := false


func _ready() -> void:
	_book = pivot(BOOK)
	_book.rotation.y = 0.05
	_card = pivot(CARD)
	_card.rotation.y = -0.04
	_dater = pivot(REST)
	_build_dater()
	live(_prompt, Vector3(0.9, 0.16, 0.5), Vector3(0, 0.08, 0), _use)
	_station = station("Date stamp", HINT, Vector3.ONE * 0.02, Vector3(0, 0.02, 0.0), Vector3(0.05, 0.5, 0.34), Vector3(0.05, 0.03, 0.02))
	_station.collision_layer = 0
	_station.field_of_view = 46.0
	_station.pressed.connect(_key)
	_station.finished.connect(_end, CONNECT_DEFERRED)
	_set_today()


func _build_dater() -> void:
	part(Ironwork.join([
		[Ironwork.spun([Vector2(0, 0.062), Vector2(0.008, 0.062), Vector2(0.007, 0.075), Vector2(0.012, 0.09), Vector2(0.016, 0.115), Vector2(0.013, 0.135), Vector2(0, 0.142)] as Array[Vector2], "#26201a r0.35", 16), Vector3.ZERO],
		[Ironwork.box(Vector3(0.062, 0.006, 0.026), 0.002, "#b8924a r0.3 m0.55"), Vector3(0, 0.06, 0)],
		[Ironwork.box(Vector3(0.004, 0.056, 0.022), 0.0015, "#b8924a r0.3 m0.55"), Vector3(-0.029, 0.034, 0)],
		[Ironwork.box(Vector3(0.004, 0.056, 0.022), 0.0015, "#b8924a r0.3 m0.55"), Vector3(0.029, 0.034, 0)],
		[Ironwork.box(Vector3(0.056, 0.004, 0.012), 0.0, "#5a2a7a r0.8"), Vector3(0, 0.003, 0)],
	]), Vector3.ZERO, _dater)
	for i: int in 3:
		var wide: float = [0.018, 0.012, 0.02][i]
		var x: float = [-0.0175, -0.0005, 0.0175][i]
		var wheel := pivot(Vector3(x, 0.034, 0), _dater)
		var drum := Ironwork.spun([Vector2(0, -wide / 2.0), Vector2(WHEEL, -wide / 2.0), Vector2(WHEEL, wide / 2.0), Vector2(0, wide / 2.0)] as Array[Vector2], "#2b2622 r0.8", 12)
		part(drum, Vector3.ZERO, wheel).rotation.z = PI / 2.0
		_wheels.append(wheel)
		var label := words("", 0.0095, Vector3(x, 0.034, WHEEL + 0.0008), Color("e8dcc0"), "bold", _dater)
		_labels.append(label)


func _set_today() -> void:
	var today := Time.get_date_dict_from_system()
	month = int(today.month) - 1
	day = int(today.day)
	year = int(today.year)
	_show()


## The date on the rollers.
func date() -> String:
	return "%s %d %d" % [LibDeskLoans.MONTHS[month], day, year]


func _show() -> void:
	for i: int in 3:
		_labels[i].text = [LibDeskLoans.MONTHS[month], str(day), str(year)][i]
		_labels[i].modulate = Color("ffd98a") if i == roller and _station != null and _station.in_use() else Color("d8ccb0")


func _prompt() -> String:
	if is_busy or _station.in_use():
		return ""
	if Hands.has(self, LibDeskLoans.OVERDUE):
		return "Give back The Lanthorn Book"
	var book := carried_book()
	if book != null:
		return ("Renew %s" if LibDeskLoans.has(self, book.book_id) else "Borrow %s") % book.title
	return "Try the date stamp" if Hands.carried(self) == null else ""


func _use(player: Player) -> void:
	if is_busy:
		return
	if Hands.has(self, LibDeskLoans.OVERDUE):
		welcome_back(player)
		return
	_set_today()
	_is_stamped = false
	var book := carried_book()
	if book != null:
		_volume = Hands.of(player).give()
		_volume.transform = Transform3D.IDENTITY
		_book.add_child(_volume)
		Blocks.light_from_probes(_volume)
		sound("lib_desk_book_down", BOOK, -5.0)
	_station.use(player)
	if _station.player == null:
		_end()
		return
	_face = LibDeskBookCard.new()
	_face.entry = book.entry if book != null else {"id": "scrap", "title": "Scrap, for practice"}
	var library := Lanthorn.of(self)
	_face.reader = String(library.memory.get("reader", "")) if library != null else ""
	_sheet = drawing(_face, LibDeskBookCard.DOTS, _card)
	sheet_of(_sheet, LibDeskBookCard.SIZE, Vector3.ZERO, _card).rotation.x = -PI / 2.0
	create_tween().tween_property(_dater, "position", READY, 0.35).set_trans(Tween.TRANS_SINE)
	_show()


func _key(event: InputEvent) -> void:
	if is_busy or _is_stamped:
		return
	if event.is_action_pressed(&"left", true):
		roller = maxi(roller - 1, 0)
		_show()
	elif event.is_action_pressed(&"right", true):
		roller = mini(roller + 1, 2)
		_show()
	elif event.is_action_pressed(&"forward", true):
		roll(1)
	elif event.is_action_pressed(&"back", true):
		roll(-1)
	elif event.is_action_pressed(&"fire") and _station._armed:
		stamp()


func roll(by: int) -> void:
	match roller:
		0:
			month = wrapi(month + by, 0, 12)
		1:
			day = wrapi(day + by, 1, 32)
		2:
			var now := int(Time.get_date_dict_from_system().year)
			year = wrapi(year + by, now - 3, now + 4)
	sound("lib_desk_roller", READY, -9.0, randf_range(0.95, 1.1))
	var wheel := _wheels[roller]
	create_tween().tween_property(wheel, "rotation:x", wheel.rotation.x - by * TAU / 12.0, 0.1)
	_show()


## Brings the stamp down on the card. A book laid down here is then on loan.
func stamp() -> void:
	is_busy = true
	_is_stamped = true
	var over := CARD + Vector3(-0.025, 0.1, 0.03)
	var move := create_tween().set_trans(Tween.TRANS_SINE)
	move.tween_property(_dater, "position", REST + Vector3(0, 0.03, 0), 0.16)
	move.tween_property(_dater, "position", REST, 0.07)
	move.tween_property(_dater, "position", over, 0.24)
	move.tween_property(_dater, "position", over - Vector3(0, 0.1, 0), 0.07).set_trans(Tween.TRANS_QUAD)
	await move.finished
	sound("lib_desk_stamp", CARD, 0.0)
	_face.fresh = date()
	_face.queue_redraw()
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	var volume := _volume as LibVolume
	if volume != null:
		LibDeskLoans.lend(self, volume.book_id)
		var wanted := LibDeskLoans.due()
		var says := "%s is due tomorrow. It may leave the floor with you." % volume.title
		if date() != wanted:
			says = LibDeskWords.next_of("wrong_date", int(kept().get("wrong", 0))) % date()
			kept()["wrong"] = int(kept().get("wrong", 0)) + 1
		Captions.say(self, says, 4.5)
	var back := create_tween().set_trans(Tween.TRANS_SINE)
	back.tween_property(_dater, "position", over, 0.2)
	back.tween_property(_dater, "position", REST, 0.3)
	await pause(1.5)
	is_busy = false
	_station.leave()


## The book goes back into the player's hands, lent or not.
func _end() -> void:
	if not is_inside_tree():
		return
	is_busy = false
	for child: Node in _card.get_children():
		child.queue_free()
	_dater.position = REST
	if _volume != null:
		Hands.of(the_player()).take(_volume)
		_volume = null
	_show()
	look_again()


## Ninety-five years late.
func welcome_back(player: Player) -> void:
	is_busy = true
	Hands.of(player).discard()
	var library := Lanthorn.of(self)
	if library != null: # At once, in case the player leaves in the middle.
		library.memory["overdue_back"] = true
	sound("lib_desk_book_down", BOOK, -4.0, 0.85)
	var book := LibDeskEasel.make_book()
	_book.add_child(book)
	Blocks.light_from_probes(book)
	get_tree().call_group(&"lib_desk_lamps", &"bow")
	Captions.say(self, "Every lamp on the desk goes down, and comes up again.", 3.0)
	await pause(3.4)
	get_tree().call_group(&"lib_desk_till", &"reckon")
	Captions.say(self, "34,699 days late, at two cents a day.", 3.4)
	await pause(4.2)
	Captions.say(self, "Fine: %s." % LibDeskLoans.FINE, 2.6)
	await pause(2.8)
	var move := create_tween().set_trans(Tween.TRANS_SINE)
	move.tween_property(_dater, "position", BOOK + Vector3(0, 0.16, 0), 0.4)
	move.tween_property(_dater, "position", BOOK + Vector3(0, 0.035, 0), 0.08)
	await move.finished
	sound("lib_desk_stamp", BOOK, 1.0, 0.9)
	get_tree().call_group(&"lib_desk_till", &"forgive")
	Captions.say(self, "CANCELED. The stamp is still wet. Nobody is holding it.", 4.5)
	if library != null:
		Lanthorn.stamp(self, "overdue")
		library.tell(&"returned", {"id": String(LibDeskLoans.OVERDUE)})
	await pause(1.2)
	create_tween().tween_property(_dater, "position", REST, 0.4).set_trans(Tween.TRANS_SINE)
	await pause(2.4)
	book.queue_free()
	get_tree().call_group(&"lib_desk_easel", &"refresh")
	is_busy = false
	look_again()
