class_name RomeFieldTable
extends Prop
## The field table: act 5, scene 2, fought over again with wooden legions. Stand on the
## south side to speak for Brutus and Cassius, on the north side for Antony and Octavius.
## The rules are in `field_battle_rules.gd`. A battle left halfway is still there later.

enum { WHO, WHERE } # What the player is choosing.

const CELL := 0.165
const TOP := 0.815
const HINT := "W A S D or mouse: choose     E or click: order     1, 2: calls     Q: end the hour     Esc: leave"
const NAMES: Array[String] = ["Brutus and Cassius", "Antony and Octavius"]
const CALLS: Array[Array] = [["Give the word", "Ride, Messala"], ["Hurl defiance", "Cross Antony"]]
const CALLS_DO: Array[Array] = [["Three more orders now. Next hour, only one.", "A legion that has gone may go again."], ["This hour your strikes take one more.", "Octavius and Antony change places."]]
const SLOTS: Array[Vector2] = [Vector2(-0.022, 0.018), Vector2(0.022, 0.018), Vector2(-0.022, -0.02), Vector2(0.022, -0.02)]
const HOURS: Array[String] = ["First hour", "Second hour", "Third hour", "Fourth hour", "Fifth hour. Rain", "Sixth hour. Rain", "Last light"]
const LIGHT: Array[Color] = [Color("ffe2b4"), Color("ffe0ae"), Color("ffd7a0"), Color("ffca90"), Color("b9c4dc"), Color("a4b0d0"), Color("ff9a5c")]
const SHOWS: Array[float] = [1.5, 1.5, 1.4, 1.3, 1.0, 0.9, 0.8]

var battle: RomeFieldBattle
var posts: Array[PropStation] = []
var side := 0 # The one the player speaks for.
var fought := 0

var _dice := RandomNumberGenerator.new()
var _cursor := Vector2i(4, 1)
var _who: RomeFieldBattle.Legion
var _mode := WHO
var _begun := false
var _steps: Array[Callable] = []
var _wait := 0.0
var _marching := 0.0 # Seconds since the computer's side last did something.
var _sent := 0 # Orders the computer has given this hour.
var _ask := Callable()
var _pieces: Array[Node3D] = []
var _tents: Array[Array] = [[], []]
var _marks: Array[MeshInstance3D] = []
var _ring: MeshInstance3D
var _plate: Node3D
var _title: Label3D
var _line: Label3D
var _calls: Label3D
var _pips: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _voice: Voice
var _go_paint: StandardMaterial3D
var _strike_paint: StandardMaterial3D
var _rain: MeshInstance3D


func _ready() -> void:
	_dice.randomize()
	battle = RomeFieldBattle.new()
	_shape_land()
	_make_marks()
	for i: int in 2:
		var far := 1.0 if i == 0 else -1.0
		var post := station("Fight for " + NAMES[i], HINT, Vector3(1.5, 0.35, 0.28), Vector3(0, 0.9, 0.62 * far), Vector3(0, 1.86, 1.02 * far), Vector3(0, 0.72, 0.03 * far))
		post.name = "South" if i == 0 else "North"
		if i == 1: # Turned to face whoever stands there.
			var view := post.view.global_transform
			post.rotation.y = PI
			post.view.global_transform = view
		post.wants_mouse = true
		post.field_of_view = 52.0
		post.began.connect(_begin.bind(i))
		post.finished.connect(_leave)
		post.pressed.connect(_on_pressed)
		posts.append(post)
	_voice = Voice.add_to(self, Vector3(0, 1.4, 0))
	_light = lamp(Vector3(0, 1.75, 0), LIGHT[0], SHOWS[0], 2.6)
	_place_all()
	_tell()
	remember()
	set_process(false)


func capture() -> Dictionary:
	return {"battle": battle.to_data(), "side": side, "fought": fought, "begun": _begun}


