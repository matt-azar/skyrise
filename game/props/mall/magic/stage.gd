extends Prop
## A small stage with a curtain, a spotlight, a sawing box whose feet keep
## tapping, and a table that floats. The empty seats clap.

const Kit := preload("res://game/props/mall/magic/kit.gd")
const FLOOR := 0.3
const HALF := 2.32 # Of the opening.

enum Box { WHOLE, SAWN, APART }

var is_open := false
var box_state := Box.WHOLE

var _curtains: Array[Node3D] = []
var _music: AudioStreamPlayer3D
var _spots: Array[OmniLight3D] = []
var _halves: Array[Node3D] = []
var _feet: Array[Node3D] = []
var _saw: Node3D
var _box_handle: Interactable
var _rope: Interactable
var _table: Node3D
var _table_handle: Interactable
var _busy := false
var _floating := false
var _clapping := false
var _applause: Label3D
var _time := 0.0


func _ready() -> void:
	remember()
	add_to_group(Kit.WAND)
	set_meta(&"middle", Vector3(0, 1.4, 0.6))
	_make_curtains()
	_make_sawing_box()
	_make_table()
	for x: float in [-1.35, 1.2]:
		_spots.append(lamp(Vector3(x, 2.75, 1.0), Color("ffe2b0"), 0.0, 3.6))
	_music = loop("loop_mall_magic_show", Vector3(0, 1.0, 0), -13.0, 13.0)
	_rope = handle("", Vector3(0.24, 1.3, 0.2), Vector3(HALF + 0.27, 1.35, 1.72), func(_player: Player) -> void: _draw_curtains(not is_open))
	tube([Vector3(HALF + 0.27, 2.6, 1.72), Vector3(HALF + 0.27, 0.95, 1.72)], 0.012, "#d8a848 r0.8")
	ball(0.04, Vector3(HALF + 0.27, 0.92, 1.72), "#d8a848 r0.8")
	_applause = words("APPLAUSE", 0.13, Vector3(-HALF + 0.75, 3.08, 1.74), Color("5a2a24"), "bold")
	handle("Work the applause sign", Vector3(0.24, 0.3, 0.2), Vector3(-HALF - 0.27, 1.25, 1.7), func(_player: Player) -> void: applaud())
	box(Vector3(0.12, 0.18, 0.05), Vector3(-HALF - 0.27, 1.25, 1.66), "#2a2c30 r0.4")
	cylinder(0.024, 0.03, Vector3(-HALF - 0.27, 1.25, 1.69), "#d02c34 r0.3 g0.3").rotation.x = PI / 2.0
	_draw_curtains(false, true)
	set_process(false)


func capture() -> Variant:
	return {"open": is_open, "box": box_state}


func restore(state: Variant) -> void:
	_draw_curtains(bool(state.get("open", false)), true)
	box_state = int(state.get("box", 0)) as Box
	_show_box(true)


func waved(_player: Player) -> void:
	if not is_open:
		_draw_curtains(true)
	elif not _floating:
		_float()


# The curtain.

func _make_curtains() -> void:
	var outline := PackedVector2Array()
	for i: int in 45: # Pleats, from above.
		outline.append(Vector2(i * HALF / 44.0, 0.05 * sin(i * 1.15) + 0.02 * sin(i * 0.5)))
	for side: float in [-1.0, 1.0]:
		var cloth := SurfaceTool.new()
		cloth.begin(Mesh.PRIMITIVE_TRIANGLES)
		cloth.set_material(Blocks.material("velvet_red"))
		for i: int in outline.size() - 1:
			var a := Vector3(outline[i].x, 0, outline[i].y)
			var b := Vector3(outline[i + 1].x, 0, outline[i + 1].y)
			var out := Vector3(-(b - a).z, 0, (b - a).x).normalized()
			var tall := Vector3.UP * 2.42
			for turn: float in [1.0, -1.0]:
				var corners: Array[Vector3] = [a, b, b + tall, a + tall]
				var order: Array[int] = [0, 1, 2, 0, 2, 3]
				if turn > 0.0:
					order = [0, 2, 1, 0, 3, 2]
				for k: int in order:
					cloth.set_normal(out * turn)
					cloth.set_uv(Vector2(corners[k].x, corners[k].y))
					cloth.add_vertex(corners[k])
		var holder := pivot(Vector3(side * (HALF + 0.03), FLOOR + 0.015, 1.3))
		part(cloth.commit(), Vector3.ZERO, holder)
		var trim := Kit.Join.new()
		trim.box(Vector3(HALF, 0.05, 0.13), Vector3(HALF / 2.0, 0.05, 0), "#d8a848 r0.7")
		part(trim.done(), Vector3.ZERO, holder)
		holder.rotation.y = PI if side > 0.0 else 0.0
		_curtains.append(holder)


