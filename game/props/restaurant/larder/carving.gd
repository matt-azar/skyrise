class_name RestLarderCarving
extends Prop
## A block of clear ice on a turntable. A small saw takes off slabs, a chisel shaves
## what is left, and a hot copper ball melts the cup. Faint lines in the ice show a lily,
## a shell or a swan, and the tools stop at them, so a careless hand does no harm. The
## finished piece stays in the drip tray, and a small one goes to the table.

enum Tool { CHISEL, SAW, BALL }

const BASE := Vector3(0, 0.975, 0.1) ## Where the block stands.
const PATTERNS: Array[String] = ["lily", "shell", "swan", "none"]
const NAMES: Dictionary[String, String] = {"lily": "a lily", "shell": "a shell", "swan": "a swan", "none": "nothing. It is up to you"}
const HALF_WIDE := 0.032 ## Half the chisel's edge.
const HALF_HIGH := 0.026
const BITE := 0.085 ## Meters a second.
const BALL_SECONDS := 2.6
const FINE := 0.93 ## How much of the spare ice is gone when it looks right.

var field := PackedFloat32Array()
var has_block := true
var hollow := 0.0
var pattern := "lily"
var turned := 0.0
var tool := Tool.CHISEL

var _goal := PackedFloat32Array()
var _spare := 0.0 ## Ice beyond the lines, and how much there was to begin with.
var _spare_first := 1.0
var _spin := 0.0
var _aim := Vector2(0.03, 0.2) ## Across, and up from the turntable.
var _push := Vector2.ZERO
var _held := false
var _turning := false
var _sawn := 0.0
var _saw_line := Vector2.ZERO
var _told := false
var _station: PropStation
var _table: Node3D
var _ice: RestLarderIce
var _lines: RestLarderIce
var _tools: Array[Node3D] = []
var _homes: Array[Transform3D] = []
var _chips: CPUParticles3D
var _shaving: AudioStreamPlayer3D
var _sawing: AudioStreamPlayer3D
var _hissing: AudioStreamPlayer3D
var _light: OmniLight3D
var _fill: Interactable
var _new_block: Interactable
var _slate: Label3D
var _slate_handle: Interactable


func prepare() -> void: # On the reading thread.
	field = RestLarderIce.block()
	_goal = RestLarderIce.pattern(pattern)


func _ready() -> void:
	remember()
	if field.is_empty():
		prepare()
	_table = pivot(BASE)
	cylinder(0.17, 0.018, Vector3(0, -0.009, 0), "#8f9698 r0.36 m0.8", _table)
	cylinder(0.05, 0.03, Vector3(0, -0.035, 0), "#b08a45 r0.34 m0.85", _table)
	for i: int in 12: # Notches, so its turning shows.
		box(Vector3(0.004, 0.003, 0.02), Vector3(sin(i * TAU / 12.0) * 0.158, 0.0005, cos(i * TAU / 12.0) * 0.158), "#b08a45 r0.34 m0.85", _table).rotation.y = i * TAU / 12.0
	_ice = RestLarderIce.new()
	_table.add_child(_ice)
	await FloorManager.breathe(self)
	_lines = RestLarderIce.new()
	_lines.look.shader = preload("res://game/props/restaurant/larder/ice_guide.gdshader")
	_lines.look.render_priority = 2
	_lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lines.visibility_range_end = 2.6 # They show through things, so not as far as the next room.
	_lines.set_hollow(1.0)
	_table.add_child(_lines)
	await FloorManager.breathe(self)
	_build_tools()
	_chips = CPUParticles3D.new()
	_chips.mesh = Blocks.box_mesh(Vector3(0.006, 0.0022, 0.0045), "#e8f6fb r0.05 g0.12")
	_chips.amount = 40
	_chips.lifetime = 0.65
	_chips.emitting = false
	_chips.direction = Vector3(0, 0.9, 1)
	_chips.spread = 42.0
	_chips.initial_velocity_min = 0.3
	_chips.initial_velocity_max = 1.1
	_chips.gravity = Vector3(0, -5.5, 0)
	_chips.scale_amount_min = 0.5
	_chips.scale_amount_max = 1.6
	_chips.angular_velocity_max = 600.0
	_chips.particle_flag_rotate_y = true
	add_child(_chips)
	_shaving = loop("loop_restaurant_larder_shave", BASE, -13.0, 8.0)
	_sawing = loop("loop_restaurant_larder_saw", BASE, -12.0, 8.0)
	_hissing = loop("loop_restaurant_larder_hiss", BASE, -12.0, 8.0)
	_light = lamp(Vector3(-0.42, 1.62, -0.2), Color("dff0ff"), 1.5, 1.6)
	_light.hide()
	_station = station("Carve the ice", "", Vector3(0.3, 0.32, 0.3), BASE + Vector3(0, 0.16, 0), Vector3(0, 1.5, 1.0), Vector3(0, 1.105, 0.1))
	_station.field_of_view = 44.0
	_station.began.connect(_start)
	_station.finished.connect(_stop)
	_station.pressed.connect(_on_pressed)
	_fill = handle("Fill it with sorbet", Vector3(0.28, 0.34, 0.28), BASE + Vector3(0, 0.17, 0), _on_fill)
	_new_block = handle("Set a new block on the table", Vector3(0.3, 0.14, 0.3), BASE + Vector3(0, 0.05, 0), func(_player: Player) -> void: fresh_block())
	_build_slate()
	_show()
	set_process(false)
	Blocks.light_from_probes(self)