func restore(state: Dictionary) -> void:
	battle = RomeFieldBattle.from_data(state.get("battle", {}))
	side = clampi(int(state.get("side", 0)), 0, 1)
	fought = int(state.get("fought", 0))
	_begun = bool(state.get("begun", false))
	_steps.clear()
	_place_all()
	_tell()


# The model

static func spot(at: Vector2i) -> Vector3:
	return Vector3((at.x - 4) * CELL, TOP + land((at.x - 4) * CELL, (3 - at.y) * CELL), (3 - at.y) * CELL)


## The lie of the model's land, flat enough in the middle of a square to stand on.
static func land(x: float, z: float) -> float:
	var high := 0.004 * sin(x * 9.0) * cos(z * 7.0) + 0.004
	for hill: Vector2i in RomeFieldBattle.HILLS:
		var away := Vector2(x - (hill.x - 4) * CELL, z - (3 - hill.y) * CELL).length() / CELL
		high += 0.042 * smoothstep(0.86, 0.36, away)
	for wet: Vector2i in RomeFieldBattle.MARSH:
		var away := Vector2(x - (wet.x - 4) * CELL, z - (3 - wet.y) * CELL).length() / CELL
		high -= 0.006 * smoothstep(0.75, 0.45, away)
	return high


func _shape_land() -> void:
	const FINE := 8
	var wide := RomeFieldBattle.WIDE * FINE
	var deep := RomeFieldBattle.DEEP * FINE
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j: int in deep + 1:
		for i: int in wide + 1:
			var x := (float(i) / FINE - RomeFieldBattle.WIDE / 2.0) * CELL
			var z := (float(j) / FINE - RomeFieldBattle.DEEP / 2.0) * CELL
			var color := Color("6d6a3c").lerp(Color("85784a"), 0.5 + 0.5 * sin(x * 31.0 + sin(z * 23.0) * 2.0) * cos(z * 27.0))
			var up := land(x, z)
			color = color.lerp(Color("a08a58"), smoothstep(0.012, 0.045, up))
			for wet: Vector2i in RomeFieldBattle.MARSH:
				var away := Vector2(x - (wet.x - 4) * CELL, z - (3 - wet.y) * CELL).length() / CELL
				color = color.lerp(Color("2f4a4c"), 0.85 * smoothstep(0.72, 0.5, away + 0.06 * sin(x * 90.0) * sin(z * 80.0)))
			for column: int in [2, 6]: # The roads between the camps.
				color = color.lerp(Color("a3885f"), 0.6 * smoothstep(0.022, 0.01, absf(x - (column - 4) * CELL - sin(z * 6.0) * 0.012)))
			if i % FINE == 0 or j % FINE == 0:
				color = color.darkened(0.32)
			tool.set_color(color)
			tool.set_normal(Vector3(land(x - 0.01, z) - land(x + 0.01, z), 0.02, land(x, z - 0.01) - land(x, z + 0.01)).normalized())
			tool.add_vertex(Vector3(x, TOP + up, z))
	for j: int in deep:
		for i: int in wide:
			var a := j * (wide + 1) + i
			for corner: int in [a, a + 1, a + wide + 1, a + 1, a + wide + 2, a + wide + 1]:
				tool.add_index(corner)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.85
	var mesh := tool.commit()
	mesh.surface_set_material(0, paint)
	part(mesh, Vector3.ZERO)


