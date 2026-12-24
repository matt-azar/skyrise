extends Prop
## The cocktail bar. Guests stand on the +Z side. Whoever mixes stands behind it,
## facing the room: pour, ice, shake, strain, and it goes on Ivy's tab.

const TOP := 1.07 # The height of the counter.
const SHAKER := Vector3(0, TOP + 0.006, -0.14)
const GLASS_AT := Vector3(-0.36, TOP + 0.006, -0.16)
const ROW := 0.15 # Where the bottles stand, toward the guests.
const APART := 0.138
const MEASURE := 0.62 # Seconds to pour one.
const MOST := 8.0
const BELL := Vector3(1.55, TOP, 0.06)
const ORDERED := Vector3(1.32, TOP, 0.08)

var mix: Dictionary[int, float] = {}
var ice := 0
var shaken := false
## Drinks served, oldest first.
var tab: Array[String] = []

var _station: PropStation
var _bottles: Array[Node3D] = []
var _chosen := 0
var _glass := 0
var _pouring := 0.0 # Measures in this pour.
var _shaker: Node3D
var _lid: Node3D
var _glasses: Array[MeshInstance3D] = []
var _stream: MeshInstance3D
var _pour_sound: AudioStreamPlayer3D
var _shake_sound: AudioStreamPlayer3D
var _shaking := 0.0
var _straining := false
var _paper: Document
var _waiting := -1.0 # Seconds the bell's order has gone unwatched, or -1.
var _served: Node3D
var _lamp: OmniLight3D
var _shades: Array[MeshInstance3D] = []


func _ready() -> void:
	remember()
	for i: int in PenthouseDrinks.BOTTLES.size():
		_bottles.append(_make_bottle(i))
	_make_shaker()
	for glass: String in PenthouseDrinks.GLASSES:
		var shown := part(PenthouseDrinks.glass_mesh(glass), GLASS_AT)
		shown.hide()
		_glasses.append(shown)
	_glasses[0].show()
	_stream = part(Blocks.cylinder_mesh(Vector3(0.005, 1, 0.005), "#ffffff").duplicate() as Mesh, Vector3.ZERO)
	_stream.hide()
	_pour_sound = loop("loop_penthouse_pour", SHAKER, -12.0, 9.0)
	_shake_sound = loop("loop_penthouse_shaker", SHAKER + Vector3(0, 0.3, 0), -4.0, 14.0)
	_station = station("Mix a drink", "", Vector3(1.8, 0.34, 0.5), Vector3(0, TOP + 0.17, 0.0), Vector3(-0.02, TOP + 0.6, -0.86), Vector3(0, TOP + 0.1, 0.12))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		set_process(true)
		_describe())
	_station.finished.connect(_stop)
	_paper = PenthousePaper.add(self, "penthouse_games/tab", Vector3(-1.62, TOP + 0.012, 0.02), 0.12)
	_write_tab()
	handle("Ring the bell", Vector3(0.13, 0.12, 0.13), BELL + Vector3(0, 0.05, 0), _ring)
	_make_lamps()
	set_process(false)


func capture() -> Variant:
	return {"tab": tab, "lit": _lamp.visible}


func restore(state: Variant) -> void:
	tab.assign((state as Dictionary).tab)
	_light(bool(state.lit))
	_write_tab()


func _bottle_x(i: int) -> float:
	return (PenthouseDrinks.BOTTLES.size() / 2.0 - 0.5 - i) * APART # The first on the mixer's left.


