class_name HauntedChemistry
extends HauntedProp
## Ten reagents and a beaker. Any two do something. Three of them, named in the
## notebook, make the life machine's electrolyte. Q takes the beaker's contents
## away in a flask.

const TOP := 0.92
const BEAKER := Vector3(0, TOP + 0.14, 0.12)
const SHELF := Vector3(0, 1.2, -0.17)
const GAP := 0.17
const FULL := 5

var added: Array[String] = []
var found: Array = []
var burner := true

var _bottles: Array[Node3D] = []
var _names: Array[Label3D] = []
var _tally: Label3D
var _chosen := 0
var _station: PropStation
var _glass: Node3D
var _liquid: MeshInstance3D
var _paint: StandardMaterial3D
var _frost: MeshInstance3D
var _drops: Node3D
var _glow: OmniLight3D
var _flame: HauntedFlame
var _color := Color.BLACK
var _shine := 0.0
var _whirl := 0.0
var _busy := false


func _ready() -> void:
	remember()
	var reagents: Array = HauntedLab.data().reagents
	for i: int in reagents.size():
		_make_bottle(i, reagents[i])
	_make_beaker()
	_tally = words("", 0.03, Vector3(1.02, 1.47, -0.248), Color("e8d8a8"), "typed")
	_station = station("Mix something", "", Vector3(2.0, 0.75, 0.6), Vector3(0, TOP + 0.3, 0), Vector3(0, 1.52, 0.86), Vector3(0, 1.17, -0.1))
	_station.name = "Bench"
	_station.pressed.connect(_on_input)
	_station.began.connect(func() -> void: _choose(_chosen))
	_station.finished.connect(func() -> void: _choose(_chosen, true))
	handle("Turn the burner", Vector3(0.14, 0.12, 0.16), Vector3(0.32, TOP + 0.06, 0.3), func(_by: Player) -> void:
		burner = not burner
		sound("haunted_gas_on" if burner else "haunted_gas_off", BEAKER, -14.0)
		_show())
	_show()


func _make_bottle(i: int, about: Dictionary) -> void:
	var bottle := pivot(SHELF + Vector3((i - 4.5) * GAP, 0, 0))
	var color := Color(String(about.color))
	var round_one := i % 3 == 1
	var outline: Array[Vector2] = [Vector2(0, 0), Vector2(0.042, 0), Vector2(0.046, 0.01), Vector2(0.046, 0.085), Vector2(0.036, 0.105), Vector2(0.015, 0.12), Vector2(0.015, 0.145), Vector2(0.02, 0.15), Vector2(0.02, 0.156), Vector2(0, 0.156)]
	if round_one:
		outline = [Vector2(0, 0), Vector2(0.03, 0), Vector2(0.05, 0.022), Vector2(0.054, 0.048), Vector2(0.044, 0.08), Vector2(0.016, 0.1), Vector2(0.015, 0.145), Vector2(0.02, 0.15), Vector2(0.02, 0.156), Vector2(0, 0.156)]
	lathe(outline, Vector3.ZERO, "#c8d8d4 r0.05 a0.28", bottle)
	var glow := " g0.9" if about.id == "quicklight" else " g0.12"
	var wide := 0.048 if round_one else 0.041
	lathe([Vector2(0, 0.005), Vector2(wide * 0.75, 0.006), Vector2(wide, 0.03), Vector2(wide, 0.06), Vector2(wide * (0.8 if round_one else 1.0), 0.075), Vector2(0, 0.075)], Vector3.ZERO, "#%s r0.2%s" % [color.to_html(false), glow], bottle)
	lathe([Vector2(0, 0.15), Vector2(0.012, 0.15), Vector2(0.016, 0.172), Vector2(0.022, 0.184), Vector2(0.018, 0.2), Vector2(0, 0.204)], Vector3.ZERO, "#b8c8c4 r0.05 a0.5", bottle)
	for part_node: Node in bottle.get_children():
		(part_node as MeshInstance3D).visibility_range_end = 10.0
	var number := words(str((i + 1) % 10), 0.03, Vector3(0, 0.04, 0.055), Color("f4ecd4"), "serif_bold", bottle)
	number.outline_size = 14
	number.outline_modulate = Color("2a2018")
	var label := words(String(about.name), 0.026, SHELF + Vector3((i - 4.5) * GAP, -0.026 - 0.032 * (i % 2), 0.102), Color("2a1c10"), "script")
	_names.append(label)
	_bottles.append(bottle)


