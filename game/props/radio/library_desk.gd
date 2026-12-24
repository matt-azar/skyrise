extends Prop
## The librarian's desk: a stamp, a bell, a slot for returns, and a pad of request
## slips. A request gets pulled when nobody is looking.

const STAMPS: Array[String] = ["DUE BACK\nYESTERDAY", "HALFLIGHT 108.3", "RECEIVED\n4:00 A.M.", "OVERDUE", "NO FURTHER\nACTION", "DUE BACK\nWHEN IT RAINS"]
const PAD := Vector3(-0.12, 0.768, -0.02)
const TRAY := Vector3(-0.56, 0.78, 0.08)
const READY := Vector3(0.36, 0.77, 0.13)
const STAMP_AT := Vector3(0.16, 0.768, -0.13)

var asked := ""

var _pad: PropStation
var _line: Label3D
var _choice := 0
var _slip: Node3D
var _stamp: Node3D
var _stamped := 0
var _ink: Label3D
var _note: Label3D
var _waited := 0.0
var _delivery: Node3D
var _voice: Voice
var _rang := 0


func _ready() -> void:
	remember()
	_voice = Voice.add_to(self, Vector3(0, 1.4, 6.0))
	_voice.earshot = 14.0
	_build()
	handle("Return a record", Vector3(0.5, 0.2, 0.05), Vector3(0.42, 0.52, 0.41), _on_return).name = "Returns"
	handle("Stamp something", Vector3(0.12, 0.16, 0.12), STAMP_AT + Vector3(0, 0.06, 0), _on_stamp).name = "Stamp"
	handle("Ring the bell", Vector3(0.11, 0.09, 0.11), Vector3(-0.12, 0.8, 0.26), _on_bell).name = "Bell"
	_pad = station("Fill out a request slip", "[A] [D]  Choose     [Space]  Send it in", Vector3(0.2, 0.06, 0.24), PAD + Vector3(0, 0.02, 0),
			PAD + Vector3(0, 0.4, 0.17), PAD + Vector3(0, 0, 0.005))
	_pad.began.connect(_write)
	_pad.pressed.connect(_on_pressed)
	_pad.finished.connect(func() -> void: _line.text = "")
	set_process(false)


func capture() -> Variant:
	return asked


## What was asked for on the last visit is waiting on this one.
func restore(state: Variant) -> void:
	asked = String(state)
	if not asked.is_empty():
		_show_slip()
		FloorManager.when_complete(_deliver)


func _build() -> void:
	var pad := pivot(PAD)
	box(Vector3(0.15, 0.014, 0.2), Vector3(0, 0.004, 0), "#f3ecd6 r0.9", pad)
	box(Vector3(0.152, 0.016, 0.016), Vector3(0, 0.005, -0.094), "#b8532a r0.7", pad)
	_flat("RECORD REQUEST", 0.013, Vector3(0, 0.0115, -0.07), "sign", pad, "#7a2a22")
	_flat("Please pull:", 0.008, Vector3(-0.03, 0.0115, -0.045), "typed", pad)
	for i: int in 3:
		box(Vector3(0.126, 0.0004, 0.0006), Vector3(0, 0.0112, 0.0 + i * 0.026), "#8a7f6c r0.9", pad)
	_flat("Name: _______", 0.008, Vector3(-0.026, 0.0115, 0.084), "typed", pad)
	_line = _flat("", 0.017, Vector3(0, 0.0117, 0.006), "hand", pad, "#25356b")
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.width = 480
	_line.line_spacing = 8
	var pencil := cylinder(0.0035, 0.16, PAD + Vector3(0.1, -0.002, 0.02), "#d9a441 r0.5")
	pencil.rotation = Vector3(PI / 2.0, 0.2, 0)
	var tray := pivot(TRAY)
	_flat("REQUESTS", 0.016, Vector3(0, 0.004, 0.142), "sign", tray, "#e8dcc0")
	_note = _flat("", 0.02, Vector3(0, 0.0235, 0.01), "hand", tray, "#7a2a22")
	_stamp = pivot(STAMP_AT)
	rounded(Vector3(0.07, 0.022, 0.04), 0.004, Vector3(0, 0.013, 0), "#2a2521 r0.5", _stamp)
	lathe([Vector2(0.012, 0.024), Vector2(0.008, 0.045), Vector2(0.018, 0.075), Vector2(0.02, 0.09), Vector2(0.012, 0.105), Vector2(0, 0.107)],
			Vector3.ZERO, "#8c4a26 r0.35", _stamp)
	_ink = _flat("", 0.019, Vector3(0.02, 0.7715, 0.02), "bold", self, "#a8332a")
	_ink.position = Vector3(0.12, 0.7715, 0.04)
	words("LIBRARIAN", 0.024, Vector3(0.62, 0.787, -0.2135), Color("d9b46a"), "sign")
	words("RETURNS", 0.04, Vector3(0.42, 0.586, 0.3915), Color("e8dcc0"), "round")


func _flat(text: String, height: float, at: Vector3, font: String, parent: Node3D, color := "#3a322a") -> Label3D:
	var label := words(text, height, at, Color(color), font, parent)
	label.rotation.x = -PI / 2.0
	return label


# Returns, stamp and bell


