extends Prop
## The Snak-Time: a quarter or two, a letter, a number, and a wait. Sometimes
## the snack hangs on its spiral and the machine needs a bump.

const PRICE := 2 # Quarters.
const PITCH := 0.08
const FRONT := 0.262 # Where the first snack in a row stands.
const EDGE := 0.35 # Where it falls.
const FACE := 0.431
const TRAY := Vector3(-0.11, 0.255, 0.33)
const SHELVES: Array[float] = [1.375, 1.135, 0.93, 0.735, 0.58]
const ROWS := "ABCDE"
const LEFT := -0.44
const WIDE := 0.66
const PANEL := 0.365
const HANGS := 0.2
const BADGE := 22 # The slot that does not hold a snack.
const KEY := Vector2(0.046, 0.034)

var credit := 0
var tray := -1
var hanging := -1

var _station: PropStation
var _display: Label3D
var _letter := -1
var _busy := false
var _stock: Array[int] = []
var _spots: Array[Vector3] = []
var _rows: Array[Node3D] = []
var _coils: Array[MeshInstance3D] = []
var _keys: Array[MeshInstance3D] = []
var _points: Array[Vector2] = [] # What the marker can sit on: slot, keys, lever, tray.
var _marker: MeshInstance3D
var _at := 0
var _snack: MeshInstance3D
var _flap: Node3D
var _tray_handle: Interactable
var _message := 0.0
var _purchases := 0
var _home: Vector3


static func badge_sheet() -> Dictionary:
	return {"name": "visitor badge", "style": "plain", "size": [0.09, 0.07], "accent": "b5562a", "pages": [[
		{"title": "VISITOR", "center": true, "points": 96}, {"line": true},
		{"columns": [["Name", ""], ["To see", "H. Brandt, ext. 101"], ["Date", "Oct. 17, 1986"], ["Out", ""]], "points": 50}, {"gap": 4},
		{"small": "Return this badge when you leave.", "center": true, "points": 44}]]}


