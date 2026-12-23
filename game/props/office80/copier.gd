extends Office80PaperProp
## The Duplex 26. Lay a sheet on the glass, choose how many, and copies come out
## in the tray. It jams now and then. With nothing on the glass, it copies a hand.

## The 26th copy ever made anywhere in the building.
const ODD_COPY := 26
const COPIES := "office80.copies"
const HINT := "[0-9] Copies   [A] [D] Lighter, darker   [Enter] Start"
const MOST := 20
const SWEEP := 1.45
const GLASS := Vector3(-0.04, 0.898, -0.045)
const EXIT := Vector3(-0.435, 0.571, -0.04)
const TRAY_TILT := -0.157
const BAR_FROM := -0.262
const BAR_TO := 0.182
const HAND := {
	"name": "copy of a hand", "style": "plain", "paper": "20201f", "ink": "d8d5ca", "accent": "d8d5ca", "copy": 1,
	"picture": "res://art/office80/copy_hand.png",
	"pages": [[{"gap": 380}, {"hand": "(A hand, pressed flat.)", "color": "d8d5ca", "center": true}]],
}
const OTHER := {
	"name": "copy of a hand", "style": "plain", "paper": "20201f", "ink": "d8d5ca", "accent": "d8d5ca", "copy": 1,
	"picture": "res://art/office80/copy_other.png",
	"pages": [[{"gap": 380}, {"hand": "are these coming out all right?", "color": "d8d5ca", "center": true}]],
}

## Copies on the counter before the player's first.
@export var counted := 26417
@export var jams := true

var original: Dictionary = {}
var tray: Array = []
var asked := 1
var light := 0
var stuck: Dictionary = {}
var lid_open := false
var door_open := false
var busy := false

var _made_here := 0
var _since_jam := 0
var _left := 0
var _typing := false
var _station: PropStation
var _keys: Office80Keys
var _digits: Office80Segments
var _meter: Label3D
var _ready_lamp: MeshInstance3D
var _jam_lamp: MeshInstance3D
var _marks: Array[MeshInstance3D] = []
var _lid: Node3D
var _door: Node3D
var _drawer: Node3D
var _drawer_out := false
var _bar: Node3D
var _glow: OmniLight3D
var _on_glass: Node3D
var _in_tray: Node3D
var _wad: Node3D


func _ready() -> void:
	_build_body()
	_build_panel()
	live_handle(_glass_prompt, Vector3(0.46, 0.03, 0.29), GLASS + Vector3(0, 0.005, 0), _use_glass)
	live_handle(func() -> String: return "" if tray.is_empty() else "Take the %s" % ("copy" if tray.size() == 1 else "top copy of %d" % tray.size()),
			Vector3(0.27, 0.1, 0.27), EXIT + Vector3(0, 0.05, 0), func(player: Player) -> void:
				give_to(player, tray.pop_back())
				_show_tray())
	remember()
	_show()


func capture() -> Dictionary:
	return {"original": original, "tray": tray.duplicate(true), "asked": asked, "light": light, "stuck": stuck, "lid": lid_open,
			"door": door_open, "made": _made_here, "since": _since_jam, "left": _left if not stuck.is_empty() else 0}


func restore(state: Dictionary) -> void:
	original = state.original
	tray = state.tray
	asked = int(state.asked)
	light = int(state.light)
	stuck = state.stuck
	lid_open = state.lid
	door_open = state.door
	_made_here = int(state.made)
	_since_jam = int(state.since)
	_left = int(state.left)
	_lid.rotation.x = -1.25 if lid_open else 0.0
	_door.rotation.y = -1.9 if door_open else 0.0
	_show()


# Copying

func start() -> void:
	if busy:
		return
	if not stuck.is_empty() or door_open:
		sound("wrong", GLASS, -16.0)
		_station.say_hint("Paper jam. Open the front door." if not stuck.is_empty() else "Close the front door.")
		return
	_typing = false
	_left = asked
	_run()


func _run() -> void:
	busy = true
	if original.is_empty() and not lid_open:
		await _move_lid(true)
	while _left > 0:
		await _sweep()
		var copy := _next_copy()
		if _should_jam():
			_jam(copy)
			return
		_left -= 1
		_digits.show_text(str(maxi(_left, 1)))
		await _eject(copy)
	busy = false
	_digits.show_text(str(asked))
	_ready_lamp.visible = true
	refresh()


