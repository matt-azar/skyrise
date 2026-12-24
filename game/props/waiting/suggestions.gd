extends Prop
## A suggestion box. Whatever goes in is answered by the next visit, on a card
## pinned above it.

const CARD := Vector2(0.34, 0.24)
const LONGEST := 90

var _sent := ""
var _asked := ""
var _reply := ""

var _typing := ""
var _station: PropStation
var _slip: WaitingPanel
var _slip_paper: Slip
var _card: WaitingPanel
var _card_paper: Slip


class Slip extends Control:
	var asked := ""
	var reply := ""
	var is_typing := false

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("f1ead6") if reply.is_empty() else Color("e9cf9c"))
		var face := Lettering.font("hand")
		if reply.is_empty():
			draw_string(Lettering.font("sign"), Vector2(40, 58), "MY SUGGESTION IS", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color("8a7456"))
			draw_multiline_string(face, Vector2(40, 130), asked + ("_" if is_typing else ""), HORIZONTAL_ALIGNMENT_LEFT, size.x - 80, 56, 5, WaitingKit.PEN)
			return
		draw_multiline_string(face, Vector2(40, 74), "\u201c%s\u201d" % asked, HORIZONTAL_ALIGNMENT_LEFT, size.x - 80, 46, 3, WaitingKit.PEN)
		draw_multiline_string(Lettering.font("typed"), Vector2(40, 250), reply, HORIZONTAL_ALIGNMENT_LEFT, size.x - 80, 32, 7, WaitingKit.INK)


func _ready() -> void:
	remember()
	words("SUGGESTIONS", 0.034, Vector3(0, 0.17, 0.1625), Color("efe7d0"), "sign")
	words("Answered by your next visit", 0.017, Vector3(0, 0.12, 0.1625), Color("d9b98a"), "sign_light")
	_slip_paper = Slip.new()
	_slip = WaitingPanel.make(_slip_paper, Vector2i(720, 508), Vector2(0.24, 0.169), 0.2)
	_slip.position = Vector3(0, 0.4, 0.24)
	_slip.rotation.x = -0.35
	_slip.hide()
	add_child(_slip)
	_card_paper = Slip.new()
	_card = WaitingPanel.make(_card_paper, Vector2i(720, 508), CARD, 0.12)
	_card.position = Vector3(0.03, 0.65, 0.018)
	_card.rotation.z = -0.02
	add_child(_card)
	_station = station("Make a suggestion", "Type it      [Enter]  Post it      [Esc]  Keep it to yourself", Vector3(0.4, 0.4, 0.24), Vector3(0, 0.2, 0.1), Vector3(0, 0.56, 0.66), Vector3(0, 0.42, 0.1))
	_station.field_of_view = 46.0
	_station.began.connect(func() -> void:
		_typing = ""
		_slip.position = Vector3(0, 0.4, 0.24)
		_slip.show()
		_draw_slip())
	_station.finished.connect(func() -> void:
		if not _typing.is_empty() or _slip.position.y > 0.38:
			_slip.hide())
	_station.pressed.connect(_on_pressed)
	handle("Read the card", Vector3(CARD.x, CARD.y, 0.05), _card.position, func(player: Player) -> void:
		if _reply.is_empty():
			Captions.say(self, "(A pinned card, still blank.)")
			return
		WaitingReader.open(player, 0, func() -> int: return 1, _page))
	_show_card()


func _page(_number: int) -> Control:
	return DocumentPage.new({"style": "typed", "size": [0.21, 0.297], "pages": [[{"title": "Your suggestion"}, {"hand": _asked, "points": 56}, {"line": true}, {"title": "Our answer"}, {"text": _reply}, {"gap": 20}, {"small": "Suggestions are read in the order they were thought of."}]]}, 0)


func capture() -> Variant:
	return {"sent": _sent, "asked": _asked, "reply": _reply}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	_asked = saved.get("asked", "")
	_reply = saved.get("reply", "")
	if not String(saved.get("sent", "")).is_empty():
		_asked = saved.sent
		_reply = reply_to(_asked)
	_show_card()


static func reply_to(text: String) -> String:
	var said := text.to_lower()
	var spoken := " " + said + " "
	for entry: Array in WaitingKit.data().replies:
		for word: String in entry[0]:
			if word.length() <= 3 and word != "?" and not spoken.contains(" " + word + " ") and not spoken.contains(" " + word + "?"):
				continue
			if said.contains(word):
				return entry[1]
	var others: Array = WaitingKit.data().replies_other
	return others[text.length() % others.size()]


func _show_card() -> void:
	_card_paper.asked = _asked if not _reply.is_empty() else ""
	_card_paper.reply = _reply
	_card.redraw()


func _draw_slip() -> void:
	_slip_paper.asked = _typing
	_slip_paper.is_typing = true
	_slip.redraw()


func _on_pressed(event: InputEvent) -> void:
	if WaitingKit.is_enter(event):
		post(_typing)
		return
	var after := WaitingKit.typed(_typing, event, LONGEST)
	if after != _typing:
		_typing = after
		_draw_slip()


func post(text: String) -> void:
	var clean := text.strip_edges()
	if clean.is_empty():
		return
	_sent = clean
	_typing = ""
	sound("page", Vector3(0, 0.3, 0.1), -8.0)
	var drop := create_tween()
	drop.tween_property(_slip, "transform", Transform3D(Basis.from_euler(Vector3(PI / 2, 0, 0)) * Basis.from_scale(Vector3(0.7, 1, 1)), Vector3(0, 0.38, 0.1)), 0.35)
	drop.tween_property(_slip, "position:y", 0.2, 0.3)
	drop.tween_callback(func() -> void:
		_slip.hide()
		_slip.transform = Transform3D(Basis.from_euler(Vector3(-0.35, 0, 0)), Vector3(0, 0.4, 0.24))
		sound("waiting_cup", Vector3(0, 0.1, 0.1), -8.0, 0.7)
		_station.leave()
		Captions.say(self, "(It goes in. It's a while before it lands.)"))