func _make_marks() -> void:
	_go_paint = RomeField.glow(Color(1.0, 0.86, 0.45, 0.34))
	_strike_paint = RomeField.glow(Color(0.95, 0.16, 0.08, 0.6))
	for i: int in RomeFieldBattle.WIDE * RomeFieldBattle.DEEP:
		var tile := PlaneMesh.new()
		tile.size = Vector2.ONE * CELL * 0.86
		var mark := part(tile, spot(Vector2i(i % RomeFieldBattle.WIDE, i / RomeFieldBattle.WIDE)) + Vector3.UP * 0.006)
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mark.visible = false
		_marks.append(mark)
	_ring = MeshInstance3D.new()
	var hoop := TorusMesh.new()
	hoop.inner_radius = CELL * 0.6
	hoop.outer_radius = CELL * 0.66
	hoop.rings = 4
	hoop.ring_segments = 6
	hoop.material = RomeField.glow(Color(1.0, 0.93, 0.7, 0.95))
	_ring.mesh = hoop
	_ring.rotation.y = PI / 4
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	add_child(_ring)
	for legion: RomeFieldBattle.Legion in battle.legions:
		_pieces.append(_make_piece(legion))
	for whose: int in 2:
		for i: int in 2:
			var node := pivot(spot(RomeFieldBattle.CAMPS[whose][i]) + Vector3.UP * 0.001)
			part(RomeField.piece("tents", whose), Vector3.ZERO, node)
			var fire := RomeFlame.add(node, Vector3(0.01, 0.015, 0.0), 0.075)
			fire.visible = false
			_tents[whose].append(node)
	# What the two sides read: a strip of parchment on the near edge.
	_plate = pivot(Vector3.ZERO)
	var sheet := box(Vector3(1.4, 0.004, 0.25), Vector3(0, 0.846, 0.715), "#cbb98d r0.95", _plate)
	sheet.rotation.x = deg_to_rad(28)
	_title = _write(0.042, Vector3(-0.67, 0, -0.092), sheet, "serif_bold", Color("5b2119"))
	_line = _write(0.032, Vector3(-0.67, 0, -0.04), sheet, "serif", Color("241c16"))
	_calls = _write(0.027, Vector3(-0.67, 0, 0.056), sheet, "serif", Color("4a3a2c"))
	for i: int in RomeFieldBattle.ORDERS + 1:
		_pips.append(cylinder(0.011, 0.006, Vector3(0.65 - i * 0.034, 0.005, -0.092), RomeField.GILT, sheet))
	_rain = part(_rain_mesh(), Vector3(0, TOP, 0))
	_rain.visible = false


func _write(height: float, at: Vector3, on: Node3D, font: String, color: Color) -> Label3D:
	var label := words("", height, Vector3(at.x, 0.0035, at.z), color, font, on)
	label.rotation.x = -PI / 2
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.offset = Vector2.ZERO
	label.width = 1.3 / label.pixel_size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.line_spacing = -6
	return label


func _rain_mesh() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_LINES)
	var dice := RandomNumberGenerator.new()
	dice.seed = 4
	for i: int in 160:
		var at := Vector3(dice.randf_range(-0.72, 0.72), dice.randf_range(0.06, 0.42), dice.randf_range(-0.56, 0.56))
		tool.add_vertex(at)
		tool.add_vertex(at + Vector3(0.006, -0.035, 0.0))
	var mesh := tool.commit()
	mesh.surface_set_material(0, RomeField.glow(Color(0.7, 0.78, 0.95, 0.35)))
	return mesh


func _make_piece(legion: RomeFieldBattle.Legion) -> Node3D:
	var node := pivot(Vector3.ZERO)
	var facing := pivot(Vector3.ZERO, node)
	facing.rotation.y = PI if legion.side == 0 else 0.0
	rounded(Vector3(0.112, 0.008, 0.1), 0.003, Vector3(0, 0.004, 0), "#5a3b24 r0.6" if legion.side == 0 else "#4a2018 r0.6", facing)
	var men := pivot(Vector3(0, 0.008, 0), facing)
	men.name = "Men"
	for i: int in legion.full:
		var at := SLOTS[i] if legion.full > 2 else Vector2(SLOTS[i].x, 0)
		var man := part(RomeField.piece("horse" if legion.horse else "foot", legion.side), Vector3(at.x, 0, at.y), men)
		man.scale = Vector3.ONE * 1.18
	if legion.name in ["Brutus", "Cassius", "Antony", "Octavius"]:
		part(RomeField.piece("standard", legion.side), Vector3(0, 0.008, -0.002), facing)
	var tag := words(legion.name, 0.03, Vector3(0, 0.142 if legion.full == 4 else 0.105, 0), Color("fff2d6"), "serif_bold", node)
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.outline_size = 14
	tag.outline_modulate = Color(0.06, 0.03, 0.02, 0.85)
	tag.no_depth_test = true
	tag.visible = false
	tag.name = "Tag"
	return node