func _ready() -> void:
	remember()
	_home = position
	_fill_shelves()
	_make_panel()
	part(Office80Breaks.picture(Vector2(0.68, 1.16), Rect2(0, 0, 1, 1), Blocks.material("#dfe8e6 r0.05 a0.07")), Vector3(-0.11, 1.05, 0.412)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lamp(Vector3(-0.11, 1.5, 0.42), Color("fff0d0"), 0.9, 1.5)
	cylinder(0.012, 0.6, Vector3(-0.11, 1.605, 0.36), "#fff4dc g2.4").rotation.z = PI / 2.0
	loop("loop_freezer", Vector3(0, 0.4, 0), -25.0, 6.0).autoplay = true
	_flap = pivot(Vector3(TRAY.x, 0.375, 0.425))
	rounded(Vector3(0.48, 0.17, 0.012), 0.005, Vector3(0, -0.085, 0), "#2a2522 r0.35", _flap)
	words("PUSH", 0.035, Vector3(0, -0.085, 0.008), Color("ece6d4"), "sign", _flap)
	_tray_handle = handle("Push the flap", Vector3(0.5, 0.2, 0.06), Vector3(TRAY.x, 0.29, 0.46), _reach_in)
	handle("Feel in the coin return", Vector3(0.12, 0.12, 0.06), Vector3(PANEL, 0.665, 0.46), _find_change)
	_station = station("Buy a snack", "", Vector3(0.96, 1.28, 0.05), Vector3(0, 1.12, 0.45), Vector3(0.0, 1.14, 1.66), Vector3(0.0, 1.1, 0))
	_station.wants_mouse = true
	_station.field_of_view = 54.0
	_station.pressed.connect(_on_pressed)
	var view := _station.view.transform
	_station.began.connect(func() -> void:
		_station.view.transform = view
		_show_hint())
	_station.finished.connect(_step_away)
	_refresh()


func capture() -> Variant:
	return {"credit": credit, "tray": tray, "hanging": hanging}


func restore(state: Variant) -> void:
	credit = int(state.get("credit", 0))
	tray = int(state.get("tray", -1))
	hanging = int(state.get("hanging", -1))
	if tray >= 0:
		_drop_into_tray(tray)
	if hanging >= 0:
		_snack = part(_mesh(hanging), Vector3.ZERO)
		_hang(_snack, hanging)
	_refresh()


func _fill_shelves() -> void:
	var tags := Office80Breaks.printed(self, "vending_tags", Vector2i(1024, 320), func() -> Control: return Office80Drawing.of(_paint_tags), 0.35)
	for row: int in 5:
		var count := 4 if row < 2 else 5
		part(Office80Breaks.picture(Vector2(WIDE, 0.028), Rect2(0, row / 5.0, 1, 0.2), tags), Vector3(LEFT + WIDE / 2.0, SHELVES[row] - 0.011, 0.313)).visibility_range_end = 14.0
		for column: int in count:
			var index := _spots.size()
			var spot := Vector3(LEFT + WIDE * (column + 0.5) / count, SHELVES[row] + 0.004, FRONT)
			_spots.append(spot)
			_stock.append(1 if index == BADGE else 4 + (index * 7) % 3)
			var many := MultiMesh.new()
			many.transform_format = MultiMesh.TRANSFORM_3D
			many.mesh = _mesh(index)
			many.instance_count = _stock[index]
			for i: int in _stock[index]:
				many.set_instance_transform(i, Office80Breaks.at(0, 0, -i * PITCH, Vector3(-0.04, sin(index * 3.1 + i * 2.0) * 0.07, 0)))
			var shown := MultiMeshInstance3D.new()
			shown.multimesh = many
			shown.position = spot
			shown.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
			add_child(shown)
			_rows.append(shown)
			var radius := 0.05 if row < 2 else (0.042 if row == 2 else 0.032)
			var coil := part(_coil(radius), spot + Vector3(0, radius + 0.003, 0.03))
			coil.visibility_range_end = 16.0
			_coils.append(coil)


static var _coil_shapes: Dictionary[float, ArrayMesh] = {}


static func _coil(radius: float) -> ArrayMesh:
	if not _coil_shapes.has(radius):
		var path := PackedVector3Array()
		for i: int in 6 * 14 + 1:
			var turn := TAU * i / 14.0 - PI / 2.0
			path.append(Vector3(cos(turn) * radius, sin(turn) * radius, -PITCH * i / 14.0))
		_coil_shapes[radius] = Shapes.tube(path, 0.0018, Blocks.material("#b8bcbe r0.3 m0.8"), 5)
	return _coil_shapes[radius]


func _mesh(index: int) -> ArrayMesh:
	if index != BADGE:
		return Office80Snack.mesh_of(self, index)
	return Office80Breaks.join([[Blocks.box_mesh(Vector3(0.09, 0.07, 0.002), "#f2f0ea r0.6"), Office80Breaks.at(0, 0.037, 0)],
		[Blocks.box_mesh(Vector3(0.09, 0.018, 0.0024), "#b5562a r0.7"), Office80Breaks.at(0, 0.06, 0)],
		[Blocks.box_mesh(Vector3(0.05, 0.004, 0.0024), "#26304a r0.7"), Office80Breaks.at(-0.01, 0.036, 0)],
		[Blocks.box_mesh(Vector3(0.06, 0.003, 0.0024), "#8a8478 r0.7"), Office80Breaks.at(0, 0.022, 0)]])


func _paint_tags(on: Office80Drawing) -> void:
	for row: int in 5:
		var count := 4 if row < 2 else 5
		on.draw_rect(Rect2(0, row * 64, 1024, 64), Color("d8d2c0"))
		for column: int in count:
			var x := 1024.0 * (column + 0.5) / count
			on.draw_rect(Rect2(x - 62, row * 64 + 5, 124, 54), Color("3a2c22"))
			on.center("%s%d" % [ROWS[row], column + 1], "bold", 54, Vector2(x - 26, row * 64 + 32), Color("ffd070"))
			on.center("50¢" if row != 4 or column != 4 else "--", "sign", 32, Vector2(x + 32, row * 64 + 32), Color("ece6d4"))


func _paint_panel(on: Office80Drawing) -> void:
	on.draw_rect(Rect2(0, 0, 1024, 512), Color("ece6d4"))
	# Sign, x 0 to 1024, y 0 to 200.
	on.draw_rect(Rect2(0, 0, 1024, 200), Color("f6b43a"))
	for i: int in 12:
		var a := PI + PI * (i + 0.5) / 12.0
		on.draw_colored_polygon(PackedVector2Array([Vector2(512, 230), Vector2(512, 230) + Vector2.from_angle(a) * 900, Vector2(512, 230) + Vector2.from_angle(a + PI / 24.0) * 900]), Color("f07a28"))
	on.center("SNAK-TIME", "round", 176, Vector2(517, 107), Color("5a1c10"))
	on.center("SNAK-TIME", "round", 176, Vector2(510, 100), Color("fff6dc"))
	# Instructions, x 0 to 480, y 200 to 512.
	on.draw_rect(Rect2(0, 200, 480, 312), Color("2f6a66"))
	var steps := ["1  INSERT 2 QUARTERS", "2  PRESS A LETTER", "3  PRESS A NUMBER", "4  WAIT"]
	for i: int in 4:
		on.draw_string(Office80Breaks.font("bold"), Vector2(36, 268 + i * 62), steps[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 54, Color("fff6dc"))
	# Keys, 88 dots each, from x 480.
	for i: int in 11:
		var o := Vector2(480 + (i % 6) * 88, 200 + i / 6 * 66)
		on.draw_rect(Rect2(o, Vector2(88, 66)), Color("ece6d4") if i < 10 else Color("b5562a"))
		on.center(_key_name(i), "sign", 52 if i < 10 else 34, o + Vector2(44, 33), Color("2a2522") if i < 10 else Color("fff6dc"))
	on.draw_rect(Rect2(480, 340, 544, 172), Color("3a2c22"))
	on.center("QUARTERS ONLY", "bold", 80, Vector2(752, 384), Color("ffd070"))
	on.center("Shake, and we both lose.", "sign", 50, Vector2(752, 460), Color("ece6d4"))


func _key_name(i: int) -> String:
	return "CLEAR" if i == 10 else (ROWS[i / 2] if i % 2 == 0 else str(i / 2 + 1))


func _make_panel() -> void:
	var print_ := Office80Breaks.printed(self, "vending_panel", Vector2i(1024, 512), func() -> Control: return Office80Drawing.of(_paint_panel), 0.15)
	var sign_print := print_.duplicate() as StandardMaterial3D
	sign_print.emission_energy_multiplier = 1.1
	# The copy needs the same picture once it is drawn.
	if print_.albedo_texture == null and DisplayServer.get_name() != "headless":
		_share.call_deferred(print_, sign_print)
	part(Office80Breaks.picture(Vector2(0.9, 0.13), Rect2(0, 0, 1, 200.0 / 512.0), sign_print), Vector3(0, 1.735, 0.436))
	var small: Array = [
		[Office80Breaks.picture(Vector2(0.19, 0.12), Rect2(0, 200.0 / 512, 480.0 / 1024, 312.0 / 512), print_), Office80Breaks.at(PANEL, 0.905, FACE)],
		[Office80Breaks.picture(Vector2(0.17, 0.05), Rect2(480.0 / 1024, 340.0 / 512, 544.0 / 1024, 172.0 / 512), print_), Office80Breaks.at(PANEL, 1.585, FACE)]]
	part(Office80Breaks.join(small), Vector3.ZERO).visibility_range_end = 14.0
	_points.append(Vector2(PANEL + 0.035, 1.51)) # The coin slot.
	for i: int in 11:
		var spot := Vector2(PANEL + (-0.032 if i % 2 == 0 else 0.032), 1.355 - i / 2 * 0.045)
		if i == 10:
			spot.x = PANEL
		_points.append(spot)
		var key := part(Office80Breaks.join([[Blocks.rounded_mesh(Vector3(KEY.x, KEY.y, 0.014), 0.004, "#d8d0b8 r0.4" if i < 10 else "#b5562a r0.5"), Transform3D.IDENTITY],
			[Office80Breaks.picture(KEY * 0.86, Rect2((480.0 + (i % 6) * 88) / 1024, (200.0 + i / 6 * 66) / 512, 88.0 / 1024, 66.0 / 512), print_), Office80Breaks.at(0, 0, 0.0074)]]),
			Vector3(spot.x, spot.y, FACE + 0.004))
		key.visibility_range_end = 12.0
		_keys.append(key)
	_points.append(Vector2(PANEL - 0.045, 1.51)) # The coin return button.
	_points.append(Vector2(TRAY.x, 0.52)) # The tray.
	_display = words("", 0.036, Vector3(PANEL, 1.437, FACE + 0.002), Color("62f08a"), "terminal")
	_marker = part(_frame(), Vector3.ZERO)
	_marker.hide()


func _share(from: StandardMaterial3D, to: StandardMaterial3D) -> void:
	while is_inside_tree() and from.albedo_texture == null:
		await get_tree().process_frame
	to.albedo_texture = from.albedo_texture
	to.emission_texture = from.emission_texture


func _frame() -> ArrayMesh:
	var parts: Array = []
	for side: float in [-1.0, 1.0]:
		parts.append([Blocks.box_mesh(Vector3(0.058, 0.003, 0.002), "#ffb000 g1.5"), Office80Breaks.at(0, side * 0.0215, 0)])
		parts.append([Blocks.box_mesh(Vector3(0.003, 0.046, 0.002), "#ffb000 g1.5"), Office80Breaks.at(side * 0.0275, 0, 0)])
	return Office80Breaks.join(parts)


func _process(delta: float) -> void:
	if _message > 0.0:
		_message -= delta
		if _message <= 0.0:
			_refresh()


func _say(text: String, seconds := 1.8) -> void:
	_display.text = text
	_message = seconds


func _refresh() -> void:
	if _letter >= 0:
		_display.text = ROWS[_letter] + "_"
	else:
		_display.text = "$0.%02d" % (credit * 25) if credit > 0 else "SNAK-TIME"
	_tray_handle.prompt = "Push the flap" if tray < 0 else "Take the " + _name(tray).to_lower()
	_station.prompt = "Bump the machine loose" if hanging >= 0 and tray < 0 else "Buy a snack"


func _name(index: int) -> String:
	return "badge" if index == BADGE else String(Office80Snack.products()[index].name)


func _show_hint() -> void:
	if tray >= 0:
		_at = _points.size() - 1
		_station.say_hint("[Space]  Take it")
	elif hanging >= 0:
		_station.say_hint("[Q]  Bump the machine")
	else:
		var need := PRICE - credit
		if _at == _points.size() - 1:
			_at = 0
		var money := "[Space]  Quarter (%d left)" % Office80Breaks.quarters() if Office80Breaks.quarters() > 0 else "Try the coin return below for change"
		_station.say_hint((money if need > 0 else "Type a letter and a number") + "      [Arrows]  Move      [Q]  Bump")
	_marker.visible = _station.in_use()
	_marker.position = Vector3(_points[_at].x, _points[_at].y, FACE + 0.016)


func _step_away() -> void:
	_marker.hide()
	_letter = -1
	_refresh()


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_click((event as InputEventMouseButton).position)
		return
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		var code := (event as InputEventKey).physical_keycode
		if code == KEY_NONE:
			code = (event as InputEventKey).keycode
		if code >= KEY_A and code <= KEY_E and tray < 0:
			_press((code - KEY_A) * 2)
			return
		if code >= KEY_1 and code <= KEY_5:
			_press((code - KEY_1) * 2 + 1)
			return
	if event.is_action_pressed(&"extra"):
		bump()
	elif event.is_action_pressed(&"fire"):
		_do(_at)
	else:
		var way := Vector2(int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left")),
				int(event.is_action_pressed(&"forward")) - int(event.is_action_pressed(&"back")))
		if way != Vector2.ZERO:
			_move(way)


func _move(way: Vector2) -> void:
	var best := -1
	var least := INF
	for i: int in _points.size():
		var to := _points[i] - _points[_at]
		var along := to.dot(way)
		if along > 0.01 and along + absf(to.dot(way.orthogonal())) * 2.5 < least:
			least = along + absf(to.dot(way.orthogonal())) * 2.5
			best = i
	if best >= 0:
		_at = best
		sound("office80_ratchet_tick", Vector3(PANEL, 1.2, 0.4), -26.0)
		_show_hint()


func _click(where: Vector2) -> void:
	var camera := _station.player.camera
	var from := to_local(camera.project_ray_origin(where))
	var way := global_basis.inverse() * camera.project_ray_normal(where)
	var hit := from + way * ((FACE - from.z) / way.z)
	for i: int in _points.size() - 1:
		if absf(hit.x - _points[i].x) < 0.03 and absf(hit.y - _points[i].y) < 0.022:
			_do(i)
			return
	if hit.y < 0.5 and tray >= 0:
		_do(_points.size() - 1)
	elif hit.x < PANEL - 0.13:
		bump()


func _do(point: int) -> void:
	if point == 0:
		insert()
	elif point <= 11:
		_press(point - 1)
	elif point == 12:
		_give_back()
	elif tray >= 0:
		var player := _station.player
		_station.leave()
		_reach_in(player)


func insert() -> void:
	if _busy:
		return
	if credit >= PRICE:
		_say("PICK ONE")
		return
	if Office80Breaks.quarters() < 1:
		_say("50 CENTS")
		Captions.say(self, "You have no quarters. Try the coin return.")
		return
	Office80Breaks.add_quarters(-1)
	credit += 1
	sound("office80_coin", Vector3(PANEL, 1.5, 0.42), -6.0, randf_range(0.96, 1.04))
	var coin := cylinder(0.012, 0.0018, Vector3(PANEL + 0.035, 1.51, FACE + 0.03), "chrome")
	coin.rotation = Vector3(0, 0, PI / 2.0)
	var push := create_tween()
	push.tween_property(coin, "position:z", FACE - 0.02, 0.22)
	push.tween_callback(coin.queue_free)
	_refresh()
	_show_hint()


func _give_back() -> void:
	sound("office80_button", Vector3(PANEL, 1.5, 0.42), -8.0)
	if credit > 0:
		Office80Breaks.add_quarters(credit)
		credit = 0
		sound("office80_coin_return", Vector3(PANEL, 0.7, 0.4), -6.0)
		Captions.say(self, "Your money is returned. " + Office80Breaks.purse())
	_letter = -1
	_refresh()
	_show_hint()


func _find_change(_player: Player) -> void:
	sound("office80_ratchet_tick", Vector3(PANEL, 0.7, 0.42), -10.0, 0.7)
	if Office80Breaks.quarters() + credit >= PRICE:
		Captions.say(self, "The coin return is empty. " + Office80Breaks.purse())
		return
	var found := PRICE - Office80Breaks.quarters() - credit
	Office80Breaks.add_quarters(found)
	sound("office80_coin_return", Vector3(PANEL, 0.7, 0.4), -8.0)
	Captions.say(self, "Somebody left %s here." % ("a quarter" if found == 1 else "two quarters"))


func _press(key: int) -> void:
	if _busy or tray >= 0:
		return
	sound("office80_ratchet_tick", Vector3(PANEL, 1.2, 0.42), -8.0)
	var push := create_tween()
	push.tween_property(_keys[key], "position:z", FACE - 0.001, 0.05)
	push.tween_property(_keys[key], "position:z", FACE + 0.004, 0.09)
	if key == 10:
		_letter = -1
		_message = 0.0
		_refresh()
	elif key % 2 == 0:
		_letter = key / 2
		_message = 0.0
		_refresh()
	elif _letter < 0:
		_say("LETTER 1ST")
	elif hanging >= 0:
		_letter = -1
		_say("STUCK")
	else:
		var index := slot(_letter, key / 2)
		var code := "%s%d" % [ROWS[_letter], key / 2 + 1]
		_letter = -1
		if index < 0:
			_say("NO " + code)
		elif _stock[index] < 1:
			_say("SOLD OUT")
		elif credit < PRICE:
			_say("50 CENTS")
		else:
			vend(index)


## The slot behind a letter and number counted from 0, or -1.
static func slot(row: int, column: int) -> int:
	if row < 2:
		return row * 4 + column if column < 4 else -1
	return 8 + (row - 2) * 5 + column


func vend(index: int, sure := false) -> void:
	_busy = true
	credit = 0
	_purchases += 1
	_say("THANK YOU", 4.0)
	_station.say_hint("")
	_marker.hide()
	sound("office80_spiral", _spots[index], -7.0)
	var turn := create_tween().set_parallel()
	turn.tween_property(_coils[index], "rotation:z", _coils[index].rotation.z - TAU, 1.85)
	turn.tween_property(_rows[index], "position:z", _spots[index].z + PITCH, 1.85)
	await turn.finished
	_rows[index].position.z = _spots[index].z
	_stock[index] -= 1
	(_rows[index] as MultiMeshInstance3D).multimesh.visible_instance_count = _stock[index]
	_snack = part(_mesh(index), _spots[index] + Vector3(0, 0, PITCH))
	_busy = false
	if not sure and _purchases > 1 and hanging < 0 and randf() < HANGS:
		hanging = index
		_hang(_snack, index)
		sound("office80_wrapper", _spots[index], -14.0)
		_say("THANK YOU", 9.0)
		_refresh()
		_show_hint()
		if _station.in_use():
			Captions.say(self, "It is stuck on the spiral.")
		return
	await _fall(index)


func _hang(snack: MeshInstance3D, index: int) -> void:
	snack.transform = Office80Breaks.at(_spots[index].x + 0.012, _spots[index].y - 0.01, EDGE - 0.02, Vector3(0.5, 0.15, 0.32))


func _fall(index: int) -> void:
	_busy = true
	var snack := _snack
	_snack = null
	var from := snack.position
	var drop := from.y - TRAY.y
	var seconds := sqrt(2.0 * drop / 9.8) + 0.08
	var fall := create_tween().set_parallel()
	fall.tween_property(snack, "position:y", TRAY.y, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(snack, "position:z", EDGE + 0.005, 0.12)
	fall.tween_property(snack, "rotation", Vector3(1.35, 0.3, 0.5), seconds)
	if _station.in_use(): # Watch it go.
		var view := _station.view
		var look := create_tween()
		look.tween_property(view, "rotation:x", view.rotation.x - 0.22, 0.45).set_trans(Tween.TRANS_SINE)
	await fall.finished
	snack.queue_free()
	sound("office80_thump", TRAY, -3.0, randf_range(0.92, 1.08))
	var knock := create_tween()
	knock.tween_property(_flap, "rotation:x", -0.12, 0.05)
	knock.tween_property(_flap, "rotation:x", 0.0, 0.2)
	tray = index
	_drop_into_tray(index)
	_busy = false
	_refresh()
	_show_hint()
	if _station.in_use():
		await get_tree().create_timer(0.7, false).timeout
		var view := _station.view
		create_tween().tween_property(view, "rotation:x", -0.024, 0.5).set_trans(Tween.TRANS_SINE)


func _drop_into_tray(index: int) -> void:
	_snack = part(_mesh(index), TRAY + Vector3(0, 0.012, -0.03))
	_snack.rotation = Vector3(-1.5, 0.3, 0)


## A good shove. It frees whatever hangs, and now and then a coin.
func bump() -> void:
	if _busy:
		return
	sound("office80_bump", Vector3(0, 1.0, 0.2), -3.0, randf_range(0.92, 1.06))
	var rock := create_tween()
	var way := global_basis if is_inside_tree() else Basis.IDENTITY
	for push: float in [-0.012, 0.007, -0.003, 0.0]:
		rock.tween_property(self, "position", _home + way * Vector3(push * 0.4, 0, push), 0.07)
	if hanging >= 0:
		var index := hanging
		hanging = -1
		await get_tree().create_timer(0.12, false).timeout
		await _fall(index)
	elif randf() < 0.12:
		Office80Breaks.add_quarters(1)
		sound("office80_coin_return", Vector3(PANEL, 0.7, 0.4), -6.0)
		Captions.say(self, "A quarter falls out. " + Office80Breaks.purse())
		_show_hint()
	else:
		_say("TILT", 1.5)


func _reach_in(player: Player) -> void:
	sound("office80_button", TRAY, -12.0, 0.7)
	var swing := create_tween()
	swing.tween_property(_flap, "rotation:x", 1.0, 0.15)
	swing.tween_interval(0.25)
	swing.tween_property(_flap, "rotation:x", -0.1, 0.18)
	swing.tween_property(_flap, "rotation:x", 0.0, 0.1)
	if tray < 0 or _busy:
		return
	var index := tray
	tray = -1
	_snack.queue_free()
	_snack = null
	if hanging >= 0: # Never two at once, but be safe.
		hanging = -1
	Hands.of(player).take(Office80Sheets.hold(badge_sheet()) if index == BADGE else Office80Snack.make(self, index))
	_refresh()
