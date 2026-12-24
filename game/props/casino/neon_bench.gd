class_name CasinoNeonBench
extends Prop
## Hob Pickett's bench. Glass is heated over the ribbon burner and bent along a paper pattern
## while it is soft, then it gets electrodes, is pumped empty, filled with gas and lit.
##
## The glass always lies with its last finished length on the paper, as a bender lays it, so
## the next length is right when it covers the next line. Nothing can be ruined for good.

enum Stage { CHOOSE, WORD, GLASS, HEAT, BEND, WELD, PUMP, GAS, READY, LIT }

const TOP := 0.915
const PAPER := Vector3(-0.5, TOP + 0.003, 0.08)
const BURNER := Vector3(-0.5, TOP + 0.13, -0.3)
const UPRIGHT := Vector3(0.36, 1.42, -0.3)
const TORCH := Vector3(0.12, TOP + 0.17, -0.06)
const GAUGE := Vector3(1.12, 1.5, -0.32)
const SOFT := 0.55 ## Hot enough to bend.
const SAGS := 1.12
const SET := 0.28
const CLOSE := 8.0 ## Degrees off that nobody will ever see.
const LONGEST := 8
const FONT_WIDE := 0.24

var stage := Stage.CHOOSE
var choice := 0
var piece: Dictionary = {}
var heat := 0.0
var angle := 0.0
var puffed := false
var welds := 0
var air := 1.0 ## 1 is the air of the room and 0 is nothing.

var _station: PropStation
var _paper: Node3D
var _tube: MeshInstance3D
var _hot: MeshInstance3D
var _glow := StandardMaterial3D.new()
var _flames: Array[MeshInstance3D] = []
var _torch: MeshInstance3D
var _needle: Node3D
var _made: CasinoNeonPiece
var _caps: MeshInstance3D
var _lever: Node3D
var _burn: AudioStreamPlayer3D
var _pump: AudioStreamPlayer3D
var _hum: AudioStreamPlayer3D
var _lift := 0.0 ## 1 while the glass is over the burner.
var _was_held := false
var _set_wait := 0.0
var _slide: Tween


func _ready() -> void:
	add_to_group(&"casino_neon_bench")
	_paper = pivot(PAPER)
	_paper.rotation.x = -PI / 2.0
	_tube = part(null, Vector3.ZERO)
	_hot = part(null, Vector3.ZERO)
	_glow.emission_enabled = true
	_glow.roughness = 0.2
	for i: int in 2: # Blue under yellow.
		var flame := part(_flame_mesh(0.6, 0.075 if i == 0 else 0.13), BURNER + Vector3(0, -0.042, 0.004 * i))
		flame.material_override = _flame_paint(Color(0.16, 0.42, 1.5) if i == 0 else Color(0.95, 0.42, 0.1, 0.32))
		flame.visible = false
		_flames.append(flame)
	_torch = part(_flame_mesh(0.05, 0.12), TORCH + Vector3(0, -0.12, 0.01))
	_torch.material_override = _flame_paint(Color(0.3, 0.6, 1.8))
	_torch.visible = false
	cylinder(0.075, 0.03, GAUGE, "#1c1b1a r0.4").rotation.x = PI / 2.0
	cylinder(0.066, 0.004, GAUGE + Vector3(0, 0, 0.0165), "#e9e0c4 r0.7").rotation.x = PI / 2.0
	words("AIR", 0.018, GAUGE + Vector3(0, -0.03, 0.02), Color("2a2018"), "sign")
	for i: int in 9:
		var turn := lerpf(2.1, -2.1, i / 8.0)
		box(Vector3(0.003, 0.012, 0.001), GAUGE + Vector3(-sin(turn) * 0.056, cos(turn) * 0.056, 0.019), "#2a2018").rotation.z = turn
	_needle = pivot(GAUGE + Vector3(0, 0, 0.022))
	box(Vector3(0.004, 0.056, 0.002), Vector3(0, 0.022, 0), "#a5281c r0.4", _needle)
	_lever = pivot(Vector3(1.32, TOP + 0.2, 0.02))
	box(Vector3(0.02, 0.16, 0.02), Vector3(0, 0.07, 0), "#8b8579 r0.4 m0.6", _lever)
	ball(0.022, Vector3(0, 0.155, 0), "#a5281c r0.4", _lever)
	_burn = loop("loop_casino_neon_burner", BURNER, -9.0, 9.0)
	_pump = loop("loop_casino_neon_pump", Vector3(1.1, 0.5, 0), -8.0, 10.0)
	_station = station("Bend glass", "", Vector3(2.7, 0.75, 0.8), Vector3(-0.05, 1.22, 0.02), Vector3(-0.5, 1.76, 0.58), Vector3(-0.5, 0.93, -0.08))
	_station.field_of_view = 56.0
	_station.began.connect(_sit)
	_station.finished.connect(_rise)
	_station.pressed.connect(_on_pressed)
	remember()
	set_process(false)
	_show()