func _place_all() -> void:
	for legion: RomeFieldBattle.Legion in battle.legions:
		_pieces[legion.id].position = spot(legion.at)
		_count(legion)
	for whose: int in 2:
		for i: int in 2:
			_burn_tents(whose, i, not battle.camps[whose][i])
	_show_hour()


## Shows as many men as a legion has left.
func _count(legion: RomeFieldBattle.Legion) -> void:
	var node := _pieces[legion.id]
	node.visible = legion.strength > 0
	var men := node.find_child("Men", true, false)
	for i: int in men.get_child_count():
		(men.get_child(i) as Node3D).visible = i < legion.strength


func _burn_tents(whose: int, which: int, lost: bool) -> void:
	var node: Node3D = _tents[whose][which]
	node.scale = Vector3(1, 0.45 if lost else 1.0, 1)
	(node.get_node(^"Flame") as Node3D).visible = lost


func _show_hour() -> void:
	var i := clampi(battle.hour - 1, 0, LIGHT.size() - 1)
	_light.light_color = LIGHT[i]
	_light.light_energy = SHOWS[i] if battle.over == RomeFieldBattle.End.NONE else 0.7
	_rain.visible = battle.hour in [5, 6] and battle.over == RomeFieldBattle.End.NONE


# Taking the post

func _begin(as_side: int) -> void:
	side = as_side
	_plate.rotation.y = 0.0 if side == 0 else PI
	if battle.over != RomeFieldBattle.End.NONE:
		battle = RomeFieldBattle.new()
		_begun = false
		_place_all()
	for node: Node3D in _pieces:
		(node.get_node(^"Tag") as Node3D).visible = true
	_clear()
	_cursor = _first().at
	_mode = WHO
	set_process(true)
	if not _begun:
		_begun = true
		sound("rome_field_horn", Vector3.UP, -6.0)
		_steps.append(func() -> float:
			_say("prepare" if side == 0 else "left_hand")
			return 0.2)
	_point()


func _leave() -> void:
	for node: Node3D in _pieces:
		(node.get_node(^"Tag") as Node3D).visible = false
	if _ask.is_valid(): # Left without an answer: carry on the plain way.
		var then := _ask
		_ask = Callable()
		then.call(1)
	_who = null
	_clear()
	_ring.visible = false
	RomeField.ask_no_more(self)
	_tell()


func is_used() -> bool:
	return posts[0].in_use() or posts[1].in_use()


## True while pieces are moving, or the other side is thinking.
func is_busy() -> bool:
	return not _steps.is_empty() or _wait > 0.0 or (battle.over == RomeFieldBattle.End.NONE and battle.turn != side)


func _first() -> RomeFieldBattle.Legion:
	for legion: RomeFieldBattle.Legion in battle.standing(side):
		if battle.can_act(legion):
			return legion
	var left := battle.standing(side)
	return battle.legions[0] if left.is_empty() else left[0]


func _process(delta: float) -> void:
	if _rain.visible:
		_rain.position.y = TOP + 0.02 - fmod(Time.get_ticks_msec() / 1000.0 * 0.6, 0.035)
	_wait -= delta
	while _wait <= 0.0 and not _steps.is_empty():
		var step: Callable = _steps.pop_front()
		_wait = step.call()
	if _wait > 0.0 or not _steps.is_empty() or _ask.is_valid():
		return
	_wait = 0.0
	if battle.over == RomeFieldBattle.End.NONE and battle.turn != side:
		_think()
	elif not is_used():
		set_process(false)


# The other general

