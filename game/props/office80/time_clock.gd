extends Prop
## A punch clock between two racks of cards. It prints the real time of day,
## and says it is still 1986. Everyone punched out except Ivy.

const CARD := Vector2(0.085, 0.19)
const LEDGE := Vector3(0, -0.075, 0.125) # The mouth a card goes into.
const RACK := 0.32
const PITCH := 0.098
const PAGE := 14
const MONTHS: Array[String] = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]

## The player's punches: [date, in, out].
var punches: Array = []
## Lines Ivy's card has gained since.
var ivy: Array = []
var yours_is_in := false

var _staff: Array = []
var _cards: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _racks: Array[Interactable] = []
var _slot: Interactable
var _hours: Node3D
var _minutes: Node3D
var _shown := -1
var _busy := false


func _ready() -> void:
	remember()
	_staff = Office80Breaks.table("breaks_cards").cards
	var tops := Office80Breaks.printed(self, "card_tops", Vector2i(512, 1024), func() -> Control: return Office80Drawing.of(_paint_tops), 0.12)
	for i: int in _staff.size():
		var spot := _pocket(i, 1 if String(_staff[i].rack) == "in" else -1)
		var node := pivot(spot)
		part(Office80Breaks.picture(Vector2(CARD.x, 0.085), Rect2((i % 2) * 0.5, i / 2 / 5.0, 0.5, 0.2), tops), Vector3(0, -0.012, 0), node).visibility_range_end = 14.0
		_cards.append(node)
		_handles.append(handle("", Vector3(0.095, 0.08, 0.03), Vector3(0, 0.006, 0.01), _take.bind(i), node))
	for side: int in [-1, 1]:
		var rack := handle("Put the card back", Vector3(0.25, 0.56, 0.05), Vector3(side * RACK, 0, 0.075), _put_back.bind(side))
		_racks.append(rack)
	_slot = handle("Look at the clock", Vector3(0.25, 0.36, 0.2), Vector3(0, 0, 0.1), _punch)
	var dial := Office80Breaks.printed(self, "clock_dial", Vector2i(384, 384), func() -> Control: return Office80Drawing.of(_paint_dial), 0.2, true)
	part(Office80Breaks.picture(Vector2(0.156, 0.156), Rect2(0, 0, 1, 1), dial), Vector3(0, 0.068, 0.1015))
	_hours = pivot(Vector3(0, 0.068, 0.104))
	part(Shapes.prism(PackedVector2Array([Vector2(-0.0035, -0.012), Vector2(0.0035, -0.012), Vector2(0.002, 0.038), Vector2(-0.002, 0.038)]), 0.001, Blocks.material("#1a1816 r0.5")), Vector3.ZERO, _hours)
	_minutes = pivot(Vector3(0, 0.068, 0.106))
	part(Shapes.prism(PackedVector2Array([Vector2(-0.0025, -0.014), Vector2(0.0025, -0.014), Vector2(0.0012, 0.06), Vector2(-0.0012, 0.06)]), 0.001, Blocks.material("#1a1816 r0.5")), Vector3.ZERO, _minutes)
	words("OUT", 0.045, Vector3(-RACK, 0.289, 0.018), Color("ffd070"), "bold")
	words("IN", 0.045, Vector3(RACK, 0.289, 0.018), Color("ffd070"), "bold")
	words("PUNCH IN  ·  PUNCH OUT", 0.013, Vector3(0, -0.114, 0.1515), Color("ece6d4"), "sign").visibility_range_end = 8.0
	_show()


func capture() -> Variant:
	return {"punches": punches, "ivy": ivy, "in": yours_is_in}


func restore(state: Variant) -> void:
	punches = state.get("punches", [])
	ivy = state.get("ivy", [])
	yours_is_in = bool(state.get("in", false))
	# You came back, and she was here a minute before you.
	ivy.append(_stamp(-60))
	if ivy.size() > 40:
		ivy = ivy.slice(-40)
	Facts.put("office80.ivy_punches", ivy.size())
	_show()