## Chooses a pattern from outside, such as from the wall.
func lay_out(id: String) -> bool:
	if stage not in [Stage.CHOOSE, Stage.WORD, Stage.GLASS]:
		return false
	var patterns: Array = CasinoNeonLook.data().patterns
	for i: int in patterns.size():
		if patterns[i].id == id:
			choice = i
	_enter(Stage.CHOOSE)
	return true


func _sit() -> void:
	_was_held = false
	set_process(true)
	_enter(stage)


func _rise() -> void:
	set_process(false)
	Captions.offer(self, [])
	_burn.stop()
	_pump.stop()
	for flame: MeshInstance3D in _flames:
		flame.visible = false
	_torch.visible = false
	heat = 0.0
	if stage == Stage.BEND:
		stage = Stage.HEAT
	_show()


func _enter(now: Stage) -> void:
	stage = now
	heat = 0.0
	_was_held = false
	_set_wait = 0.0
	var offers: Array = []
	var hint := ""
	match stage:
		Stage.CHOOSE:
			hint = "A and D: turn the patterns over.  Space: start this one"
		Stage.WORD:
			hint = "Type up to %d letters.  Enter: start" % LONGEST
		Stage.GLASS:
			for glass: String in CasinoNeonPiece.GLASSES:
				offers.append(CasinoNeonPiece.GLASS_NAMES[glass])
			hint = "Choose the glass"
		Stage.HEAT:
			angle = 0.0
			puffed = false
			hint = "Hold Space: heat the glass until it is bright orange, then let go"
		Stage.BEND:
			hint = "A and D: bend it onto the line.  Space: blow, so the bend stays round"
		Stage.WELD:
			hint = "Hold Space: weld on the electrode. Let go when it turns yellow"
		Stage.PUMP:
			hint = "Hold Space: pump the air out"
		Stage.GAS:
			for gas: String in CasinoNeonPiece.GASES:
				offers.append("%s: %s" % [CasinoNeonPiece.GAS_NAMES[gas], CasinoNeonPiece.color_name({"gas": gas, "glass": piece.glass})])
			hint = "Choose what to fill it with"
		Stage.READY:
			hint = "Space: throw the switch"
		Stage.LIT:
			offers = ["Take it", "Leave it burning here", "Break it up and start again"]
			hint = "The wall behind the bench has hooks"
	if _station.in_use():
		_station.say_hint(hint)
		Captions.offer(self, offers)
		_look_at(stage)
	_show()


func _look_at(now: Stage) -> void:
	var up := now >= Stage.PUMP
	var eye := Vector3(0.62, 1.62, 1.12) if up else Vector3(-0.5, 1.76, 0.58)
	var focus := Vector3(0.62, 1.32, -0.3) if up else Vector3(-0.5, 0.93, -0.08)
	if now == Stage.WELD:
		eye = Vector3(-0.1, 1.5, 0.55)
		focus = Vector3(-0.1, 1.0, -0.12)
	if _slide != null:
		_slide.kill()
	_slide = create_tween()
	_slide.tween_property(_station.view, "transform", Transform3D(Basis.looking_at(focus - eye), eye - _station.position), 0.5).set_trans(Tween.TRANS_SINE)