func _think() -> void:
	var call_now := battle.advise_call()
	if call_now >= 0:
		_steps.append(_call_step.bind(call_now, null))
		return
	var plan := battle.advise(_dice)
	if plan.is_empty():
		_steps.append(_next_hour)
		return
	var legion: RomeFieldBattle.Legion = plan.legion
	var foe: RomeFieldBattle.Legion = plan.foe
	if plan.to != legion.at:
		_steps.append(_move_step.bind(legion, plan.to))
	if foe != null:
		_steps.append(_strike_step.bind(legion, foe))


# What happens, one piece after another. Each gives the seconds it takes.

func _move_step(legion: RomeFieldBattle.Legion, to: Vector2i) -> float:
	var node := _pieces[legion.id]
	var from := node.position
	battle.go(legion, to)
	sound("foley_hooves" if legion.horse else "rome_field_march", from, -10.0)
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		var at := from.lerp(spot(to), smoothstep(0.0, 1.0, t))
		at.y = maxf(at.y, TOP + land(at.x, at.z)) + 0.012 * sin(t * PI)
		node.position = at, 0.0, 1.0, 0.45)
	if battle.is_among_tents(legion):
		_steps.push_front(func() -> float:
			_say("in_your_tents" if legion.side == 1 else "my_tents", legion.name == "Antony" or legion.side == 0)
			return 0.3)
	_tell()
	return 0.5


func _strike_step(legion: RomeFieldBattle.Legion, foe: RomeFieldBattle.Legion) -> float:
	var node := _pieces[legion.id]
	var other := _pieces[foe.id]
	var home := node.position
	var hit := battle.strike(legion, foe)
	var way := (other.position - home) * 0.42
	var tween := create_tween()
	tween.tween_property(node, "position", home + way, 0.14).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(func() -> void:
		sound("rome_field_clash", home, -7.0, _dice.randf_range(0.9, 1.1))
		if foe.strength <= 0 or legion.strength <= 0:
			sound("rome_field_fall", home, -6.0)
		_count(foe)
		_count(legion)
		_float("-%d" % hit.x, other.position)
		if hit.y > 0:
			_float("-%d" % hit.y, home))
	tween.tween_property(node, "position", home, 0.25)
	_tell("%s takes %d from %s%s" % [legion.name, hit.x, foe.name, "." if hit.y == 0 else ", and loses %d." % hit.y])
	if battle.over != RomeFieldBattle.End.NONE:
		_steps.append(_finish)
	return 0.75


func _float(text: String, at: Vector3) -> void:
	var label := words(text, 0.045, at + Vector3.UP * 0.12, Color("ffd9a0"), "serif_bold")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.outline_size = 16
	label.outline_modulate = Color(0.25, 0.02, 0.01, 0.9)
	var tween := create_tween()
	tween.tween_property(label, "position:y", at.y + 0.2, 0.9)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.9).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(label, "outline_modulate:a", 0.0, 0.9).set_ease(Tween.EASE_IN)
	tween.tween_callback(label.queue_free)


func _call_step(which: int, about: RomeFieldBattle.Legion) -> float:
	var whose := battle.turn
	battle.call_out(which, about)
	sound("rome_field_horn" if whose == side else "rome_field_horn_low", Vector3.UP, -4.0)
	if whose == 0:
		_say("word" if which == 0 else "ride")
		if which == 0 and side == 1:
			_tell("Brutus gives the word, too early. He has three more orders now, and one next hour.")
	else:
		_say("defiance" if which == 0 else "cross")
		if which == 1:
			for name: String in ["Antony", "Octavius"]:
				var legion := battle.named(name)
				create_tween().tween_property(_pieces[legion.id], "position", spot(legion.at), 0.6)
		elif side == 0:
			_tell("Octavius hurls defiance. This hour their strikes take one more.")
	return 1.4