func _build_tools() -> void:
	var chisel := pivot(Vector3.ZERO)
	# The edge is at the origin and the handle runs out along +Z.
	rounded(Vector3(0.026, 0.0035, 0.1), 0.0012, Vector3(0, 0, 0.05), "#a9adae r0.25 m0.85", chisel)
	cylinder(0.0045, 0.035, Vector3(0, 0, 0.115), "#a9adae r0.3 m0.85", chisel).rotation.x = PI / 2.0
	lathe([Vector2(0, 0), Vector2(0.01, 0), Vector2(0.014, 0.02), Vector2(0.0155, 0.06), Vector2(0.012, 0.09), Vector2(0.015, 0.105), Vector2(0, 0.112)], Vector3(0, 0, 0.13), "rest_wood_loose", chisel).rotation.x = PI / 2.0
	_tools.append(chisel)
	_homes.append(Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.3, 0.925, 0.12)))
	var saw := pivot(Vector3.ZERO)
	# The teeth run along Z under the blade.
	box(Vector3(0.0018, 0.05, 0.27), Vector3(0, 0.026, 0), "#a9adae r0.22 m0.85", saw)
	for i: int in 22:
		box(Vector3(0.0022, 0.005, 0.005), Vector3(0, 0.001, -0.13 + i * 0.0124), "#a9adae r0.3 m0.85", saw).rotation.x = PI / 4.0
	box(Vector3(0.006, 0.01, 0.27), Vector3(0, 0.053, 0), "#b08a45 r0.34 m0.85", saw)
	tube([Vector3(0, 0.05, 0.135), Vector3(0, 0.062, 0.175), Vector3(0, 0.045, 0.215), Vector3(0, 0.012, 0.21), Vector3(0, 0.004, 0.175), Vector3(0, 0.01, 0.135)], 0.0095, "rest_wood_loose", saw)
	_tools.append(saw)
	_homes.append(Transform3D(Basis(Vector3.UP, 0.25) * Basis(Vector3.BACK, PI / 2.0), Vector3(0.45, 0.924, 0.12)))
	var hot := pivot(Vector3.ZERO)
	ball(0.055, Vector3(0, 0.055, 0), "#c06a3a r0.25 m0.8 g0.25", hot)
	cylinder(0.006, 0.2, Vector3(0, 0.2, 0), "#1e1f21 r0.55 m0.5", hot)
	lathe([Vector2(0, 0), Vector2(0.013, 0), Vector2(0.016, 0.05), Vector2(0.012, 0.09), Vector2(0, 0.095)], Vector3(0, 0.29, 0), "rest_wood_loose", hot)
	_tools.append(hot)
	_homes.append(Transform3D(Basis.IDENTITY, Vector3(-0.36, 0.955, 0.02)))
	# The little spirit stove that keeps the ball hot.
	lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.054, 0.012), Vector2(0.04, 0.03), Vector2(0.045, 0.038), Vector2(0.036, 0.038), Vector2(0, 0.02)], Vector3(-0.36, 0.92, 0.02), "#b08a45 r0.34 m0.85")
	for i: int in 3:
		_tools[i].transform = _homes[i]