func _on_pressed(event: InputEvent) -> void:
	var picked := Captions.picked(event)
	var patterns: Array = CasinoNeonLook.data().patterns
	match stage:
		Stage.CHOOSE:
			var step := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
			if step != 0:
				choice = posmod(choice + step, patterns.size() + 1)
				sound("casino_neon_paper", PAPER, -8.0)
				_show()
			elif event.is_action_pressed(&"fire"):
				if choice == patterns.size():
					piece = {"kind": "word", "word": "", "wobble": [], "glass": "clear", "gas": ""}
					_enter(Stage.WORD)
				else:
					piece = {"kind": "pattern", "id": patterns[choice].id, "angles": [], "glass": "clear", "gas": ""}
					_enter(Stage.GLASS)
		Stage.WORD:
			_type(event as InputEventKey)
		Stage.GLASS:
			if picked >= 0 and picked < CasinoNeonPiece.GLASSES.size():
				piece.glass = CasinoNeonPiece.GLASSES[picked]
				sound("casino_neon_glass", PAPER)
				_enter(Stage.HEAT)
		Stage.BEND:
			if event.is_action_pressed(&"fire") and not puffed:
				puffed = true
				sound("casino_neon_puff", PAPER, -4.0)
		Stage.GAS:
			if picked >= 0 and picked < CasinoNeonPiece.GASES.size():
				piece.gas = CasinoNeonPiece.GASES[picked]
				sound("casino_neon_fill", UPRIGHT)
				_enter(Stage.READY)
		Stage.READY:
			if event.is_action_pressed(&"fire"):
				light_it()
		Stage.LIT:
			match picked:
				0:
					take()
				1:
					_station.leave()
				2:
					sound("casino_neon_crack", UPRIGHT)
					_clear()
					_enter(Stage.CHOOSE)


func _type(key: InputEventKey) -> void:
	if key == null or not key.pressed:
		return
	var word: String = piece.word
	if key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		piece.word = word.strip_edges()
		if not String(piece.word).is_empty():
			_enter(Stage.GLASS)
		return
	if key.keycode == KEY_BACKSPACE:
		piece.word = word.left(-1)
	elif key.unicode > 0 and word.length() < LONGEST:
		var letter := String.chr(key.unicode).to_upper()
		if letter == " " and not word.is_empty() and not word.ends_with(" ") or (CasinoNeonLook.data().letters as Dictionary).has(letter):
			piece.word = word + letter
			sound("casino_neon_pencil", PAPER, -10.0, randf_range(0.9, 1.1))
	_show()


func _process(delta: float) -> void:
	var held := _station.is_held()
	match stage:
		Stage.HEAT:
			_heat_glass(delta, held)
		Stage.BEND:
			_bend_glass(delta)
		Stage.WELD:
			_weld(delta, held)
		Stage.PUMP:
			_pump_out(delta, held)
	_was_held = held


func _heat_glass(delta: float, held: bool) -> void:
	heat = clampf(heat + delta * (0.55 if held else -0.3), 0.0, 1.25)
	_lift = move_toward(_lift, 1.0, delta * 3.0)
	_play(_burn, true)
	_burn.pitch_scale = 1.15 if held else 0.9
	for flame: MeshInstance3D in _flames:
		flame.visible = true
		flame.scale.y = (1.25 if held else 0.7) * randf_range(0.9, 1.1)
	if _was_held and not held:
		if heat < SOFT:
			if heat > 0.1:
				Captions.say(self, "Still stiff. Hold it in the flame until it glows orange.", 2.5)
		elif piece.kind == "word":
			_bend_letter()
			return
		else:
			if heat > SAGS:
				Captions.say(self, "Too long in the flame. It sagged. Bend it back while it's soft.", 3.0)
				angle = -signf(_target()) * 14.0
				heat = 1.0
			var keep := heat
			var start := angle
			_enter(Stage.BEND)
			angle = start
			heat = keep
			sound("casino_neon_bend", PAPER, -8.0)
	_draw_glass()