func _make_beaker() -> void:
	_flame = HauntedFlame.add_to(self, Vector3(0, TOP + 0.075, 0.12), 1.3)
	_flame.cold = true
	_glass = pivot(BEAKER)
	lathe([Vector2(0, 0), Vector2(0.064, 0), Vector2(0.07, 0.008), Vector2(0.07, 0.15), Vector2(0.077, 0.162)], Vector3.ZERO, "#d4e4e4 r0.03 a0.2", _glass)
	for i: int in 4:
		box(Vector3(0.02 if i % 2 == 0 else 0.03, 0.0015, 0.001), Vector3(0.012, 0.035 + i * 0.026, 0.0705), "#f0f4f0", _glass)
	_paint = StandardMaterial3D.new()
	_paint.roughness = 0.15
	_paint.emission_enabled = true
	_liquid = lathe([Vector2(0, 0), Vector2(0.062, 0), Vector2(0.066, 0.006), Vector2(0.066, 0.1), Vector2(0.05, 0.097), Vector2(0, 0.096)], Vector3(0, 0.004, 0), "#ffffff", _glass)
	_liquid.material_override = _paint
	_frost = lathe([Vector2(0.071, 0.0), Vector2(0.0725, 0.06), Vector2(0.071, 0.13), Vector2(0.0705, 0.13)], Vector3.ZERO, "#eaf6ff r0.9 a0.55", _glass)
	_drops = pivot(Vector3(0, 0.17, 0), _glass)
	for i: int in 7:
		var drop := ball(0.007 + 0.002 * (i % 3), Vector3(0.05 * sin(i * 2.4), 0.02 + i * 0.022, 0.05 * cos(i * 2.4)), "#ffffff", _drops)
		drop.material_override = _paint
	_glow = lamp(BEAKER + Vector3(0, 0.2, 0.08), Color.WHITE, 0.0, 2.2)


# --- Using it


func _on_input(event: InputEvent) -> void:
	var number := -1
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		var code := (event as InputEventKey).physical_keycode
		if code >= KEY_0 and code <= KEY_9:
			number = posmod(code - KEY_1, 10)
	if number >= 0:
		_choose(number)
		pour(number)
	elif event.is_action_pressed(&"left"):
		_choose(_chosen - 1)
	elif event.is_action_pressed(&"right"):
		_choose(_chosen + 1)
	elif event.is_action_pressed(&"fire"):
		pour(_chosen)
	elif event.is_action_pressed(&"forward"):
		stir()
	elif event.is_action_pressed(&"back"):
		empty()
	elif event.is_action_pressed(&"extra"):
		take(_station.player)


func _choose(which: int, none := false) -> void:
	_chosen = posmod(which, _bottles.size())
	for i: int in _bottles.size():
		var up := 0.025 if i == _chosen and not none else 0.0
		create_tween().tween_property(_bottles[i], ^"position:y", SHELF.y + up, 0.1)
		_names[i].modulate = Color("8a1c1c") if up > 0.0 else Color("2a1c10")
	var about: Dictionary = HauntedLab.data().reagents[_chosen]
	_station.say_hint("%s      [A] [D]  Choose      [E]  Add      [W]  Stir      [S]  Empty      [Q]  Take it in a flask" % String(about.name))


## Tips some of one bottle into the beaker.
func pour(which: int) -> void:
	if _busy:
		return
	if added.size() >= FULL:
		Captions.say(self, "The beaker is full. S empties it.")
		return
	_busy = true
	var bottle := _bottles[which]
	var home := SHELF + Vector3((which - 4.5) * GAP, 0, 0)
	var side := 1.0 if home.x < 0.0 else -1.0
	var tip := create_tween().set_trans(Tween.TRANS_SINE)
	tip.tween_property(bottle, ^"position", BEAKER + Vector3(-side * 0.12, 0.24, 0), 0.28)
	tip.parallel().tween_property(bottle, ^"rotation:z", -side * 1.9, 0.32)
	tip.tween_callback(func() -> void: sound("haunted_lab_drip_in", BEAKER, -10.0, randf_range(0.9, 1.1)))
	tip.tween_interval(0.25)
	tip.tween_callback(_add.bind(which))
	tip.tween_property(bottle, ^"rotation:z", 0.0, 0.25)
	tip.parallel().tween_property(bottle, ^"position", home, 0.28)
	tip.tween_callback(func() -> void: _busy = false)