## The date and time the clock prints, some seconds from now.
static func _stamp(offset := 0) -> Array:
	var zone: int = Time.get_time_zone_from_system().bias * 60
	var now := Time.get_datetime_dict_from_unix_time(int(Time.get_unix_time_from_system()) + zone + offset)
	return ["%s %d" % [MONTHS[int(now.month) - 1], now.day], clock_time(now.hour, now.minute), ""]


static func clock_time(hour: int, minute: int) -> String:
	return "%d:%02d %s" % [12 if hour % 12 == 0 else hour % 12, minute, "AM" if hour < 12 else "PM"]


## Everything printed on a card, oldest first.
func rows_of(i: int) -> Array:
	var id := String(_staff[i].id)
	if id == "you":
		return punches
	return (_staff[i].rows as Array) + (ivy if id == "ivy" else [])


## A card as a sheet that can be carried and read, newest lines on page one.
func card(i: int) -> Dictionary:
	var who: Dictionary = _staff[i]
	var rows := rows_of(i)
	var pages: Array = []
	var end := rows.size()
	while end > 0 or pages.is_empty():
		var start := maxi(end - PAGE, 0)
		var grid: Array = [["1986", "IN", "OUT"]]
		for row: Array in rows.slice(start, end):
			grid.append([String(row[0]), String(row[1]), String(row[2]) if not String(row[2]).is_empty() else ("- - -" if who.id == "ivy" else "")])
		var page: Array = [{"title": "TIME CARD", "center": true, "points": 74}, {"line": true},
			{"hand": String(who.name), "points": 84}, {"small": String(who.dept), "points": 40}, {"line": true},
			{"columns": grid, "points": 52}]
		if grid.size() < 6:
			page.append({"gap": 30})
		if pages.is_empty() and not String(who.get("note", "")).is_empty():
			page.append({"hand": String(who.note), "points": 62, "color": "a03028"})
		pages.append(page)
		end = start
	return {"name": "time card", "style": "typed", "size": [CARD.x, CARD.y], "paper": "e8d49c", "pages": pages, "office80_card": String(who.id)}


func _index(id: String) -> int:
	for i: int in _staff.size():
		if _staff[i].id == id:
			return i
	return -1


## Which card the player is carrying, or -1.
func _carried_card() -> int:
	return _index(String(OfficePaper.sheet_of(Hands.carried(self)).get("office80_card", "")))


static func _pocket(i: int, side: int) -> Vector3:
	return Vector3(side * RACK + (-0.056 if i % 2 == 0 else 0.056), 0.2 - i / 2 * PITCH, 0.036)


func _show() -> void:
	var yours := _index("you")
	_cards[yours].position = _pocket(yours, 1 if yours_is_in else -1)
	for i: int in _staff.size():
		_handles[i].prompt = "Take your card" if i == yours else ("Read %s card" % String(_staff[i].whose))


func _process(_delta: float) -> void:
	var mine := _carried_card()
	for rack: Interactable in _racks:
		rack.enabled = mine >= 0 and not _busy
		rack.collision_layer = Interactable.LAYER if rack.enabled else 0
	_slot.prompt = "Punch the card" if mine >= 0 else "Look at the clock"
	var minute := int(Time.get_unix_time_from_system()) / 60
	if minute == _shown:
		return
	if _shown >= 0:
		sound("office80_ratchet_tick", LEDGE, -12.0, 0.7)
	_shown = minute
	var now := Time.get_time_dict_from_system()
	_minutes.rotation.z = -TAU * now.minute / 60.0
	_hours.rotation.z = -TAU * (now.hour % 12 + now.minute / 60.0) / 12.0


func _take(player: Player, i: int) -> void:
	if _carried_card() >= 0:
		_put_back(player, 1)
	_cards[i].hide()
	_handles[i].enabled = false
	sound("page", _cards[i].position, -8.0, 1.3)
	var held := Office80Sheets.hold(card(i))
	Hands.of(player).take(held)
	if _staff[i].id != "you":
		held.on_use.call(player)
	elif punches.is_empty():
		Captions.say(self, "It is blank, except for your name.")