## How far the pattern turns at this bend.
func _target() -> float:
	return float((CasinoNeonPiece.pattern(piece.id).turns as Array)[mini((piece.angles as Array).size(), (CasinoNeonPiece.pattern(piece.id).turns as Array).size() - 1)])


func _bend_glass(delta: float) -> void:
	_lift = move_toward(_lift, 0.0, delta * 3.5)
	_play(_burn, false)
	for flame: MeshInstance3D in _flames:
		flame.visible = false
	heat = maxf(heat - delta * 0.17, 0.0)
	var push := -_station.stick().x if _lift < 0.5 else 0.0
	if push != 0.0:
		angle = clampf(angle + push * 105.0 * clampf((heat - SET) / 0.3, 0.0, 1.0) * delta, -172.0, 172.0)
		_set_wait = 0.0
	var off := absf(angle - _target())
	if push == 0.0 and puffed and off < CLOSE:
		_set_wait += delta
	if heat <= SET or _set_wait > 0.3:
		_set_bend(off)
	_draw_glass()


func _set_bend(off: float) -> void:
	if off >= CLOSE:
		sound("casino_neon_tick", PAPER, -6.0)
		Captions.say(self, "It set %s of the line. Warm it again." % ("short" if absf(angle) < absf(_target()) else "past the end"), 3.0)
		var keep := angle
		_enter(Stage.HEAT)
		angle = keep
		return
	var angles: Array = piece.angles
	angles.append(snappedf(angle, 0.1))
	if not puffed:
		piece["pinched"] = int(piece.get("pinched", 0)) + 1
		Captions.say(self, "It set, a little flat. Next time, blow.", 2.5)
	sound("casino_neon_set", PAPER, -5.0, randf_range(0.95, 1.05))
	if angles.size() == (CasinoNeonPiece.pattern(piece.id).turns as Array).size():
		welds = 0
		_enter(Stage.WELD)
	else:
		_enter(Stage.HEAT)


## Letters are bent in one movement. All of the craft is in the heat.
func _bend_letter() -> void:
	var wobble: Array = piece.wobble
	var word: String = piece.word
	var off := clampf((heat - SAGS + 0.1) * 4.0, 0.0, 1.0) + clampf((0.68 - heat) * 5.0, 0.0, 0.7)
	wobble.append(snappedf(off, 0.01))
	sound("casino_neon_bend", PAPER, -6.0, 1.1)
	sound("casino_neon_set", PAPER, -8.0)
	Captions.say(self, "%s. %s" % [word[wobble.size() - 1], "Clean as a whistle." if off < 0.05 else "It leans a little. So did Hob's." if off < 0.5 else "That one has character."], 2.0)
	if wobble.size() < word.length() and word[wobble.size()] == " ":
		wobble.append(0.0)
	if wobble.size() >= word.length():
		welds = 0
		_enter(Stage.WELD)
	else:
		heat = 0.0
		_was_held = false
		_show()


func _weld(delta: float, held: bool) -> void:
	_play(_burn, held)
	_torch.visible = held
	_torch.scale.y = randf_range(0.9, 1.15)
	heat = clampf(heat + delta * (0.75 if held else -0.5), 0.0, 1.4)
	if _was_held and not held and heat > 0.15:
		if heat < 0.7:
			Captions.say(self, "A cold joint. It would leak by morning.", 2.5)
		elif heat > 1.2:
			Captions.say(self, "It dripped. Trim it and go again.", 2.5)
			heat = 0.2
		else:
			welds += 1
			heat = 0.0
			sound("casino_neon_weld", TORCH)
			if welds == 2:
				air = 1.0
				_enter(Stage.PUMP)
				return
	_draw_glass()


