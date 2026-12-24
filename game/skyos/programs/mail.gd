extends SkyProgram
## A mailbox. Letters are in data/skyos/mail.json under a person, a team, a company
## or "everyone". What the player sends is kept on the computer.

const BOXES: Array[String] = ["Inbox", "Sent", "Drafts"]
const ANSWER_SECONDS := 9.0

var _box := "Inbox"
var _letters: Array[Dictionary] = []
var _tabs: Dictionary[String, Button] = {}
var _list := SkyList.new()
var _reader := VBoxContainer.new()
var _heading: Label
var _about: Label
var _body := RichTextLabel.new()
var _reply: Button
var _writer := VBoxContainer.new()
var _to := LineEdit.new()
var _subject := LineEdit.new()
var _draft := TextEdit.new()
var _open: Dictionary = {}


func _build() -> void:
	var halves := HBoxContainer.new()
	halves.add_theme_constant_override("separation", 0)
	fill(halves)
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 350
	halves.add_child(side)
	var top := strip()
	var rim := MarginContainer.new()
	for edge: String in ["left", "top", "right"]:
		rim.add_theme_constant_override("margin_" + edge, 10)
	rim.add_child(top)
	side.add_child(rim)
	for box: String in BOXES:
		var tab := SkyLook.button(box, _show_box.bind(box))
		tab.toggle_mode = true
		tab.name = box
		_tabs[box] = tab
		top.add_child(tab)
	var write := SkyLook.button("Write", func() -> void: _write_to("", ""))
	write.name = "Write"
	top.add_child(write)
	_list.name = "List"
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.chosen.connect(_read)
	side.add_child(_list)

	var page := SkyLook.panel(SkyLook.NIGHT, 0, 26, 16)
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	halves.add_child(page)
	page.add_child(_reader)
	_reader.add_theme_constant_override("separation", 6)
	_heading = SkyLook.label("", 32)
	_heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_reader.add_child(_heading)
	_about = SkyLook.label("", 20, SkyLook.AMBER, SkyLook.PLAIN)
	_reader.add_child(_about)
	_reader.add_child(HSeparator.new())
	_body.name = "Body"
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_font_override("normal_font", Lettering.font(SkyLook.PLAIN))
	_body.add_theme_font_size_override("normal_font_size", 27)
	_body.add_theme_constant_override("line_separation", 5)
	_reader.add_child(_body)
	_reply = SkyLook.button("Reply", _on_reply)
	_reply.name = "Reply"
	_reply.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_reader.add_child(_reply)

	page.add_child(_writer)
	_writer.add_theme_constant_override("separation", 10)
	_to.placeholder_text = "To"
	_subject.placeholder_text = "Subject"
	_draft.placeholder_text = "Write something."
	_draft.name = "Draft"
	_draft.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_draft.context_menu_enabled = false
	_draft.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for line: LineEdit in [_to, _subject]:
		line.context_menu_enabled = false
		_writer.add_child(line)
	_writer.add_child(_draft)
	var ends := strip()
	ends.add_child(SkyLook.button("Send", _send))
	ends.add_child(SkyLook.button("Discard", _stop_writing))
	_writer.add_child(ends)
	_writer.hide()
	_show_box("Inbox")
	if not _letters.is_empty():
		_list.choose(0)


func _take_keys() -> void:
	if _writer.visible:
		(_draft if not _to.text.is_empty() else _to as Control).grab_focus()
	else:
		_list.take_keys()


func _wake() -> void:
	_receive()


func _show_box(box: String) -> void:
	_box = box
	for id: String in _tabs:
		_tabs[id].set_pressed_no_signal(id == box)
	_letters.clear()
	for letter: Dictionary in SkyOS.shared_with("mail", os.user):
		if letter.get("box", "Inbox") == box:
			_letters.append(letter)
	var kept: String = {"Inbox": "received", "Sent": "sent"}.get(box, "")
	for letter: Dictionary in memory().get(kept, []):
		_letters.append(letter)
	_letters.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _order(a) > _order(b))
	_list_letters(-1)
	_open = {}
	_stop_writing()