func _add(which: int) -> void:
	var about: Dictionary = HauntedLab.data().reagents[which]
	added.append(String(about.id))
	_react(about)


## What the newest one does with what was in the beaker.
func _react(newest: Dictionary) -> void:
	var smell: String = newest.smell
	if is_electrolyte():
		_color = Color(String(HauntedLab.data().electrolyte_color))
		_shine = 1.0
		_show()
		_do("glow")
		_do("sing")
		_note("electrolyte")
		Captions.say(self, "The blue of a gas flame. It hums. Q takes it in a flask.")
		var machine := HauntedLab.machine(self)
		if machine != null and not machine.poured:
			machine.ghost.appear(4.0, 0.7)
			machine._say("mixed", 1.8)
		return
	var before := added.slice(0, -1)
	if before.is_empty():
		_color = Color(String(newest.color))
		_shine = 0.5 if newest.id == "quicklight" else 0.0
		_show()
		Captions.say(self, "%s. It smells of %s." % [newest.name, smell])
		return
	for i: int in range(before.size() - 1, -1, -1): # The last thing in, first.
		var made := reaction(before[i], String(newest.id))
		if not made.is_empty():
			_color = Color(String(made.color))
			_shine = 0.9 if made.does == "glow" else 0.0
			_show()
			_do(String(made.does))
			_note("+".join(PackedStringArray(made.of)))
			Captions.say(self, String(made.words))
			return
	_color = _color.lerp(Color(String(newest.color)), 0.45)
	_shine *= 0.5
	_show()
	Captions.say(self, "It sulks. It smells of %s, only more so." % smell if before.has(newest.id) else "It smells of %s now, and something else." % smell)


static func reaction(one: String, other: String) -> Dictionary:
	for made: Dictionary in HauntedLab.data().reactions:
		if one != other and one in made.of and other in made.of:
			return made
	return {}


func is_electrolyte() -> bool:
	var wanted: Array = HauntedLab.data().electrolyte
	for id: String in added:
		if not id in wanted:
			return false
	return wanted.all(func(id: Variant) -> bool: return String(id) in added)


func _note(what: String) -> void:
	if not what in found:
		found.append(what)
		fact("haunted_lab_mix")
	_count()


func _count() -> void:
	_tally.text = "RESULTS  %d OF %d" % [found.size(), (HauntedLab.data().reactions as Array).size() + 1]