func _on_return(player: Player) -> void:
	var slug := RadioRecord.slug_of(Hands.of(player).item)
	if slug.is_empty():
		Captions.say(self, "Returns. Records only." if Hands.of(player).item == null else "It does not fit. Records only.")
		return
	Hands.of(player).discard()
	sound("radio_lib_sleeve", Vector3(0.42, 0.5, 0.3), -4.0, 0.9)
	Captions.say(self, "Something on the other side takes it.")
	await get_tree().create_timer(1.6, false).timeout
	get_tree().call_group(&"radio_record_bins", &"file", slug)
	fact("radio.record_returned")


func _on_stamp(player: Player) -> void:
	var held := Hands.of(player).item
	var words_now := STAMPS[_stamped % STAMPS.size()]
	_stamped += 1
	var press := create_tween().set_trans(Tween.TRANS_QUAD)
	var over := Vector3(_ink.position.x, STAMP_AT.y, _ink.position.z)
	press.tween_property(_stamp, "position", over + Vector3(0, 0.09, 0), 0.16)
	press.tween_property(_stamp, "position", over, 0.06)
	press.tween_callback(func() -> void:
		sound("radio_lib_stamp", over, -4.0)
		_ink.text = words_now
		_ink.rotation.y = randf_range(-0.25, 0.25))
	press.tween_property(_stamp, "position", over + Vector3(0, 0.09, 0), 0.18)
	press.tween_property(_stamp, "position", STAMP_AT, 0.2)
	if held != null and held.data.has("text"):
		held.data["stamp"] = words_now
		Captions.say(self, "You stamp the paper too: " + words_now.replace("\n", " ").capitalize() + ".")
	elif not RadioRecord.slug_of(held).is_empty():
		Captions.say(self, "You stamp the desk. Not the record. The record is fine.")


func _on_bell(_player: Player) -> void:
	sound("order_bell", Vector3(-0.12, 0.8, 0.26), -8.0, 1.15)
	_rang += 1
	var ring := _rang
	await get_tree().create_timer(3.5, false).timeout
	if ring == _rang and not _voice.is_speaking():
		_voice.speak("radio_library/bell" if _rang < 3 else "radio_library/bell_again")


# Requests


func _write() -> void:
	if not asked.is_empty():
		_pad.say_hint("One request at a time. It is being seen to.")
		_line.text = String(RadioRecord.find(asked).get("title", ""))
		return
	_line.text = _title()
	_pad.say_hint("[A] [D]  Choose     [Space]  Send it in")


func _title() -> String:
	return String(RadioRecord.all()[_choice].title)


func _on_pressed(event: InputEvent) -> void:
	if not asked.is_empty():
		return
	var step := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
	if step != 0:
		_choice = posmod(_choice + step, RadioRecord.all().size())
		_line.text = _title()
		sound("page", PAD, -16.0, 1.3)
	elif event.is_action_pressed(&"fire") and not event.is_echo() and _pad.is_held():
		request(RadioRecord.all()[_choice].slug)
		_pad.leave()


## Puts a slip in the tray. The record turns up once the player looks away.
func request(slug: String) -> void:
	asked = slug
	_waited = 0.0
	_note.text = ""
	sound("page", TRAY, -6.0)
	_show_slip()
	Captions.say(self, "The slip goes in the tray. Requests are pulled when the library is quiet.")
	fact("radio.request")
	set_process(true)


func _show_slip() -> void:
	if _slip == null:
		_slip = pivot(TRAY + Vector3(0, 0.012, 0.0))
		box(Vector3(0.15, 0.002, 0.2), Vector3.ZERO, "#f3ecd6 r0.9", _slip)
		_slip.rotation.y = 0.12


func _process(delta: float) -> void:
	_waited += delta
	var camera := get_viewport().get_camera_3d()
	if _waited < 6.0 or camera == null:
		return
	var way := global_position + Vector3.UP * 0.8 - camera.global_position
	if way.length() > 2.6 and way.normalized().dot(-camera.global_basis.z) < 0.55:
		_deliver()


func _deliver() -> void:
	set_process(false)
	if asked.is_empty():
		return
	var slug := asked
	asked = ""
	if _slip != null:
		_slip.queue_free()
		_slip = null
	if RadioRecord.is_out(self, slug):
		var carried := RadioRecord.slug_of(Hands.carried(self)) == slug
		_note.text = "You\nhave it." if carried else "It's out.\nListen."
		sound("order_bell", Vector3(0, 0.8, 0.2), -10.0, 1.15)
		return
	_clear_delivery(true)
	get_tree().call_group(&"radio_record_bins", &"remove", slug)
	_note.text = "Pulled\nfor you."
	sound("order_bell", Vector3(0, 0.8, 0.2), -8.0, 1.15)
	_delivery = pivot(READY)
	_delivery.name = "Delivery"
	var held := RadioRecord.held(slug)
	_delivery.add_child(held)
	_delivery.rotation.y = 0.2
	Blocks.light_from_probes(held)
	handle("Take " + held.title, Vector3(0.32, 0.05, 0.32), Vector3(0, 0.02, 0), func(player: Player) -> void:
		_delivery.remove_child(held)
		Hands.of(player).take(held)
		sound("radio_lib_sleeve", READY, -8.0)
		_clear_delivery(false), _delivery).name = "Take"


func _clear_delivery(refile: bool) -> void:
	if _delivery == null:
		return
	for held: Node in _delivery.find_children("*", "Held", true, false):
		if refile:
			get_tree().call_group.call_deferred(&"radio_record_bins", &"file", RadioRecord.slug_of(held as Held))
	_delivery.name = "Gone"
	_delivery.queue_free()
	_delivery = null