func _draw_curtains(now: bool, instant := false) -> void:
	is_open = now
	_rope.prompt = "Close the curtain" if now else "Open the curtain"
	var wide := 0.17 if now else 1.0
	if now or instant:
		_show_tricks(now)
	if instant:
		for holder: Node3D in _curtains:
			holder.scale.x = wide
		for spot: OmniLight3D in _spots:
			spot.light_energy = 1.7 if now else 0.0
		return
	sound("curtain", Vector3(0, 1.6, 1.3), -6.0)
	for holder: Node3D in _curtains:
		create_tween().tween_property(holder, "scale:x", wide, 1.6).set_trans(Tween.TRANS_SINE)
	for spot: OmniLight3D in _spots:
		create_tween().tween_property(spot, "light_energy", 1.7 if now else 0.0, 1.2)
	if now:
		_music.volume_db = -13.0
		_music.play()
		get_tree().create_timer(1.6, false).timeout.connect(applaud)
	else:
		_music.stop()
		await get_tree().create_timer(1.7, false).timeout
		if not is_open:
			_show_tricks(false)


## Nothing behind a closed curtain is drawn.
func _show_tricks(now: bool) -> void:
	for thing: Node3D in [_halves[0], _halves[1], _saw, _table]:
		thing.visible = now
	_table_handle.enabled = now and not _floating
	_box_handle.enabled = now


func applaud() -> void:
	if _clapping:
		return
	_clapping = true
	sound("mall_magic_applause", Vector3(0, 0.8, 4.4), -7.0) # From the seats.
	for i: int in 9:
		_applause.modulate = Color(2.4, 0.9, 0.5) if i % 2 == 0 else Color("7a3a2a")
		await get_tree().create_timer(0.35, false).timeout
	_applause.modulate = Color("5a2a24")
	await get_tree().create_timer(0.8, false).timeout
	_clapping = false


# The sawing box.