func _pump_out(delta: float, held: bool) -> void:
	_play(_pump, held)
	if held:
		air = maxf(air - delta * (0.42 if air > 0.3 else 0.2), 0.0)
	else:
		air = minf(air + delta * 0.02, 1.0)
	_needle.rotation.z = lerpf(-2.1, 2.1, 1.0 - air)
	if _made != null: # Thin air glows violet before the last of it is gone.
		_made._glass.power((0.28 + 0.12 * sin(Time.get_ticks_msec() * 0.03)) * smoothstep(0.35, 0.18, air) * smoothstep(0.0, 0.1, air))
	if air <= 0.0:
		_pump.stop()
		sound("casino_neon_set", GAUGE)
		Captions.say(self, "Empty. Emptier than anywhere else in the house.", 3.0)
		_enter(Stage.GAS)


func light_it() -> void:
	sound("casino_neon_lever", _lever.position)
	sound("casino_neon_strike", UPRIGHT, -2.0)
	_enter(Stage.LIT)
	_made.strike()
	fact("neon_bent")
	var flat := int(piece.get("pinched", 0))
	var wobble := 0.0
	for off: Variant in piece.get("wobble", []):
		wobble = maxf(wobble, float(off))
	Captions.say(self, "%s. %s" % [CasinoNeonPiece.title_of(piece).capitalize() if piece.kind != "word" else CasinoNeonPiece.title_of(piece),
			"Hob would have signed it." if flat == 0 and wobble < 0.05 else "Nobody will ever make another just like it."], 5.0)


func take() -> void:
	if stage != Stage.LIT:
		return
	var player := _station.player
	var made := CasinoNeonPiece.held(piece)
	_clear()
	_enter(Stage.CHOOSE)
	_station.leave()
	Hands.of(player).take(made)


func _clear() -> void:
	piece = {}
	welds = 0
	air = 1.0


func _play(speaker: AudioStreamPlayer3D, now: bool) -> void:
	if speaker.playing != now:
		speaker.playing = now


# --- What it looks like

func _show() -> void:
	_draw_paper()
	_draw_glass()
	if _made != null:
		_made.queue_free()
		_made = null
	if stage >= Stage.PUMP:
		_made = CasinoNeonPiece.new(piece if stage > Stage.GAS else piece.merged({"gas": "krypton"}, true))
		_made.position = UPRIGHT
		add_child(_made)
		_made.power(1.0 if stage == Stage.LIT else 0.0)
		var fits := minf(1.0, 1.0 / _made.extent.x)
		_made.scale = Vector3.ONE * fits
	_lever.rotation.x = 0.0 if stage == Stage.LIT else 1.9
	_needle.rotation.z = lerpf(-2.1, 2.1, 1.0 - air) if stage == Stage.PUMP else 2.1 if stage == Stage.GAS else -2.1
	if stage == Stage.LIT and _hum == null:
		_hum = loop("loop_casino_neon_buzz", UPRIGHT, -20.0, 6.0)
	if _hum != null and _hum.playing != (stage == Stage.LIT):
		_hum.playing = stage == Stage.LIT


## The paper: the pattern in blue pencil, or the word.
func _draw_paper() -> void:
	for child: Node in _paper.get_children():
		child.queue_free()
	if stage >= Stage.PUMP:
		return
	var patterns: Array = CasinoNeonLook.data().patterns
	var is_word: bool = piece.get("kind") == "word" if stage != Stage.CHOOSE else choice == patterns.size()
	var lines: Array[PackedVector2Array] = []
	var title := ""
	if is_word:
		var word: String = piece.get("word", "") if stage != Stage.CHOOSE else "HELLO"
		title = "Your own word" if stage == Stage.CHOOSE else "" if not word.is_empty() else "Type a word"
		if not word.is_empty():
			for line: PackedVector2Array in CasinoNeonPiece.word_lines(word):
				lines.append(_shrunk(line))
	else:
		var shape: Dictionary = patterns[choice] if stage == Stage.CHOOSE else CasinoNeonPiece.pattern(piece.id)
		title = shape.title
		lines.append(CasinoNeonLook.centered(CasinoNeonLook.bent(CasinoNeonLook.trace(shape.lengths, shape.turns, shape.start))))
	var ink := SurfaceTool.new()
	ink.begin(Mesh.PRIMITIVE_TRIANGLES)
	var drawn := false
	for line: PackedVector2Array in lines:
		var path := PackedVector3Array()
		for point: Vector2 in line:
			path.append(Vector3(point.x, point.y, 0))
		ink.append_from(Shapes.loose(Shapes.tube(path, 0.0035, null, 4)), 0, Transform3D.IDENTITY)
		drawn = true
	if drawn:
		ink.set_material(Blocks.material("#2c4f9a r0.9"))
		part(ink.commit(), Vector3.ZERO, _paper)
	if not title.is_empty():
		words(title, 0.036, Vector3(0, -0.29, 0.002), Color("2c4f9a"), "hand", _paper)