func _build_slate() -> void:
	var slate := pivot(Vector3(-0.62, 0.92, 0.2))
	slate.rotation = Vector3(-0.35, 0.35, 0)
	rounded(Vector3(0.25, 0.17, 0.012), 0.004, Vector3(0, 0.085, 0), "rest_wood_loose", slate)
	box(Vector3(0.222, 0.142, 0.004), Vector3(0, 0.085, 0.006), "#20282a r0.9", slate)
	_slate = words("", 0.044, Vector3(0, 0.085, 0.0095), Color("e6e6da"), "hand", slate)
	_slate_handle = handle("Change the lines in the ice", Vector3(0.26, 0.2, 0.08), Vector3(0, 0.085, 0.02), func(_player: Player) -> void: next_pattern(), slate)


# --- Input


func _start() -> void:
	set_process(true)
	_light.show()
	_push = Vector2.ZERO
	_held = false
	_say()


func _stop() -> void:
	set_process(false)
	_light.hide()
	_held = false
	_turning = false
	_spin = 0.0
	_sawn = 0.0
	_chips.emitting = false
	for speaker: AudioStreamPlayer3D in [_shaving, _sawing, _hissing]:
		speaker.stop()
	for i: int in 3:
		_tools[i].transform = _homes[i]


func _say() -> void:
	if not _station.in_use():
		return
	if tool == Tool.BALL:
		_station.say_hint("Hold to melt the cup.     [1] Chisel   [2] Saw   [3] Hot ball")
	elif is_fine():
		_station.say_hint("That will do nicely. [3] Hot ball, to melt a cup in it.")
	elif tool == Tool.SAW:
		_station.say_hint("Hold, and move back and forth, to take off a slab.     [A] [D]  Turn     [1] Chisel   [2] Saw   [3] Hot ball")
	else:
		_station.say_hint("Hold to shave.     [A] [D]  Turn     [1] Chisel   [2] Saw   [3] Hot ball")


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var by := (event as InputEventMouseMotion).relative
		if _turning:
			_spin = by.x * 0.12
		else:
			_push += by * 0.00042
	elif event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_LEFT:
			hold(button.pressed)
		elif button.button_index == MOUSE_BUTTON_RIGHT:
			_turning = button.pressed
		elif button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_UP:
			_spin += 1.2
		elif button.pressed and button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_spin -= 1.2
	elif event.is_action_pressed(&"extra"):
		_station.leave()
	elif event is InputEventKey and event.is_pressed() and not event.is_echo():
		match (event as InputEventKey).physical_keycode:
			KEY_1:
				choose(Tool.CHISEL)
			KEY_2:
				choose(Tool.SAW)
			KEY_3:
				choose(Tool.BALL)


func hold(now: bool) -> void:
	_held = now
	_sawn = 0.0
	_saw_line = _aim


func choose(new_tool: Tool) -> void:
	if tool == new_tool:
		return
	_tools[tool].transform = _homes[tool]
	tool = new_tool
	hold(false)
	sound("hotel_china" if tool == Tool.BALL else "restaurant_larder_steel", BASE, -18.0)
	_say()


## Points the tool: across from the middle, and up from the turntable, in meters.
func aim_at(at: Vector2) -> void:
	_aim = Vector2(clampf(at.x, -0.15, 0.15), clampf(at.y, 0.004, RestLarderIce.TALL - 0.002))


func turn_by(radians: float) -> void:
	turned = wrapf(turned + radians, -PI, PI)
	_table.rotation.y = turned