## The player's own letters are the newest, whatever today's date is.
func _order(letter: Dictionary) -> String:
	return ("1" if letter.has("mine") else "0") + String(letter.at)


func _list_letters(select: int) -> void:
	var rows: Array[Dictionary] = []
	var read: Array = memory().get_or_add("read", [])
	for letter: Dictionary in _letters:
		rows.append({
			"title": letter.get("from", "") if _box == "Inbox" else "To " + String(letter.get("to", "nobody yet")),
			"detail": letter.subject,
			"side": SkyOS.date_text(letter.at).get_slice(",", 0),
			"new": _box == "Inbox" and not _mark(letter) in read,
		})
	_list.set_rows(rows, select)


func _mark(letter: Dictionary) -> String:
	return (String(letter.at) + String(letter.subject)).md5_text().left(8)


func _read(index: int) -> void:
	_stop_writing()
	_open = _letters[index]
	_heading.text = _open.subject
	var who := "From " + String(_open.from) if _box == "Inbox" else "To " + String(_open.get("to", "nobody yet"))
	_about.text = "%s      %s%s" % [who, SkyOS.date_text(_open.at), "      Delivered, not yet read" if _open.has("mine") and _box == "Sent" else ""]
	_body.text = _open.body
	_body.scroll_to_line(0)
	_reply.visible = _box != "Sent"
	_reply.text = "Finish writing" if _box == "Drafts" else "Reply"
	var read: Array = memory().get_or_add("read", [])
	if _box == "Inbox" and not _mark(_open) in read:
		read.append(_mark(_open))
	_list_letters(index)


func _on_reply() -> void:
	if _box == "Drafts":
		_write_to(_open.get("to", ""), _open.subject)
		_draft.text = _open.body
	elif not _open.is_empty():
		var subject := String(_open.subject)
		_write_to(_open.from, subject if subject.begins_with("Re: ") else "Re: " + subject)


func _write_to(who: String, subject: String) -> void:
	_to.text = who
	_subject.text = subject
	_draft.text = ""
	_reader.hide()
	_writer.show()
	_take_keys()


func _stop_writing() -> void:
	_writer.hide()
	_reader.show()
	if _open.is_empty():
		_heading.text = ""
		_about.text = ""
		_body.text = "" if not _letters.is_empty() else "Nothing here."
		_reply.hide()
	if window == os.active and os.in_use:
		_list.take_keys()


func _send() -> void:
	var who := _to.text.strip_edges()
	if who.is_empty():
		_to.grab_focus()
		os.sound("skyos_no", -12.0)
		return
	var subject := _subject.text.strip_edges()
	(memory().get_or_add("sent", []) as Array).append({
		"to": who, "subject": subject if not subject.is_empty() else "(no subject)", "body": _draft.text,
		"at": SkyOS.stamp_now(), "mine": true,
	})
	# Somebody's automatic answer is on its way, once for each person.
	var answered: Array = memory().get_or_add("answered", [])
	if not who in answered:
		answered.append(who)
		(memory().get_or_add("coming", []) as Array).append(who)
	os.sound("skyos_sent", -12.0)
	_show_box("Sent")
	_list.choose(0)
	_receive()


## Delivers automatic answers after a pause.
func _receive() -> void:
	if (memory().get("coming", []) as Array).is_empty():
		return
	await get_tree().create_timer(ANSWER_SECONDS, false).timeout
	if not is_inside_tree() or not os.in_use:
		return
	var coming: Array = memory().get("coming", [])
	if coming.is_empty():
		return
	var who := String(coming.pop_front())
	var answers: Array = SkyOS.read("mail").away
	(memory().get_or_add("received", []) as Array).append({
		"from": who, "subject": "Out of office", "body": answers[absi(who.hash()) % answers.size()],
		"at": SkyOS.stamp_now(), "mine": true,
	})
	os.sound("skyos_mail", -10.0)
	if _box == "Inbox" and not _writer.visible:
		var kept := _open
		_show_box("Inbox")
		if not kept.is_empty():
			_list.choose(_letters.find(kept))
	_receive()