func _make_bottle(i: int) -> Node3D:
	var about: Array = PenthouseDrinks.BOTTLES[i]
	var bottle := pivot(Vector3(_bottle_x(i), TOP + 0.001, ROW))
	bottle.rotation.y = PI + sin(i * 2.3) * 0.12 # Labels face the mixer.
	var glass := part(PenthouseDrinks.bottle_mesh(about[4], about[3]), Vector3.ZERO, bottle)
	var tall := glass.mesh.get_aabb().size.y
	if about[4] == "square":
		glass.rotation.y = PI / 4.0
	if about[4] == "siphon":
		cylinder(0.02, 0.05, Vector3(0, tall + 0.02, 0), "pent_brass", bottle)
		tube([Vector3(0, tall + 0.035, 0), Vector3(0, tall + 0.04, 0.05), Vector3(0, tall + 0.01, 0.062)], 0.006, "pent_brass", bottle)
	elif about[4] == "jar":
		lathe([Vector2(0.023, tall), Vector2(0.023, tall + 0.008), Vector2(0.009, tall + 0.014), Vector2(0.007, tall + 0.04), Vector2(0, tall + 0.04)], Vector3.ZERO, "pent_brass", bottle)
	else: # A pourer in the neck.
		lathe([Vector2(0.012, tall), Vector2(0.013, tall + 0.012), Vector2(0.005, tall + 0.018), Vector2(0.004, tall + 0.05), Vector2(0, tall + 0.05)], Vector3.ZERO, "pent_brass", bottle)
	var wide := glass.mesh.get_aabb().size.x / 2.0
	var front := {"square": 0.0375, "tall": 0.037, "round": 0.05, "bell": 0.0385, "jar": 0.036, "small": 0.023, "siphon": 0.044}[about[4]] as float
	var size := Vector2(minf(wide * 1.45, 0.058), 0.06 if tall > 0.2 else 0.042)
	var height := 0.045 if about[4] == "small" else 0.085
	if about[4] == "bell":
		front = 0.042
	var label := box(Vector3(size.x, size.y, 0.002), Vector3(0, height, front + 0.0005), "#e6dcc0 r0.8", bottle)
	box(Vector3(size.x - 0.006, 0.0014, 0.001), Vector3(0, size.y / 2.0 - 0.005, 0.0012), "pent_brass", label)
	box(Vector3(size.x - 0.006, 0.0014, 0.001), Vector3(0, -size.y / 2.0 + 0.005, 0.0012), "pent_brass", label)
	var text := words(about[1], 0.0105 if (about[1] as String).length() < 9 else 0.0085, Vector3(0, 0, 0.0016), Color("2a1c12"), "deco", label)
	text.visibility_range_end = 7.0
	return bottle


func _make_shaker() -> void:
	_shaker = pivot(SHAKER)
	lathe([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.036, 0.003), Vector2(0.044, 0.15), Vector2(0.0455, 0.152), Vector2(0.0425, 0.152), Vector2(0.034, 0.006), Vector2(0, 0.006)], Vector3.ZERO, "chrome", _shaker)
	for ring: float in [0.12, 0.126]:
		lathe([Vector2(0.0427, ring), Vector2(0.0438, ring + 0.0015), Vector2(0.0432, ring + 0.003)], Vector3.ZERO, "pent_brass", _shaker)
	_lid = pivot(Vector3(0.17, 0, 0.03), _shaker)
	lathe([Vector2(0.045, 0), Vector2(0.044, 0.014), Vector2(0.036, 0.04), Vector2(0.021, 0.055), Vector2(0.021, 0.082), Vector2(0.015, 0.09), Vector2(0, 0.092)], Vector3.ZERO, "chrome", _lid)
	lathe([Vector2(0.0215, 0.06), Vector2(0.0222, 0.062), Vector2(0.0215, 0.064)], Vector3.ZERO, "pent_brass", _lid)


func _make_lamps() -> void:
	for x: float in [-2.25, 2.25]:
		var shade := lathe([Vector2(0.075, 0.27), Vector2(0.11, 0.42), Vector2(0.1, 0.43)], Vector3(x, TOP, 0.0), "lamp_glow")
		_shades.append(shade)
		handle("Switch the bar lamps", Vector3(0.24, 0.48, 0.24), Vector3(x, TOP + 0.24, 0), func(_player: Player) -> void:
			sound("click", Vector3(x, TOP + 0.3, 0), -10.0)
			_light(not _lamp.visible))
	_lamp = lamp(Vector3(0, TOP + 0.85, -0.25), Color("ffc07a"), 1.1, 5.5)


func _light(now: bool) -> void:
	_lamp.visible = now
	for shade: MeshInstance3D in _shades:
		shade.material_override = null if now else Blocks.material("pent_cream")


func _describe() -> void:
	var parts := PackedStringArray()
	for bottle: int in mix:
		parts.append("%s %s" % [PenthouseDrinks.BOTTLES[bottle][0], _measures(mix[bottle])])
	if ice > 0:
		parts.append("ice")
	_station.say_hint("%s\n[A] [D]  %s   hold [Space]  Pour   [Q]  Ice   [R]  Shake   [W] [S]  %s   [F]  Strain and take   [Esc]  Leave" % [
			"In the shaker: " + (", ".join(parts) if not parts.is_empty() else "nothing yet"),
			PenthouseDrinks.BOTTLES[_chosen][0], PenthouseDrinks.GLASSES[_glass].capitalize()])