func _process(delta: float) -> void:
	var stick := _station.stick()
	var held := _held or _station.is_held()
	if absf(stick.x) > 0.1:
		_spin = move_toward(_spin, -stick.x * 2.4, delta * 14.0)
	elif not _turning:
		_spin = move_toward(_spin, 0.0, delta * 5.0)
	turn_by(_spin * delta)
	var moved := _push
	_push = Vector2.ZERO
	if tool != Tool.SAW or _sawn <= 0.0:
		aim_at(_aim + Vector2(moved.x, -moved.y - stick.y * delta * 0.16))
	var cutting := false
	match tool:
		Tool.CHISEL:
			cutting = held and shave(delta)
			_hum(_shaving, cutting)
		Tool.SAW:
			_saw(held, moved, delta)
		Tool.BALL:
			_melt(held, delta)
	_chips.emitting = cutting or (tool == Tool.SAW and _sawing.playing)
	_pose(held, delta)


func _hum(speaker: AudioStreamPlayer3D, on: bool) -> void:
	if on and not speaker.playing:
		speaker.play()
	elif not on and speaker.playing:
		speaker.stop()


# --- Cutting


func _row() -> int:
	return clampi(roundi(_aim.y / RestLarderIce.TALL * (RestLarderIce.ROWS - 1)), 0, RestLarderIce.ROWS - 1)


## The direction, from the player's side, in which the tool meets the ice.
func _contact() -> float:
	var row := _row()
	var best := 0.0
	var miss := INF
	for step: int in 61:
		var a := (step - 30) * 0.05
		var off := absf(_reach(a, row) * sin(a) - _aim.x)
		if off + absf(a) * 0.002 < miss:
			miss = off + absf(a) * 0.002
			best = a
	return best


func _cell(a: float, row: int) -> int:
	return row * RestLarderIce.COLUMNS + posmod(roundi((a - turned) / TAU * RestLarderIce.COLUMNS), RestLarderIce.COLUMNS)


func _reach(a: float, row: int) -> float:
	return field[_cell(a, row)]


## The least that may be left of a cell.
func _least(cell: int) -> float:
	if pattern == "none":
		return 0.012
	var y := float(cell / RestLarderIce.COLUMNS) / (RestLarderIce.ROWS - 1)
	return maxf(_goal[cell], RestLarderIce.cup_at(y) * 0.9)


## Takes a flat shaving where the chisel is. True if any ice came off.
func shave(delta: float) -> bool:
	if not has_block or hollow > 0.0:
		return false
	var a := _contact()
	var row := _row()
	var flat := _reach(a, row) - BITE * delta # The new face stands square to the chisel.
	var spread := ceili(1.2 / TAU * RestLarderIce.COLUMNS)
	var tall := ceili(HALF_HIGH / RestLarderIce.TALL * (RestLarderIce.ROWS - 1))
	var middle := roundi((a - turned) / TAU * RestLarderIce.COLUMNS)
	var lost := 0.0
	for j: int in range(maxi(row - tall, 0), mini(row + tall, RestLarderIce.ROWS - 1) + 1):
		var rise := absf(j - row) / float(tall)
		var face := flat + rise * rise * 0.004
		for i: int in range(middle - spread, middle + spread + 1):
			var off := i * TAU / RestLarderIce.COLUMNS + turned - a
			if absf(face * tan(off)) > HALF_WIDE:
				continue
			lost += _cut(j * RestLarderIce.COLUMNS + posmod(i, RestLarderIce.COLUMNS), face / cos(off))
	if lost <= 0.0:
		return false
	_after_cut()
	return lost > 0.0004


func _cut(cell: int, to: float) -> float:
	var before := field[cell]
	var after := maxf(minf(before, to), minf(before, _least(cell)))
	field[cell] = after
	_spare -= before - after
	return before - after


func _after_cut() -> void:
	_ice.show_shape(field)
	if not _told and is_fine():
		_told = true
		sound("restaurant_larder_ping", BASE, -8.0)
		if pattern != "none":
			Captions.say(self, "There it is: %s. It was in there all along." % NAMES[pattern])
		_say()


## 0 to 1: how much of the spare ice is gone.
func finished() -> float:
	var part_gone := 1.0 - _spare / maxf(_spare_first, 0.001)
	return clampf(part_gone if pattern != "none" else part_gone * 2.5, 0.0, 1.0)


func is_fine() -> bool:
	return finished() >= FINE