func _make_sawing_box() -> void:
	var red := "#a8282c r0.35"
	for side: float in [-1.0, 1.0]:
		var half := pivot(Vector3(1.15, FLOOR, 0.35))
		var join := Kit.Join.new()
		join.rounded(Vector3(0.88, 0.42, 0.5), 0.01, Vector3(side * 0.45, 0.86, 0), red)
		for y: float in [0.68, 1.04]:
			join.box(Vector3(0.89, 0.03, 0.51), Vector3(side * 0.45, y, 0), "brass")
		join.add(Shapes.prism(_star(), 0.01, Blocks.material("#e8bc5a r0.3 m0.6")), Vector3(side * 0.45, 0.86, 0.255))
		join.box(Vector3(0.8, 0.05, 0.42), Vector3(side * 0.45, 0.6, 0), "#1d1f24 r0.5")
		for x: float in [0.1, 0.8]:
			for z: float in [-0.18, 0.18]:
				join.cylinder(0.014, 0.56, Vector3(side * x, 0.31, z), "chrome")
				join.ball(Vector3.ONE * 0.05, Vector3(side * x, 0.025, z), "#1d1f24 r0.4")
		if side > 0.0: # The feet's end, with two holes.
			for z: float in [-0.1, 0.1]:
				join.cylinder(0.06, 0.006, Vector3(0.893, 0.86, z), "#141018 r0.9", Vector3(0, 0, PI / 2.0))
		else:
			join.cylinder(0.1, 0.006, Vector3(-0.893, 0.88, 0), "#141018 r0.9", Vector3(0, 0, PI / 2.0))
		part(join.done(), Vector3.ZERO, half)
		if side < 0.0:
			box(Vector3(0.004, 0.11, 0.2), Vector3(-0.9, 0.9, 0), "#f6ead0 r0.8", half)
			var sign_words := words("BACK\nSOON", 0.036, Vector3(-0.904, 0.9, 0), Color("a8282c"), "bold", half)
			sign_words.rotation.y = -PI / 2.0
		_halves.append(half)
	for z: float in [-0.1, 0.1]:
		var foot := pivot(Vector3(0.9, 0.84, z), _halves[1])
		var shoe := Kit.Join.new()
		shoe.cylinder(0.034, 0.1, Vector3(0.03, 0, 0), "#f0ece0 r0.9", Vector3(0, 0, PI / 2.0))
		shoe.ball(Vector3(0.1, 0.2, 0.078), Vector3(0.11, 0.05, 0), "#17171c r0.15")
		shoe.box(Vector3(0.02, 0.19, 0.074), Vector3(0.158, 0.045, 0), "#17171c r0.4")
		shoe.box(Vector3(0.05, 0.03, 0.05), Vector3(0.165, -0.03, 0), "#17171c r0.4")
		part(shoe.done(), Vector3.ZERO, foot)
		_feet.append(foot)
	_saw = pivot(Vector3(1.15, FLOOR + 1.5, 0.35))
	var blade := PackedVector2Array([Vector2(-0.45, 0.02)])
	for i: int in 30:
		blade.append(Vector2(-0.45 + i * 0.03, 0.0))
		blade.append(Vector2(-0.435 + i * 0.03, 0.018))
	blade.append_array(PackedVector2Array([Vector2(0.45, 0.05), Vector2(0.45, 0.16), Vector2(-0.45, 0.09)]))
	var saw := Kit.Join.new()
	saw.add(Shapes.prism(blade, 0.003, Blocks.material("chrome")), Vector3.ZERO, Vector3(0, PI / 2.0, 0))
	saw.tube([Vector3(0, 0.04, -0.45), Vector3(0, 0.02, -0.55), Vector3(0, 0.12, -0.6), Vector3(0, 0.18, -0.53), Vector3(0, 0.14, -0.45)], 0.016, "walnut")
	part(saw.done(), Vector3.ZERO, _saw)
	_box_handle = handle("", Vector3(2.1, 0.7, 0.8), Vector3(1.15, FLOOR + 0.9, 0.42), func(_player: Player) -> void: _work_box())
	_show_box(true)


func _show_box(instant := false) -> void:
	_box_handle.prompt = ["Saw it in half", "Pull the halves apart", "Put them back together"][box_state]
	var apart := 0.3 if box_state == Box.APART else 0.0
	var saw_at := Vector3(1.15, FLOOR + (1.5 if box_state == Box.WHOLE else 0.66), 0.35)
	if box_state == Box.APART:
		saw_at = Vector3(1.15, FLOOR + 1.5, 0.35)
	for i: int in 2:
		var x := 1.15 + (i * 2 - 1) * apart
		if instant:
			_halves[i].position.x = x
		else:
			create_tween().tween_property(_halves[i], "position:x", x, 0.8).set_trans(Tween.TRANS_SINE)
	if instant:
		_saw.position = saw_at
	else:
		create_tween().tween_property(_saw, "position", saw_at, 0.5)