## Words may be wider than the paper, so they are drawn smaller on it.
func _shrunk(line: PackedVector2Array) -> PackedVector2Array:
	var made := PackedVector2Array()
	for point: Vector2 in line:
		made.append(point * 0.66)
	return made


## Cold glass, and the soft part of it in its own color.
func _draw_glass() -> void:
	var shown := stage in [Stage.HEAT, Stage.BEND, Stage.WELD]
	_tube.visible = shown
	_hot.visible = shown
	if not shown:
		return
	var glass: String = {"clear": "#cfdedb r0.08", "green": "#cfe3cc r0.25", "rose": "#ecd3d6 r0.25"}[piece.glass]
	if piece.kind == "word":
		_draw_letters(glass)
		return
	var shape := CasinoNeonPiece.pattern(piece.id)
	var done: Array = piece.angles
	var turns: Array = done.duplicate()
	if stage != Stage.WELD:
		turns.append(angle)
	while turns.size() < (shape.turns as Array).size():
		turns.append(0.0)
	var corners := CasinoNeonLook.trace(shape.lengths, turns, shape.start)
	# Lay the last finished length on its line.
	var truth := CasinoNeonLook.trace(shape.lengths, shape.turns, shape.start)
	var middle := _middle(CasinoNeonLook.bent(truth))
	var last := mini(done.size(), corners.size() - 2)
	var turn := (truth[last + 1] - truth[last]).angle() - (corners[last + 1] - corners[last]).angle()
	var place := func(point: Vector2) -> Vector2: return (point - corners[last]).rotated(turn) + truth[last] - middle
	var bend := corners[mini(last + 1, corners.size() - 1)]
	var path := PackedVector3Array()
	var over := smoothstep(0.0, 1.0, _lift) if stage != Stage.WELD else 0.0
	var spot: Vector2 = place.call(bend)
	var ends: Array[Vector2] = [place.call(corners[0]), place.call(corners[-1])]
	var shift := (BURNER + Vector3(0, 0.02, 0) - (PAPER + Vector3(spot.x, 0.012, -spot.y))) * over
	if stage == Stage.WELD:
		var end := ends[mini(welds, 1)]
		shift = TORCH - (PAPER + Vector3(end.x, 0.0, -end.y))
	var on_bench := func(point: Vector2) -> Vector3: return PAPER + Vector3(point.x, 0.012, -point.y) + shift
	for point: Vector2 in CasinoNeonLook.bent(corners):
		path.append(on_bench.call(place.call(point)))
	_set_mesh(_tube, path, 0.0085, Blocks.material(glass))
	var warm := PackedVector3Array()
	var center := spot if stage != Stage.WELD else ends[mini(welds, 1)]
	var reach := 0.07 if stage != Stage.WELD else 0.035
	var center_at: Vector3 = on_bench.call(center)
	for i: int in path.size() - 1:
		for k: int in 6:
			var at := path[i].lerp(path[i + 1], k / 6.0)
			if at.distance_to(center_at) < reach:
				warm.append(at)
	_show_heat(warm)