func _saw(held: bool, moved: Vector2, delta: float) -> void:
	if not held or not has_block or hollow > 0.0:
		_sawn = 0.0
		_hum(_sawing, false)
		return
	if _sawn <= 0.0:
		_saw_line = _aim
		if absf(_saw_line.x) < 0.012:
			_saw_line.x = 0.012 if _saw_line.x >= 0.0 else -0.012
	_sawn += absf(moved.x) * 3.2 + absf(moved.y) * 3.2 + delta * 0.28
	_hum(_sawing, true)
	if _sawn >= 1.0:
		_sawn = 0.0
		_held = false
		saw_off(_saw_line)


## Cuts straight down at `line.x` from the top to the height `line.y`. What stands beyond
## it falls off. The saw goes no farther in than the lines allow.
func saw_off(line: Vector2) -> float:
	var side := 1.0 if line.x >= 0.0 else -1.0
	var from := clampi(roundi(line.y / RestLarderIce.TALL * (RestLarderIce.ROWS - 1)), 0, RestLarderIce.ROWS - 2)
	var at := absf(line.x)
	var widest := 0.0
	for j: int in range(from, RestLarderIce.ROWS):
		for i: int in RestLarderIce.COLUMNS:
			var across := side * sin(i * TAU / RestLarderIce.COLUMNS + turned)
			if across > 0.0:
				at = maxf(at, _least(j * RestLarderIce.COLUMNS + i) * across + 0.001)
				widest = maxf(widest, field[j * RestLarderIce.COLUMNS + i] * across)
	if widest <= at + 0.001:
		Captions.say(self, "There is nothing left to saw off there.")
		return 0.0
	var lost := 0.0
	for j: int in range(from, RestLarderIce.ROWS):
		for i: int in RestLarderIce.COLUMNS:
			var across := side * sin(i * TAU / RestLarderIce.COLUMNS + turned)
			if across > 0.05:
				lost += _cut(j * RestLarderIce.COLUMNS + i, at / across)
	_drop_slab(Vector3(widest - at, RestLarderIce.TALL * (1.0 - float(from) / (RestLarderIce.ROWS - 1)), 0.15), side * (at + widest) / 2.0)
	_after_cut()
	return lost


## The slab slides off, breaks on the island and is gone.
func _drop_slab(size: Vector3, x: float) -> void:
	var slab := rounded(size.max(Vector3.ONE * 0.004), 0.002, BASE + Vector3(x, RestLarderIce.TALL - size.y / 2.0, 0), "#cfe6ee r0.06 a0.55")
	var side := signf(x)
	var tween := create_tween()
	tween.tween_property(slab, "position", Vector3(x + side * 0.14, 0.94 + size.x / 2.0, slab.position.z + 0.05), 0.32).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(slab, "rotation:z", -side * PI / 2.0, 0.3)
	tween.tween_callback(func() -> void: sound("restaurant_larder_ice", BASE, -5.0, 0.8))
	tween.tween_interval(0.5)
	tween.tween_property(slab, "scale", Vector3.ONE * 0.01, 0.5)
	tween.tween_callback(slab.queue_free)


func _melt(held: bool, delta: float) -> void:
	var working := held and has_block and hollow < 1.0
	_hum(_hissing, working)
	if not working:
		return
	hollow = minf(hollow + delta / BALL_SECONDS, 1.0)
	_ice.set_hollow(hollow)
	if hollow < 1.0:
		return
	hold(false)
	_hum(_hissing, false)
	sound("restaurant_larder_ping", BASE, -10.0, 0.7)
	Captions.say(self, "A cup for the sorbet. It wants one scoop, from the churn.")
	_station.leave()
	_show()


# --- Filling it


func _on_fill(player: Player) -> void:
	var hands := Hands.of(player)
	if hands.item == null or not String(hands.item.id).begins_with("scoop:"):
		Captions.say(self, "It wants a scoop of sorbet from the churn.")
		return
	var flavor := String(hands.item.id).get_slice(":", 1)
	var smooth := float(hands.item.data.get("quality", 0.8))
	hands.discard()
	sound("restaurant_larder_scoop", BASE, -8.0)
	var small := RestLarderIce.pack(RestLarderIce.smaller(field))
	var plate := RestDish.held("sorbet", 0.2 + 0.55 * finished() + 0.25 * smooth, {"field": small, "flavor": flavor, "shape": pattern})
	for node: Node in get_tree().get_nodes_in_group(RestLarderStand.GROUP):
		(node as RestLarderStand).receive(RestLarderIce.pack(field))
	has_block = false
	hollow = 0.0
	_show()
	hands.take(plate)
	Captions.say(self, "The big one stays in the drip tray. The small one is for the table.")