## Counts a copy and says what it shows.
func _next_copy() -> Dictionary:
	_made_here += 1
	_since_jam += 1
	var ever := int(Facts.value(COPIES, 0)) + 1
	Facts.put(COPIES, ever)
	_show_meter()
	if ever == ODD_COPY:
		return OTHER.duplicate(true)
	if original.is_empty():
		var hand := HAND.duplicate(true)
		hand["seed"] = randi() % 10000
		hand["tilt"] = randf_range(-5.0, 5.0)
		return hand
	return Office80Sheets.copy_of(original, light)


func _should_jam() -> bool:
	return jams and int(Facts.value(COPIES, 0)) != ODD_COPY and _since_jam > 6 and randf() < 0.16


func _sweep() -> void:
	sound("office80_scan", GLASS, -8.0)
	_bar.visible = true
	_ready_lamp.visible = false
	var tween := create_tween()
	tween.tween_method(func(part: float) -> void:
		_bar.position.x = lerpf(BAR_FROM, BAR_TO, part)
		_glow.light_energy = 1.5 * minf(1.0, minf(part, 1.0 - part) * 14.0), 0.0, 1.0, SWEEP)
	await tween.finished
	_bar.visible = false
	_glow.light_energy = 0.0


func _eject(copy: Dictionary) -> void:
	sound("office80_feed", Vector3(-0.3, 0.6, -0.04), -9.0, randf_range(0.97, 1.04))
	tray.append(copy)
	_show_tray()
	var top := _in_tray.get_child(_in_tray.get_child_count() - 1) as Node3D
	var home := top.position
	top.position = home + Vector3(0.25, 0.03, 0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(top, "position", home + Vector3(0.02, 0.012, 0), 0.6)
	tween.tween_property(top, "position", home, 0.12)
	await tween.finished


func _jam(copy: Dictionary) -> void:
	_since_jam = 0
	copy["name"] = "crumpled copy"
	copy["tilt"] = [-9.0, 7.0, 13.0][randi() % 3]
	stuck = copy
	sound("office80_jam", Vector3(0, 0.5, 0.2), -6.0)
	busy = false
	_show()
	if _station.in_use():
		_station.say_hint("Paper jam. Open the front door.")


func _free_jam(player: Player) -> void:
	give_to(player, stuck)
	sound("crack", Vector3(0, 0.5, 0.2), -12.0, 1.3)
	stuck = {}
	_show()


# Lid, glass, door and drawer

func _glass_prompt() -> String:
	if busy:
		return ""
	if original.is_empty():
		return "Lay the sheet on the glass" if has_sheet() else ("Close the lid" if lid_open else "Lift the lid")
	return "Take the original" if not has_sheet() else "Swap the original"


func _use_glass(player: Player) -> void:
	if busy:
		return
	if original.is_empty() and not has_sheet():
		_move_lid(not lid_open)
		return
	busy = true
	if not lid_open:
		await _move_lid(true)
	var was := original
	original = take_from(player)
	if not was.is_empty():
		give_to(player, was)
	else:
		sound("page", GLASS, -10.0)
	_show_glass()
	await pause(0.35)
	if not original.is_empty():
		await _move_lid(false)
	busy = false


func _move_lid(open: bool) -> void:
	lid_open = open
	sound("office80_slide", GLASS, -14.0, 1.4)
	var tween := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(_lid, "rotation:x", -1.25 if open else 0.0, 0.45)
	await tween.finished
	if not open:
		sound("click", GLASS, -6.0, 0.6)


# Panel

func _key(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.unicode >= 48 and key.unicode <= 57:
		_number(key.unicode - 48)
	elif event.is_action_pressed(&"left") or event.is_action_pressed(&"right"):
		var step := -1 if event.is_action_pressed(&"left") else 1
		_keys.press("darker" if step > 0 else "lighter")
		light = clampi(light - step, -2, 2)
		sound("button", GLASS, -14.0)
		_show_light()
	elif event.is_action_pressed(&"fire") and not event.is_echo():
		_keys.press("start")
		sound("button", GLASS, -10.0, 0.8)
		start()


func _number(digit: int) -> void:
	if busy:
		return
	_keys.press("n%d" % digit)
	sound("button", GLASS, -14.0, 1.2)
	asked = (asked * 10 + digit) if _typing else digit
	_typing = true
	if asked > MOST:
		asked = digit
	if asked == 0:
		asked = 1
		_typing = false
	_digits.show_text(str(asked))


# Looks

func _show() -> void:
	_show_glass()
	_show_tray()
	_show_light()
	_show_meter()
	_digits.show_text("J1" if not stuck.is_empty() else str(asked))
	_ready_lamp.visible = stuck.is_empty() and not door_open and not busy
	_jam_lamp.visible = not stuck.is_empty()
	for old: Node in _wad.get_children():
		old.queue_free()
	if not stuck.is_empty():
		_crumple(stuck, _wad)
	refresh()


func _show_glass() -> void:
	for old: Node in _on_glass.get_children():
		_on_glass.remove_child(old)
		old.queue_free()
	if not original.is_empty():
		box(Vector3(OfficePaper.size_of(original).x, 0.0008, OfficePaper.size_of(original).y).min(Vector3(0.21, 1, 0.28)), Vector3.ZERO, "#ece6d4 r0.9", _on_glass)


func _show_tray() -> void:
	for old: Node in _in_tray.get_children():
		_in_tray.remove_child(old)
		old.queue_free()
	for i: int in tray.size():
		if i < tray.size() - 8:
			continue
		var at := Vector3((hash(i * 7) % 9 - 4) * 0.001, 0.0012 * (i - maxi(0, tray.size() - 8)), (hash(i * 5) % 9 - 4) * 0.0012)
		var holder := pivot(at, _in_tray)
		holder.rotation.y = PI / 2.0 + (hash(i * 3) % 11 - 5) * 0.008
		if i == tray.size() - 1: # Only the top one can be seen well enough to draw.
			Office80Sheets.lying(tray[i], holder, Vector3.UP * 0.001)
		else:
			box(Vector3(0.21, 0.001, 0.28), Vector3.ZERO, "#d5d2c9 r0.8", holder)


func _show_meter() -> void:
	var number := str(counted + _made_here).pad_zeros(6)
	_meter.text = " ".join(number.split(""))


func _show_light() -> void:
	for i: int in 5:
		_marks[i].visible = i == 2 - light


## A sheet folded up like a fan by the rollers.
func _crumple(sheet: Dictionary, parent: Node3D) -> void:
	const FOLDS := 9
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in FOLDS:
		for j: int in 6:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var u := (j + corner.x) / 6.0
				var row := i + corner.y
				var luck := hash(row * 13 + (j + corner.x) * 71) % 100 / 100.0
				tool.set_uv(Vector2(u, float(row) / FOLDS))
				tool.add_vertex(Vector3((u - 0.5) * 0.2, -row * 0.016 + luck * 0.012, (0.016 if row % 2 == 0 else -0.012) + luck * 0.014))
	tool.generate_normals()
	var mesh := part(tool.commit(), Vector3.ZERO, parent)
	(mesh.mesh as ArrayMesh).surface_set_material(0, Office80Sheets.page_material(mesh, sheet))


func _build_body() -> void:
	_on_glass = pivot(GLASS + Vector3(-0.02, 0.004, 0))
	_on_glass.rotation.y = PI / 2.0
	box(Vector3(0.48, 0.002, 0.29), GLASS, "#a8c8bc r0.04 a0.16")
	_in_tray = pivot(EXIT)
	_in_tray.rotation.z = TRAY_TILT
	_bar = pivot(Vector3(BAR_FROM, 0.868, -0.045))
	box(Vector3(0.022, 0.008, 0.272), Vector3(0, 0.008, 0), "#d8ffe4 g5", _bar)
	box(Vector3(0.05, 0.018, 0.28), Vector3(0, -0.006, 0), "#8c8a84 r0.3 m1", _bar)
	_bar.visible = false
	_glow = lamp(Vector3(0, 0.07, 0), Color("c8ffd8"), 0.0, 1.1, _bar)
	# The lid, hinged at the back.
	_lid = pivot(Vector3(-0.04, 0.903, -0.2))
	rounded(Vector3(0.5, 0.034, 0.318), 0.012, Vector3(0, 0.022, 0.159), "#cfc4a8 r0.5", _lid)
	rounded(Vector3(0.44, 0.006, 0.26), 0.0028, Vector3(0, 0.0415, 0.159), "#a89c80 r0.6", _lid)
	box(Vector3(0.47, 0.004, 0.29), Vector3(0, 0.004, 0.156), "#f2efe4 r0.5", _lid)
	rounded(Vector3(0.12, 0.012, 0.016), 0.005, Vector3(0, 0.018, 0.322), "#3a2c22 r0.5", _lid)
	for x: float in [-0.18, 0.18]:
		cylinder(0.009, 0.05, Vector3(x, 0.004, -0.004), "#2a2522 r0.35", _lid).rotation.z = PI / 2.0
	handle("Move the lid", Vector3(0.48, 0.07, 0.05), Vector3(0, 0.025, 0.31), func(_player: Player) -> void:
		if not busy:
			_move_lid(not lid_open)
			refresh(), _lid)
	# The front door, with a sheet stuck behind it now and then.
	_door = pivot(Vector3(-0.22, 0, 0.318))
	rounded(Vector3(0.536, 0.456, 0.018), 0.006, Vector3(0.27, 0.53, -0.004), "#7a6753 r0.55", _door)
	rounded(Vector3(0.018, 0.12, 0.014), 0.005, Vector3(0.5, 0.62, 0.009), "#2a2522 r0.35", _door)
	box(Vector3(0.44, 0.3, 0.001), Vector3(0.27, 0.53, -0.0135), "#ece6d4 r0.8", _door)
	var advice := words("CLEARING A JAM\n\n1.  Open this door.\n2.  Pull the sheet toward you.\n3.  Do not pull anything that pulls back.\n4.  Close this door.", 0.0165, Vector3(0.455, 0.54, -0.0145), Color("3a2c22"), "sign", _door)
	advice.rotation.y = PI
	advice.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	live_handle(func() -> String: return "Close the front door" if door_open else "Open the front door",
			Vector3(0.52, 0.44, 0.03), Vector3(0.27, 0.53, 0.0), _toggle_door, _door)
	live_handle(func() -> String: return "Pull the sheet out" if door_open and not stuck.is_empty() else "",
			Vector3(0.4, 0.26, 0.06), Vector3(0.05, 0.52, 0.27), _free_jam)
	_wad = pivot(Vector3(0.05, 0.6, 0.265))
	# The paper drawer.
	_drawer = pivot(Vector3(0.05, 0.176, 0.3))
	rounded(Vector3(0.532, 0.216, 0.02), 0.005, Vector3(0, 0, 0.01), "#7a6753 r0.55", _drawer)
	rounded(Vector3(0.16, 0.02, 0.012), 0.005, Vector3(0, 0.055, 0.022), "#2a2522 r0.35", _drawer)
	words("LETTER 8½ x 11", 0.013, Vector3(0, 0.02, 0.0215), Color("d8ceb4"), "sign", _drawer)
	box(Vector3(0.5, 0.008, 0.2), Vector3(0, -0.09, -0.1), "#8c8a84 r0.4 m1", _drawer)
	box(Vector3(0.28, 0.12, 0.19), Vector3(0, -0.026, -0.1), "#ece6d4 r0.9", _drawer)
	handle("Paper drawer", Vector3(0.53, 0.21, 0.04), Vector3(0, 0, 0.02), func(_player: Player) -> void:
		_drawer_out = not _drawer_out
		sound("office80_slide", Vector3(0, 0.2, 0.3), -8.0, 1.0 if _drawer_out else 1.1)
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(_drawer, "position:z", 0.48 if _drawer_out else 0.3, 0.45), _drawer)
	words("Duplex 26", 0.018, Vector3(0.435, 0.714, 0.3135), Color("e9dfc6"), "round")


func _toggle_door(_player: Player) -> void:
	door_open = not door_open
	sound("click", Vector3(0.2, 0.6, 0.3), -8.0, 0.7)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_door, "rotation:y", -1.9 if door_open else 0.0, 0.5)
	_show()
	if not door_open and stuck.is_empty() and _left > 0 and not busy:
		await pause(0.8)
		if stuck.is_empty() and not door_open and not busy and _left > 0:
			_run() # It finishes what it was asked for.


func _build_panel() -> void:
	var slope := pivot(Vector3(0.275, 0.8685, 0.2585))
	slope.rotation.x = 0.442
	rounded(Vector3(0.5, 0.005, 0.112), 0.002, Vector3(0, 0.0015, 0), "#2a2522 r0.35", slope)
	_digits = Office80Segments.new(2, 0.024, Color("ff4030"))
	var window := pivot(Vector3(-0.2, 0.0046, -0.014), slope)
	window.rotation.x = -PI / 2.0
	window.add_child(_digits)
	box(Vector3(0.056, 0.0006, 0.04), Vector3(-0.2, 0.0042, -0.014), "#180808 r0.15", slope)
	_note("COPIES", 0.0075, Vector3(-0.2, 0.0045, 0.014), slope)
	_keys = Office80Keys.new()
	slope.add_child(_keys)
	const UNIT := 0.0225
	for i: int in 10:
		_keys.add_key("n%d" % ((i + 1) % 10), Vector3(-0.142 + (i % 5) * UNIT * 1.06, 0.003, -0.022 + (i / 5) * UNIT * 1.12), Vector3(UNIT, 0.008, UNIT), Color("d9cfb4"), UNIT, 0.0)
	_keys.add_key("lighter", Vector3(0.0, 0.003, 0.003), Vector3(UNIT, 0.008, UNIT), Color("6b5d49"), UNIT)
	_keys.add_key("darker", Vector3(0.108, 0.003, 0.003), Vector3(UNIT, 0.008, UNIT), Color("6b5d49"), UNIT)
	_keys.add_key("start", Vector3(0.2, 0.003, -0.002), Vector3(0.058, 0.011, 0.044), Color("2f8a4e"), 0.036)
	_keys.build()
	for i: int in 5:
		var x := 0.026 + i * 0.014
		box(Vector3(0.009, 0.0008, 0.005), Vector3(x, 0.0043, 0.003), "#40200a r0.4", slope)
		_marks.append(box(Vector3(0.009, 0.001, 0.005), Vector3(x, 0.0046, 0.003), "#ffb000 g1.5", slope))
	_note("LIGHT", 0.0075, Vector3(0.0, 0.0045, -0.018), slope)
	_note("DARK", 0.0075, Vector3(0.108, 0.0045, -0.018), slope)
	for lamp_at: int in 2:
		var x := [0.036, 0.074][lamp_at] as float
		box(Vector3(0.01, 0.0008, 0.005), Vector3(x, 0.0043, -0.034), ["#0a2a14 r0.4", "#300a08 r0.4"][lamp_at], slope)
		_note(["READY", "JAM"][lamp_at], 0.0075, Vector3(x, 0.0045, -0.024), slope)
	_ready_lamp = box(Vector3(0.01, 0.001, 0.005), Vector3(0.036, 0.0046, -0.034), "#62f08a g2", slope)
	_jam_lamp = box(Vector3(0.01, 0.001, 0.005), Vector3(0.074, 0.0046, -0.034), "#ff4030 g2.5", slope)
	box(Vector3(0.075, 0.0008, 0.015), Vector3(0.05, 0.0043, 0.034), "#100e0c r0.3", slope)
	_meter = _note("", 0.0125, Vector3(0.05, 0.0048, 0.034), slope)
	_station = station("Use the copier", HINT, Vector3(0.5, 0.07, 0.15), Vector3(0.28, 0.875, 0.255), Vector3(0.17, 1.33, 0.5), Vector3(0.13, 0.86, 0.13))
	_station.field_of_view = 52.0
	_station.pressed.connect(_key)


func _note(text: String, height: float, at: Vector3, parent: Node3D) -> Label3D:
	var label := words(text, height, at, Color("d8ceb4"), "sign", parent)
	label.rotation.x = -PI / 2.0
	return label