func _do(what: String) -> void:
	var top := BEAKER + Vector3(0, 0.03 + 0.024 * added.size(), 0)
	_drops.visible = false
	match what:
		"fizz":
			sound("haunted_lab_fizz", BEAKER, -10.0)
			HauntedLab.puff(self, top, Color(_color.lightened(0.5), 0.9), 60, 0.022, 0.5, 0.9, 1.4, 0.05)
		"smoke":
			sound("haunted_lab_smoke", BEAKER, -12.0)
			HauntedLab.puff(self, top + Vector3(0, 0.08, 0), Color(_color.lerp(Color.GRAY, 0.4), 0.5), 40, 0.2, 0.4, -0.08, 3.2, 0.04)
		"pop":
			sound("haunted_lab_pop", BEAKER, -6.0)
			HauntedLab.puff(self, top + Vector3(0, 0.1, 0), Color(_color.lightened(0.3), 0.9), 50, 0.05, 1.5, 1.8, 1.0, 0.04)
			var hop := create_tween()
			hop.tween_property(_glass, ^"position:y", BEAKER.y + 0.05, 0.07)
			hop.tween_property(_glass, ^"position:y", BEAKER.y, 0.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			_flash(3.0)
		"glow":
			sound("haunted_lab_glow", BEAKER, -14.0)
			_flash(1.6)
		"freeze":
			sound("haunted_lab_freeze", BEAKER, -8.0)
			_frost.visible = true
			_frost.transparency = 1.0
			create_tween().tween_property(_frost, ^"transparency", 0.0, 1.2)
		"float":
			sound("haunted_lab_glass_note", BEAKER, -14.0, 1.4)
			_drops.visible = true
			_drops.position.y = 0.1
			create_tween().tween_property(_drops, ^"position:y", 0.2, 2.0).set_trans(Tween.TRANS_SINE)
		"swirl":
			sound("haunted_lab_drip_in", BEAKER, -10.0, 0.6)
			_whirl = 9.0
		"sing":
			for note: int in 3:
				get_tree().create_timer(note * 0.4).timeout.connect(func() -> void:
					sound("haunted_lab_glass_note", BEAKER, -12.0, [0.75, 1.0, 1.125][note]))


func _flash(energy: float) -> void:
	_glow.light_color = _color
	_glow.light_energy = energy
	create_tween().tween_property(_glow, ^"light_energy", 0.45 * _shine, 1.5)


func stir() -> void:
	if added.is_empty():
		Captions.say(self, "Nothing to stir but air.")
		return
	_whirl = 7.0
	for i: int in 3:
		get_tree().create_timer(i * 0.25).timeout.connect(func() -> void: sound("haunted_lab_glass_note", BEAKER, -18.0, 1.6 + 0.1 * i))


func empty() -> void:
	if added.is_empty():
		return
	added.clear()
	_shine = 0.0
	sound("haunted_lab_glug", BEAKER, -12.0, 1.2)
	_show()
	Captions.say(self, "Down the sink. Something under the floor says thank you.")


## Pours the beaker into a flask to carry.
func take(player: Player) -> void:
	if added.is_empty():
		Captions.say(self, "The beaker is empty.")
		return
	var right := is_electrolyte()
	var smells := PackedStringArray()
	for about: Dictionary in HauntedLab.data().reagents:
		if about.id in added:
			smells.append(String(about.smell))
	var flask := Held.new(HauntedLab.FLASK, "Flask of electrolyte" if right else "Flask of something", Vector3(0.11, 0.18, 0.11))
	flask.data = {"right": right, "color": _color}
	flask.verb = "Sniff"
	flask.on_use = func(by: Player) -> void: Captions.say(by, "It smells of %s." % " and ".join(smells))
	Blocks.add_mesh(flask, "Glass", HauntedShapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.055, 0), Vector2(0.056, 0.008), Vector2(0.018, 0.1), Vector2(0.018, 0.16), Vector2(0.024, 0.17)]), Blocks.material("#d4e4e4 r0.03 a0.25")), Vector3.ZERO)
	var inside := Blocks.add_mesh(flask, "Inside", HauntedShapes.lathe(PackedVector2Array([Vector2(0, 0.003), Vector2(0.051, 0.004), Vector2(0.032, 0.055), Vector2(0, 0.055)]), null), Vector3.ZERO)
	inside.material_override = _paint.duplicate() as Material
	added.clear()
	_shine = 0.0
	_show()
	sound("haunted_lab_glug", BEAKER, -10.0, 1.1)
	if _station.player != null:
		_station.leave()
	Hands.of(player).take(flask)
	if right:
		Captions.say(self, "Now the copper funnel, by the glass jars.")


# --- How it looks


func _show() -> void:
	_flame.lit = burner
	_liquid.visible = not added.is_empty()
	_liquid.scale.y = 0.25 * added.size()
	_paint.albedo_color = _color
	_paint.emission = _color
	_paint.emission_energy_multiplier = 0.05 + 0.75 * _shine
	_glow.light_color = _color
	_glow.light_energy = 0.45 * _shine
	_frost.visible = false
	_drops.visible = false
	_count()


func _process(delta: float) -> void:
	if _whirl <= 0.0 and not _drops.visible:
		return
	_whirl = maxf(_whirl - delta * 2.5, 0.0)
	var t := Time.get_ticks_msec() / 1000.0
	_liquid.rotation = Vector3(0.11 * minf(_whirl / 4.0, 1.0) * sin(t * 9.0), 0, 0.11 * minf(_whirl / 4.0, 1.0) * cos(t * 9.0))
	_drops.rotation.y += delta * 0.7


func capture() -> Variant:
	return {"found": found.duplicate(), "added": Array(added), "burner": burner}


func restore(state: Variant) -> void:
	var kept := state as Dictionary
	found = (kept.get("found", []) as Array).duplicate()
	burner = kept.get("burner", true)
	added.assign(kept.get("added", []))
	if not added.is_empty():
		for about: Dictionary in HauntedLab.data().reagents:
			if about.id == added[-1]:
				_color = Color(String(about.color))
	if is_electrolyte():
		_color = Color(String(HauntedLab.data().electrolyte_color))
		_shine = 1.0
	_show()