## Ends the hour of whoever's turn it is.
func _next_hour() -> float:
	var ended := battle.turn
	var hour := battle.hour
	var takers := battle.pass_on()
	_clear()
	for legion: RomeFieldBattle.Legion in takers:
		var which := RomeFieldBattle.CAMPS[1 - legion.side].find(legion.at)
		_burn_tents(1 - legion.side, which, true)
		sound("rome_light", spot(legion.at))
		sound("rome_field_cheer", spot(legion.at), -8.0)
	_show_hour()
	if battle.over != RomeFieldBattle.End.NONE:
		_steps.append(_finish)
		return 1.0
	if battle.hour != hour:
		sound("rome_field_drum", Vector3.UP, -8.0)
		if battle.hour == RomeFieldBattle.RAIN_AT and Rome.of(self) != null:
			Rome.of(self).strike(0.5)
	if ended != side:
		_cursor = _first().at
	else:
		_line.text = ""
	for legion: RomeFieldBattle.Legion in takers:
		if legion.side != side:
			if legion.side == 0: # "His soldiers fell to spoil."
				battle.spoil(legion)
				_count(legion)
		else:
			_steps.append(_ask_spoil.bind(legion))
	if battle.turn == side and side == 0 and battle.hour == 4 and not battle.asked:
		battle.asked = true
		if battle.named("Cassius").strength > 0 and battle.named("Titinius").strength > 0:
			_steps.append(_ask_titinius)
	_tell()
	_point()
	return 0.8 if takers.is_empty() else 1.6


func _ask_spoil(legion: RomeFieldBattle.Legion) -> float:
	_question("The tents are yours.", ["Let them fall to spoil. One man more, and nothing else this hour.", "Drive on."], func(which: int) -> void:
		if which == 0:
			battle.spoil(legion)
			_count(legion))
	return 0.0


func _ask_titinius() -> float:
	_say("send_titinius")
	_question("Horsemen in the dust, beyond the tents. Friend or enemy?", ["Send Titinius to see. He is gone this hour.", "Trust your own eyes. Cassius stays where he is this hour."], func(which: int) -> void:
		if which == 0:
			var rider := battle.named("Titinius")
			rider.moved = true
			rider.struck = true
			var cassius := battle.named("Cassius")
			cassius.strength = mini(cassius.strength + 1, cassius.full)
			_count(cassius)
			_say("back_again")
			_tell("They were friends. One of them stays with Cassius.")
		else:
			var cassius := battle.named("Cassius")
			cassius.moved = true
			cassius.struck = true
			_tell("Cassius sees enemies everywhere, and stands."))
	return 0.0


func _question(text: String, answers: Array, then: Callable) -> void:
	if not is_used():
		then.call(1)
		return
	_ask = then
	_tell(text)
	Captions.offer(self, answers)


func _answer(which: int) -> void:
	var then := _ask
	_ask = Callable()
	Captions.offer(self, [])
	then.call(which)
	_point()


func _finish() -> float:
	fought += 1
	_begun = false
	_clear()
	_ring.visible = false
	_show_hour()
	var line := "but_change"
	var text := "It is but change: each has the other's tents."
	match battle.over:
		RomeFieldBattle.End.DUSK:
			line = "day_will_end"
			text = "Nobody has anything. The day ends all the same."
		RomeFieldBattle.End.ROUT, RomeFieldBattle.End.HELD:
			var rout := battle.over == RomeFieldBattle.End.ROUT
			if battle.winner == 0:
				line = "second_fight"
				text = "Brutus has the field. The play has no line for this. The prompter has turned two pages at once." if rout else "Brutus holds the better ground at dusk. He would like to stop here."
			else:
				line = "sun_of_rome"
				text = "A rout, as it is written." if rout else "Antony and Octavius hold the field, as it is written."
	_say(line)
	_tell(text)
	sound("rome_field_horn_low" if battle.winner != side else "rome_field_horn", Vector3.UP, -5.0)
	Rome.play(self, "5.2")
	var rome := Rome.of(self)
	if rome != null:
		var won: String = "nobody" if battle.winner < 0 else ["brutus", "antony"][battle.winner]
		rome.memory["philippi"] = won
		rome.tell(&"battle", {"winner": won})
	return 0.5


# The player's orders