func fresh_block() -> void:
	field = RestLarderIce.block()
	has_block = true
	hollow = 0.0
	_told = false
	sound("restaurant_larder_ice", BASE, -4.0, 0.6)
	_show()


func next_pattern() -> void:
	pattern = PATTERNS[(PATTERNS.find(pattern) + 1) % PATTERNS.size()]
	sound("hotel_scribble", BASE, -14.0)
	_told = false
	_show()


# --- What it looks like


func _show() -> void:
	_goal = RestLarderIce.pattern(pattern if pattern != "none" else "lily")
	_measure()
	_ice.visible = has_block
	_ice.show_shape(field)
	_ice.set_hollow(hollow)
	_lines.visible = has_block and pattern != "none" and hollow <= 0.0
	_lines.show_shape(_goal)
	_table.rotation.y = turned
	_slate.text = {"lily": "A lily", "shell": "A shell", "swan": "A swan", "none": "Whatever\nyou like"}[pattern]
	_only(_station, has_block and hollow < 1.0)
	_only(_fill, has_block and hollow >= 1.0)
	_only(_new_block, not has_block)


## Only one of the three is there to be looked at.
func _only(thing: Interactable, now: bool) -> void:
	thing.enabled = now
	thing.collision_layer = Interactable.LAYER if now else 0


func _measure() -> void:
	var first := RestLarderIce.block()
	_spare = 0.0
	_spare_first = 0.0
	for i: int in field.size():
		var least := _least(i)
		_spare += maxf(field[i] - least, 0.0)
		_spare_first += maxf(first[i] - least, 0.0)


func _pose(held: bool, delta: float) -> void:
	var wanted := _homes[tool]
	match tool:
		Tool.CHISEL:
			var a := _contact()
			var r := _reach(a, _row())
			var at := BASE + Vector3(sin(a) * r, _aim.y, cos(a) * r)
			var shake := sin(Time.get_ticks_msec() * 0.05) * 0.0015 if _shaving.playing else 0.0
			wanted = Transform3D(Basis(Vector3.UP, a * 0.7) * Basis(Vector3.RIGHT, -0.5), at + Vector3(0, 0, shake + (0.0 if held else 0.006)))
			_chips.position = at
			_chips.direction = Vector3(sin(a), 0.7, cos(a))
		Tool.SAW:
			var line := _saw_line if _sawn > 0.0 else _aim
			var down := lerpf(RestLarderIce.TALL + 0.002, line.y, clampf(_sawn, 0.0, 1.0))
			var stroke := sin(_sawn * 34.0) * 0.05
			wanted = Transform3D(Basis(Vector3.RIGHT, 0.12), BASE + Vector3(line.x, down, 0.07 + stroke))
			_chips.position = BASE + Vector3(line.x, down, 0.1)
		Tool.BALL:
			wanted = Transform3D(Basis.IDENTITY, BASE + Vector3(0, RestLarderIce.TALL + 0.03 - (0.03 + RestLarderIce.TALL * 0.44) * hollow, 0))
	var hand := _tools[tool]
	hand.transform = hand.transform.interpolate_with(wanted, 1.0 - exp(-24.0 * delta))


func capture() -> Dictionary:
	return {"field": RestLarderIce.pack(field), "block": has_block, "hollow": hollow, "pattern": pattern, "turned": turned}


func restore(state: Dictionary) -> void:
	if state.has("field"):
		field = RestLarderIce.unpack(String(state.field))
	has_block = bool(state.get("block", true))
	hollow = float(state.get("hollow", 0.0))
	pattern = String(state.get("pattern", "lily"))
	if not PATTERNS.has(pattern):
		pattern = "lily"
	turned = float(state.get("turned", 0.0))
	_show()
	_told = is_fine()