func _put_back(player: Player, side: int) -> void:
	var i := _carried_card()
	if i < 0:
		return
	if _staff[i].id == "you":
		yours_is_in = side > 0
	Hands.of(player).discard()
	_cards[i].show()
	_handles[i].enabled = true
	sound("page", _cards[i].position, -10.0, 1.1)
	_show()


func _punch(player: Player) -> void:
	if _busy:
		return
	var i := _carried_card()
	if i < 0:
		var now := Time.get_time_dict_from_system()
		Captions.say(self, "%s. It is the only clock here still running." % clock_time(now.hour, now.minute))
		return
	_busy = true
	var mine := Transform3D(Basis.from_euler(Vector3(PI / 2.0 - 0.1, 0, 0)), LEDGE + Vector3(0, 0.045, 0.008))
	var home := await Office80Breaks.reach(player, global_transform * mine, 0.4)
	if _staff[i].id == "you":
		_stamp_yours()
		sound("office80_punch", LEDGE, 0.0, randf_range(0.96, 1.03))
	else:
		sound("office80_button", LEDGE, -4.0, 0.7)
	var knock := create_tween()
	knock.tween_interval(0.12)
	knock.tween_property(Hands.of(player), "position", Vector3(0, -0.012, 0), 0.03)
	knock.tween_property(Hands.of(player), "position", Vector3.ZERO, 0.12)
	await get_tree().create_timer(0.45, false).timeout
	if _staff[i].id == "you":
		var pose := Hands.of(player).item.pose
		Hands.of(player).discard()
		var fresh := Office80Sheets.hold(card(i))
		var rest := fresh.pose
		fresh.pose = pose
		Hands.of(player).take(fresh)
		home = rest
		var last: Array = punches[-1]
		var out := not String(last[2]).is_empty()
		Captions.say(self, "Punched %s at %s." % ["out" if out else "in", last[2] if out else last[1]])
	elif _staff[i].id == "ivy":
		Captions.say(self, "It will not go in. Something is already in the slot.")
	else:
		Captions.say(self, "The clock refuses. It knows this is not you.")
	await Office80Breaks.withdraw(player, home, 0.4)
	_busy = false


func _stamp_yours() -> void:
	var now := _stamp()
	if punches.is_empty() or not String(punches[-1][2]).is_empty():
		punches.append(now)
	else:
		punches[-1][2] = now[1]
	Facts.put("office80.punches", int(Facts.value("office80.punches", 0)) + 1)
	Facts.put("office80.clocked_in", String(punches[-1][2]).is_empty())


func _paint_tops(on: Office80Drawing) -> void:
	for i: int in _staff.size():
		var o := Vector2((i % 2) * 256, i / 2 * 204.8)
		on.draw_rect(Rect2(o, Vector2(256, 205)), Color("e8d49c"))
		on.draw_rect(Rect2(o + Vector2(0, 0), Vector2(256, 34)), Color("b5562a"))
		on.center("TIME CARD", "sign", 26, o + Vector2(128, 17), Color("fff6dc"))
		on.center(String(_staff[i].name), "hand", 66, o + Vector2(128, 78), Color("25356b"), 236)
		on.center(String(_staff[i].dept), "typed", 24, o + Vector2(128, 122), Color("3a2c22"), 236)
		for y: int in [146, 170, 194]:
			on.draw_line(o + Vector2(10, y), o + Vector2(246, y), Color("8a7440"), 2.0)


func _paint_dial(on: Office80Drawing) -> void:
	var middle := Vector2(192, 192)
	on.draw_circle(middle, 190, Color("f0ead8"), true, -1.0, true)
	for i: int in 60:
		var way := Vector2.from_angle(TAU * i / 60.0 - PI / 2.0)
		on.draw_line(middle + way * 184, middle + way * (160 if i % 5 == 0 else 172), Color("1a1816"), 6.0 if i % 5 == 0 else 2.0, true)
		if i % 5 == 0:
			on.center(str(12 if i == 0 else i / 5), "sign", 40, middle + way * 134, Color("1a1816"))
	on.center("Corvane", "serif_bold", 24, middle + Vector2(0, 62), Color("7a2a22"))