func _on_pressed(event: InputEvent) -> void:
	if _ask.is_valid():
		var answer := Captions.picked(event)
		if answer in [0, 1]:
			_answer(answer)
		return
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		_on_mouse(event as InputEventMouse)
		return
	if battle.over != RomeFieldBattle.End.NONE:
		if event.is_action_pressed(&"fire") and not is_busy():
			_begin(side)
		return
	var ahead := 1 if side == 0 else -1
	for way: Array in [[&"forward", Vector2i(0, ahead)], [&"back", Vector2i(0, -ahead)], [&"left", Vector2i(-ahead, 0)], [&"right", Vector2i(ahead, 0)]]:
		if event.is_action_pressed(way[0], true):
			_aim(_cursor + (way[1] as Vector2i))
			return
	if is_busy():
		return
	var call_out := Captions.picked(event)
	if call_out in [0, 1]:
		_make_call(call_out)
	elif event.is_action_pressed(&"extra"):
		_who = null
		_mode = WHO
		_steps.append(_next_hour)
	elif event.is_action_pressed(&"fire"):
		_choose()


func _on_mouse(event: InputEventMouse) -> void:
	var camera := get_viewport().get_camera_3d()
	var ray := global_transform.affine_inverse() * camera.project_ray_origin(event.position)
	var way := global_basis.inverse() * camera.project_ray_normal(event.position)
	if way.y > -0.05:
		return
	var at := ray + way * ((TOP + 0.02 - ray.y) / way.y)
	var cell := Vector2i(roundi(at.x / CELL) + 4, 3 - roundi(at.z / CELL))
	if RomeFieldBattle.is_inside(cell) and cell != _cursor:
		_aim(cell)
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or is_busy():
		return
	if battle.over != RomeFieldBattle.End.NONE:
		_begin(side)
	elif click.button_index == MOUSE_BUTTON_RIGHT:
		_drop()
	elif click.button_index == MOUSE_BUTTON_LEFT and RomeFieldBattle.is_inside(cell):
		_choose()


func _aim(cell: Vector2i) -> void:
	if RomeFieldBattle.is_inside(cell):
		_cursor = cell
		_point()


func _drop() -> void:
	_who = null
	_mode = WHO
	_point()


func _choose() -> void:
	if battle.turn != side:
		return
	var there := battle.on(_cursor)
	if _mode == WHO or (there != null and there.side == side and there != _who):
		if there != null and battle.can_act(there):
			_who = there
			_mode = WHERE
			sound("clink", spot(_cursor), -14.0)
		_point()
		return
	if there == _who:
		_drop()
		return
	if there != null:
		var ground := battle.best_ground(_who, there)
		if ground.x < 0:
			return
		if ground != _who.at:
			_steps.append(_move_step.bind(_who, ground))
		_steps.append(_strike_step.bind(_who, there))
	elif _who.moved or not battle.reach(_who).has(_cursor):
		return
	else:
		_steps.append(_move_step.bind(_who, _cursor))
	_steps.append(_after_order.bind(_who))
	_who = null
	_mode = WHO
	_clear()


## Keeps a legion chosen if it can still strike, and ends the hour when nothing is left.
func _after_order(legion: RomeFieldBattle.Legion) -> float:
	if battle.over != RomeFieldBattle.End.NONE:
		return 0.0
	if battle.can_act(legion):
		_who = legion
		_mode = WHERE
		_cursor = battle.foes_beside(legion, legion.at)[0].at
	_point()
	return 0.0


func _make_call(which: int) -> void:
	var about := battle.on(_cursor)
	if battle.turn != side or not battle.can_call(which, about):
		if battle.turn == side and side == 0 and which == 1 and not battle.called[0][1]:
			_tell("Point at one of your legions that has gone already.")
		return
	_drop()
	_steps.append(_call_step.bind(which, about))
	_steps.append(func() -> float:
		_point()
		return 0.0)


# Telling

func _say(line: String, really := true) -> void:
	if really:
		_voice.speak("rome_field_battle/" + line)


func _clear() -> void:
	for mark: MeshInstance3D in _marks:
		mark.visible = false