static func _measures(amount: float) -> String:
	var halves := roundi(amount * 2.0)
	return (str(halves / 2) if halves > 1 else "") + ("\u00bd" if halves % 2 == 1 else "")


func _on_pressed(event: InputEvent) -> void:
	if _shaking > 0.0 or _straining:
		return
	var key := (event as InputEventKey).physical_keycode if event is InputEventKey and event.is_pressed() and not event.is_echo() else KEY_NONE
	var step := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
	var other := int(event.is_action_pressed(&"back")) - int(event.is_action_pressed(&"forward"))
	if step != 0 and _pouring <= 0.0:
		_chosen = posmod(_chosen + step, _bottles.size())
	elif other != 0:
		_glasses[_glass].hide()
		_glass = posmod(_glass + other, _glasses.size())
		_glasses[_glass].show()
		sound("penthouse_glass", GLASS_AT, -16.0)
	elif event.is_action_pressed(&"extra"):
		if ice < 6:
			ice += 2
			shaken = false
			sound("ice_drop", SHAKER, -8.0, 0.8)
	elif key == KEY_R:
		_shake()
	elif key == KEY_F or (InputMap.has_action(Hands.USE) and event.is_action_pressed(Hands.USE)):
		_strain()
	else:
		return
	_describe()


func _shake() -> void:
	if mix.is_empty() and ice == 0:
		Captions.say(self, "There is nothing in it.")
		return
	_shaking = 1.7
	_lid.position = Vector3(0, 0.146, 0)
	_shake_sound.play()


func _strain() -> void:
	if mix.is_empty() and ice == 0:
		Captions.say(self, "There is nothing in it.")
		return
	_straining = true
	_lid.position = Vector3(0, 0.146, 0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_shaker, "position", GLASS_AT + Vector3(0.14, 0.24, 0), 0.35)
	tween.parallel().tween_property(_shaker, "rotation:z", 1.9, 0.35)
	tween.tween_callback(func() -> void: _pour_sound.play())
	tween.tween_interval(0.9)
	tween.tween_callback(func() -> void:
		_pour_sound.stop()
		_serve())


func _serve() -> void:
	var player := _station.player
	var drink := PenthouseDrinks.serve(mix, PenthouseDrinks.GLASSES[_glass], ice, shaken)
	var title := drink.title
	_empty()
	if player == null:
		drink.free()
		return
	_station.leave()
	Hands.of(player).take(drink)
	_add_to_tab(title)
	Captions.say(self, "%s. On the tab, under I." % title)
	fact("penthouse.drink")


func _empty() -> void:
	mix.clear()
	ice = 0
	shaken = false
	_straining = false
	_shaker.position = SHAKER
	_shaker.rotation = Vector3.ZERO
	_lid.position = Vector3(0.17, 0, 0.03)


func _stop() -> void:
	_pour_sound.stop()
	_shake_sound.stop()
	_stream.hide()
	if _shaking > 0.0:
		_shaking = 0.0
		_shaker.position = SHAKER
		_shaker.rotation = Vector3.ZERO
	_finish_pour()


func _process(delta: float) -> void:
	_wait_for_order(delta)
	if not _station.in_use():
		if _waiting < 0.0 and not _straining:
			_settle_bottles(1.0)
			set_process(false)
		return
	if _shaking > 0.0:
		_shaking -= delta
		var wave := sin(_shaking * 34.0)
		_shaker.position = SHAKER + Vector3(0.02 * wave, 0.3 + 0.05 * wave, -0.06)
		_shaker.rotation = Vector3(0.5 + 0.25 * wave, 0, 0.8)
		if _shaking <= 0.0:
			_shake_sound.stop()
			shaken = true
			_shaker.position = SHAKER
			_shaker.rotation = Vector3.ZERO
			sound("penthouse_glass", SHAKER, -18.0, 0.6)
			_describe()
	_pour(delta)
	_settle_bottles(1.0 - exp(-14.0 * delta))