func _draw_letters(glass: String) -> void:
	var word: String = piece.word
	var done: int = (piece.wobble as Array).size() if stage != Stage.WELD else word.length()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Finished letters lie on the paper.
	var known: Dictionary = CasinoNeonLook.data().letters
	var counts: Array[int] = []
	for c: String in word:
		counts.append((known[c].strokes as Array).size() if known.has(c) else 0)
	var lines := CasinoNeonPiece.word_lines(word, piece.wobble)
	var n := 0
	for i: int in word.length():
		for k: int in counts[i]:
			if i < done:
				var path := PackedVector3Array()
				for point: Vector2 in _shrunk(lines[n]):
					path.append(PAPER + Vector3(point.x, 0.011, -point.y))
				tool.append_from(Shapes.loose(Shapes.tube(path, 0.0065, null, 6)), 0, Transform3D.IDENTITY)
			n += 1
	if stage == Stage.HEAT: # The next length of tube, over the flame.
		tool.append_from(Shapes.loose(Shapes.tube(PackedVector3Array([BURNER + Vector3(-0.34, 0.02, 0), BURNER + Vector3(0.34, 0.02, 0)]), 0.0085, null, 8)), 0, Transform3D.IDENTITY)
	tool.set_material(Blocks.material(glass))
	_tube.mesh = tool.commit()
	_tube.position = Vector3.ZERO
	var at := BURNER + Vector3(0, 0.02, 0)
	if stage == Stage.WELD:
		var end := _shrunk(lines[0])[0] if welds == 0 else _shrunk(lines[-1])[-1]
		var shift := TORCH - (PAPER + Vector3(end.x, 0, -end.y))
		_tube.position = shift
		at = TORCH + Vector3(0, 0.011, 0)
		_show_heat(PackedVector3Array([at + Vector3(-0.012, 0, 0), at + Vector3(0.012, 0, 0)]))
	else:
		_show_heat(PackedVector3Array([at + Vector3(-0.09, 0, 0), at, at + Vector3(0.09, 0, 0)]))


func _show_heat(path: PackedVector3Array) -> void:
	_hot.visible = heat > 0.06 and path.size() > 1
	if not _hot.visible:
		return
	_set_mesh(_hot, path, 0.0095 + 0.002 * clampf(heat - 0.8, 0.0, 0.4), _glow)
	var tint := Color("5a1208").lerp(Color("ff5a10"), clampf(heat / 0.7, 0.0, 1.0)).lerp(Color("ffe08a"), clampf((heat - 0.7) / 0.4, 0.0, 1.0))
	_glow.albedo_color = tint
	_glow.emission = tint
	_glow.emission_energy_multiplier = 0.4 + 2.4 * clampf(heat, 0.0, 1.1)


func _set_mesh(node: MeshInstance3D, path: PackedVector3Array, radius: float, paint: Material) -> void:
	# Made by hand, because Shapes.tube would remember every moment of the bend.
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, Shapes._tube(path, radius, 8))
	mesh.surface_set_material(0, paint)
	node.position = Vector3.ZERO
	node.mesh = mesh


static func _middle(line: PackedVector2Array) -> Vector2:
	var around := Rect2(line[0], Vector2.ZERO)
	for point: Vector2 in line:
		around = around.expand(point)
	return around.get_center()


static func _flame_mesh(wide: float, tall: float) -> ArrayMesh:
	var outline := PackedVector2Array([Vector2(-wide / 2.0, 0), Vector2(wide / 2.0, 0)])
	var teeth := maxi(1, roundi(wide / 0.045))
	for i: int in teeth * 2 - 1:
		outline.append(Vector2(wide / 2.0 - wide * (i + 1) / (teeth * 2.0), tall if i % 2 == 0 else tall * 0.55))
	return Shapes.prism(outline, 0.004, null)


static func _flame_paint(color: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	paint.albedo_color = color
	return paint


func capture() -> Dictionary:
	return {"stage": stage, "choice": choice, "piece": piece.duplicate(true), "welds": welds}


func restore(state: Dictionary) -> void:
	piece = (state.get("piece", {}) as Dictionary).duplicate(true)
	choice = int(state.get("choice", 0))
	welds = int(state.get("welds", 0))
	stage = int(state.get("stage", 0)) as Stage
	if piece.is_empty():
		stage = Stage.CHOOSE
	elif stage == Stage.BEND:
		stage = Stage.HEAT
	_enter(stage)