func _mark(at: Vector2i, paint: StandardMaterial3D) -> void:
	var mark := _marks[at.y * RomeFieldBattle.WIDE + at.x]
	mark.material_override = paint
	mark.visible = true


## Shows what the cursor is on and what could be done there.
func _point() -> void:
	_clear()
	_ring.visible = is_used() and battle.over == RomeFieldBattle.End.NONE
	_ring.position = spot(_cursor) + Vector3.UP * 0.01
	if not is_used() or battle.turn != side or battle.over != RomeFieldBattle.End.NONE:
		_tell()
		return
	var there := battle.on(_cursor)
	if _mode == WHO or _who == null:
		for legion: RomeFieldBattle.Legion in battle.standing(side):
			if battle.can_act(legion):
				_mark(legion.at, _go_paint)
		_tell(_about(there))
		return
	var ways := battle.reach(_who)
	for at: Vector2i in ways:
		_mark(at, _go_paint)
	for foe: RomeFieldBattle.Legion in battle.standing(1 - side):
		if battle.best_ground(_who, foe).x >= 0:
			_mark(foe.at, _strike_paint)
	if there == _who:
		_tell("%s: go where?" % _who.name)
	elif there != null and there.side != side:
		var ground := battle.best_ground(_who, there)
		if ground.x < 0:
			_tell("%s is too far for %s." % [there.name, _who.name])
		else:
			var chance := battle.odds(_who, ground, there)
			_tell("%s: strike %s for %d%s" % [_who.name, there.name, chance.x, "." if chance.y == 0 else ", and lose %d." % chance.y])
	elif there == null and ways.has(_cursor):
		_tell("%s: go here. %s" % [_who.name, _ground_words(_cursor)])
	else:
		_tell("Too far for %s." % _who.name if there == null else _about(there))


func _about(there: RomeFieldBattle.Legion) -> String:
	if there == null:
		return _ground_words(_cursor) if battle.orders > 0 else "No orders left. Q ends the hour."
	var men := "%s, %d %s of %d. " % [there.name, there.strength, "horse" if there.horse else "men", there.full]
	if there.side != side:
		return men + ("Horse strike for one more, and go three squares." if there.horse else "")
	if battle.can_act(there):
		return men + ("E gives an order." if not there.moved else "Can still strike.")
	return men + ("Gone this hour." if there.moved else "No orders left. Q ends the hour.")


func _ground_words(at: Vector2i) -> String:
	if at in RomeFieldBattle.HILLS:
		return "A hill. Strikes down from it take one more."
	if at in RomeFieldBattle.MARSH:
		return "Marsh. Slow going."
	for whose: int in 2:
		var camp := RomeFieldBattle.CAMPS[whose].find(at)
		if camp >= 0 and battle.camps[whose][camp]:
			return "Their tents. Stand here until your next hour and they are yours." if whose != side else "Your tents."
	return ""


func _tell(text := "") -> void:
	var playing := battle.over == RomeFieldBattle.End.NONE
	if not _begun and playing:
		_title.text = "The Field at Philippi"
		_line.text = "Two sides, four camps, seven hours."
		_calls.text = "Take the tents behind the other side. Stand where you like: north for Antony, south for Brutus."
	elif not playing:
		_title.text = "The day is over"
		_line.text = text if not text.is_empty() else _line.text
		_calls.text = "E sets the legions out again."
	else:
		var yours := battle.turn == side
		_title.text = "%s. %s" % [HOURS[battle.hour - 1], "Your orders" if yours else "The enemy moves"]
		if not text.is_empty() or yours:
			_line.text = text
		var parts := PackedStringArray()
		for i: int in 2:
			if not battle.called[side][i]:
				parts.append("[%d] %s: %s" % [i + 1, CALLS[side][i], CALLS_DO[side][i]])
		_calls.text = "\n".join(parts) if not parts.is_empty() else "Both your calls are spent.   [Q] End the hour"
	for i: int in _pips.size():
		_pips[i].visible = playing and _begun and battle.turn == side and i < battle.orders