func _pour(delta: float) -> void:
	var total := PenthouseDrinks.total_of(mix)
	var pouring := _station.is_held() and _shaking <= 0.0 and not _straining and total < MOST
	var bottle := _bottles[_chosen]
	var ready_to := pouring and bottle.rotation.z < -1.7
	if pouring:
		shaken = false
		_lid.position = Vector3(0.17, 0, 0.03)
	if ready_to:
		_pouring += delta / MEASURE
		mix[_chosen] = mix.get(_chosen, 0.0) + delta / MEASURE
		_pour_sound.pitch_scale = 0.9 + total * 0.05
		if fmod(_pouring, 0.5) < delta / MEASURE:
			_describe()
	elif not pouring:
		_finish_pour()
	if ready_to != _pour_sound.playing and not _straining:
		_pour_sound.playing = ready_to
	_stream.visible = ready_to
	if ready_to:
		var from := SHAKER.y + 0.235
		var to := SHAKER.y + 0.02
		_stream.position = Vector3(SHAKER.x, (from + to) / 2.0, SHAKER.z)
		_stream.scale = Vector3(1, from - to, 1)
		(_stream.mesh as CylinderMesh).material = Blocks.paint("#%s r0.1 a0.8" % PenthouseDrinks.BOTTLES[_chosen][2])


## Measures come out in halves, as from a jigger, so recipes can be exact.
func _finish_pour() -> void:
	if _pouring <= 0.0:
		return
	_pouring = 0.0
	for bottle: int in mix:
		mix[bottle] = maxf(roundf(mix[bottle] * 2.0) / 2.0, 0.5)
	_describe()


func _settle_bottles(part_way: float) -> void:
	var pouring := _station.is_held() and _shaking <= 0.0 and not _straining
	for i: int in _bottles.size():
		var bottle := _bottles[i]
		var goal := Vector3(_bottle_x(i), TOP + 0.001, ROW)
		var lean := 0.0
		if i == _chosen and _station.in_use():
			goal.y += 0.03
			goal.z -= 0.035
			if pouring:
				var tall := (bottle.get_child(0) as MeshInstance3D).mesh.get_aabb().size.y + 0.05
				goal = SHAKER + Vector3(tall * sin(2.0), 0.24 - tall * cos(2.0), 0)
				lean = -2.0
		bottle.position = bottle.position.lerp(goal, part_way)
		bottle.rotation.z = lerpf(bottle.rotation.z, lean, part_way)


func _add_to_tab(title: String) -> void:
	tab.append(title)
	if tab.size() > 40:
		tab.pop_front()
	_write_tab()


func _write_tab() -> void:
	var lines: Array[String] = ["Fog Over the Park", "Fog Over the Park", "The Nine-Forty"]
	lines.append_array(tab)
	var pages := []
	for start: int in range(0, lines.size(), 9):
		var rows := [["", "", ""]]
		for i: int in range(start, mini(start + 9, lines.size())):
			rows.append([str(i + 1) + ".", lines[i], "I."])
		var page := [{"title": "House Tab", "center": true}, {"line": true}, {"columns": rows}, {"gap": 8}]
		if start == 0:
			page.insert(1, {"small": "All drinks to be put under I. until further notice.   A.V.", "center": true})
		pages.append(page)
	(pages[-1] as Array).append({"hand": "Nothing owing." if tab.size() < 6 else "Still nothing owing. Somebody is thirsty."})
	PenthousePaper.write(_paper, pages, pages.size() - 1)


## Ring for service and there is none, until you stop watching the bar.
func _ring(_player: Player) -> void:
	sound("order_bell", BELL + Vector3(0, 0.05, 0), -7.0, 1.12)
	if _waiting < 0.0 and not is_instance_valid(_served):
		_waiting = 0.0
		set_process(true)


func _wait_for_order(delta: float) -> void:
	if _waiting < 0.0:
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var way := to_global(ORDERED) - player.camera.global_position
	var watched := (-player.camera.global_basis.z).angle_to(way) < 1.0
	_waiting = 0.0 if watched else _waiting + delta
	if _waiting < 2.5:
		return
	_waiting = -1.0
	var recipe: Array = PenthouseDrinks.RECIPES[0]
	var drink := PenthouseDrinks.serve(recipe[1], recipe[2], 2, true)
	_served = pivot(ORDERED)
	box(Vector3(0.12, 0.002, 0.12), Vector3(0, 0.001, 0), "pent_cream", _served)
	drink.position.y = 0.002
	_served.add_child(drink)
	Blocks.light_from_probes(_served)
	sound("penthouse_glass", ORDERED, -13.0)
	var served := _served
	handle("Take the drink", Vector3(0.12, 0.17, 0.12), Vector3(0, 0.08, 0), func(by: Player) -> void:
		served.queue_free()
		Hands.of(by).take(drink)
		_add_to_tab(drink.title), _served)