func _work_box() -> void:
	if _busy:
		return
	_busy = true
	match box_state:
		Box.WHOLE:
			sound("mall_magic_saw", Vector3(1.15, 1.2, 0.3), -8.0)
			var tween := create_tween()
			for i: int in 6:
				tween.tween_property(_saw, "position", Vector3(1.15, FLOOR + 1.12 - i * 0.08, 0.35 + (0.17 if i % 2 == 0 else -0.17)), 0.38)
			_tap(16)
			await tween.finished
			box_state = Box.SAWN
			_show_box()
		Box.SAWN:
			box_state = Box.APART
			sound("mall_magic_drumroll", Vector3(1.15, 1.2, 0.3), -10.0)
			await get_tree().create_timer(1.5, false).timeout
			_show_box()
			_tap(40)
			await get_tree().create_timer(0.9, false).timeout
			applaud()
			Captions.say(self, "The feet don't seem to mind.")
		Box.APART:
			box_state = Box.WHOLE
			sound("door_close", Vector3(1.15, 1.2, 0.3), -12.0, 1.4)
			_show_box()
			await get_tree().create_timer(0.8, false).timeout
			sound("mall_magic_tada", Vector3(1.15, 1.2, 0.3), -10.0)
	_busy = false


## The feet kick about.
func _tap(times: int) -> void:
	for i: int in 2:
		var tween := create_tween()
		for k: int in times:
			tween.tween_property(_feet[i], "rotation:z", (0.3 if (k + i) % 2 == 0 else -0.12), 0.13)
		tween.tween_property(_feet[i], "rotation:z", 0.0, 0.2)


static func _star() -> PackedVector2Array:
	var points := PackedVector2Array()
	for i: int in 10:
		points.append(Vector2(sin(TAU * i / 10.0), cos(TAU * i / 10.0)) * (0.14 if i % 2 == 0 else 0.06))
	return points


# The floating table.

func _make_table() -> void:
	_table = pivot(Vector3(-1.35, FLOOR, 0.45))
	var join := Kit.Join.new()
	join.cylinder(0.33, 0.025, Vector3(0, 0.74, 0), "walnut")
	var hem: Array[Vector2] = [Vector2(0.37, 0.5), Vector2(0.345, 0.74), Vector2(0.335, 0.757), Vector2(0.0, 0.757)]
	join.lathe(hem, Vector3.ZERO, "#f2ece0 r0.95", 14)
	join.cylinder(0.022, 0.72, Vector3(0, 0.37, 0), "brass")
	for i: int in 3:
		var a := TAU * i / 3.0
		join.tube([Vector3(0, 0.14, 0), Vector3(sin(a) * 0.15, 0.1, cos(a) * 0.15), Vector3(sin(a) * 0.24, 0.015, cos(a) * 0.24)], 0.014, "brass")
	join.cylinder(0.055, 0.02, Vector3(0, 0.768, 0), "brass")
	join.cylinder(0.014, 0.2, Vector3(0, 0.87, 0), "#f6ead0 r0.6")
	join.ball(Vector3(0.018, 0.045, 0.018), Vector3(0, 0.995, 0), "#ffc860 r1 g4")
	part(join.done(), Vector3.ZERO, _table)
	_table_handle = handle("Tell the table to rise", Vector3(0.8, 1.1, 0.8), Vector3(-1.35, FLOOR + 0.6, 0.45), func(_player: Player) -> void: _float())


func _float() -> void:
	if _floating:
		return
	_floating = true
	_table_handle.enabled = false
	sound("mall_magic_sparkle", Vector3(-1.35, 1.2, 0.4), -10.0)
	_time = 0.0
	set_process(true)
	await get_tree().create_timer(4.5, false).timeout
	applaud()
	await get_tree().create_timer(5.0, false).timeout
	set_process(false)
	var home := create_tween().set_parallel()
	home.tween_property(_table, "position", Vector3(-1.35, FLOOR, 0.45), 1.4).set_trans(Tween.TRANS_SINE)
	home.tween_property(_table, "rotation", Vector3.ZERO, 1.0)
	await home.finished
	sound("mall_magic_cup", Vector3(-1.35, 0.4, 0.4), -12.0, 0.6)
	_table_handle.enabled = is_open
	_floating = false


func _process(delta: float) -> void:
	_time += delta
	var up := smoothstep(0.0, 2.5, _time) * 0.62
	_table.position = Vector3(-1.35 + sin(_time * 0.9) * 0.1 * up, FLOOR + up + sin(_time * 2.1) * 0.05 * up, 0.45)
	_table.rotation = Vector3(sin(_time * 1.3) * 0.14, _time * 0.25, cos(_time * 1.1) * 0.12) * up * 1.4
