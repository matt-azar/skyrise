extends Prop
## The gas range: six burners, two egg pans, a soup pot and a kettle. Heat and
## time do the cooking. Nothing here can go badly wrong.

const TOP := 0.945
const BURNERS: Array[Vector3] = [Vector3(-1.25, TOP, 0.3), Vector3(-0.65, TOP, 0.3), Vector3(-0.05, TOP, 0.3), Vector3(-1.25, TOP, -0.24), Vector3(-0.65, TOP, -0.24), Vector3(-0.05, TOP, -0.24)]
const SOUP := 2
const KETTLE := 4
const MOST_EGGS := 3
const BOILS_AFTER := 16.0

static var _flame: ArrayMesh

var lit: Array[bool] = [false, false, true, true, false, false]
## For each of the two pans, how done each egg in it is.
var pans: Array[Array] = [[], []]
var kettle: Held

var _flames: Array[MeshInstance3D] = []
var _knobs: Array[Node3D] = []
var _knob_handles: Array[Interactable] = []
var _pan_spots: Array[Node3D] = []
var _pan_handles: Array[Interactable] = []
var _drawn: Array[String] = ["", ""]
var _soup_heat := 1.0
var _soup_top: Node3D
var _bubbles: Array[MeshInstance3D] = []
var _soup_steam: CPUParticles3D
var _kettle_heat := 0.0
var _kettle_steam: CPUParticles3D
var _kettle_handle: Interactable
var _gas: AudioStreamPlayer3D
var _sizzle: AudioStreamPlayer3D
var _simmer: AudioStreamPlayer3D
var _whistle: AudioStreamPlayer3D
var _last := 0


func _ready() -> void:
	remember()
	for i: int in 6:
		_add_burner(i)
	for i: int in 2:
		_add_pan(i)
	_add_soup()
	kettle = make_kettle()
	_seat_kettle()
	_kettle_steam = HotelFood.steam(self, BURNERS[KETTLE] + Vector3(0.17, 0.2, 0), 0.02, 12, 0.35)
	_kettle_steam.emitting = false
	_kettle_handle = handle("Take the kettle", Vector3(0.26, 0.3, 0.24), BURNERS[KETTLE] + Vector3.UP * 0.15, _use_kettle)
	_gas = loop("loop_hotel_gas", Vector3(-0.6, 0.9, 0.2), -20.0, 9.0)
	_sizzle = loop("loop_sizzle", Vector3(-0.95, 1.0, 0.3), -16.0, 9.0)
	_simmer = loop("loop_hotel_simmer", BURNERS[SOUP] + Vector3.UP * 0.2, -14.0, 9.0)
	_whistle = loop("loop_hotel_kettle", BURNERS[KETTLE] + Vector3.UP * 0.2, -16.0, 16.0)
	Blocks.light_from_probes(self)
	HotelFood.rest_when_far(self)
	_show()


func capture() -> Variant:
	return {"lit": lit, "pans": pans, "soup": _soup_heat, "kettle": kettle.data if kettle != null else {}}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	for i: int in 6:
		lit[i] = bool(saved.lit[i])
	for i: int in 2:
		pans[i] = (saved.pans[i] as Array).duplicate()
	_soup_heat = float(saved.soup)
	if kettle != null and not (saved.kettle as Dictionary).is_empty():
		kettle.data = (saved.kettle as Dictionary).duplicate()
	_show()


# --- Burners


func _add_burner(i: int) -> void:
	var flame := part(_flame_mesh(), BURNERS[i] + Vector3.DOWN * 0.03)
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flames.append(flame)
	var column := i % 3
	var at := Vector3(BURNERS[column].x + (0.1 if i > 2 else -0.1), 0.8, 0.625)
	var knob := pivot(at)
	var dial := lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.03, 0.014), Vector2(0.024, 0.03), Vector2(0, 0.032)], Vector3.ZERO, "hotel_brass", knob)
	dial.rotation.x = PI / 2.0
	box(Vector3(0.01, 0.045, 0.012), Vector3(0, 0, 0.034), "#1c1a18 r0.4", knob)
	_knobs.append(knob)
	_knob_handles.append(handle("", Vector3(0.12, 0.13, 0.08), at + Vector3(0, 0, 0.015), func(_player: Player) -> void: turn_burner(i, not lit[i])))


static func _flame_mesh() -> ArrayMesh:
	if _flame != null:
		return _flame
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.0085
	cone.height = 0.036
	cone.radial_segments = 6
	cone.rings = 0
	for i: int in 16:
		var way := TAU * i / 16.0
		tool.append_from(Shapes.loose(cone), 0, Transform3D(Basis(Vector3.UP, -way) * Basis(Vector3.BACK, -0.5), Vector3(cos(way) * 0.062, 0.015, sin(way) * 0.062)))
	tool.set_material(Blocks.material("#3a72ff r1 g2.4 a0.6"))
	_flame = tool.commit()
	return _flame


func turn_burner(i: int, now: bool) -> void:
	lit[i] = now
	sound("click", BURNERS[i], -12.0)
	if now:
		sound("hotel_gas_on", BURNERS[i], -10.0)
	_show()


func _show() -> void:
	for i: int in 6:
		_flames[i].visible = lit[i]
		_knobs[i].rotation.z = -1.4 if lit[i] else 0.0
		_knob_handles[i].prompt = "%s the %s burner" % ["Turn off" if lit[i] else "Light", "back" if i > 2 else "front"]
	_play(_gas, true in lit)
	for i: int in 2:
		_draw_pan(i)


static func _play(speaker: AudioStreamPlayer3D, wanted: bool) -> void:
	if wanted != speaker.playing:
		if wanted:
			speaker.play()
		else:
			speaker.stop()


# --- Eggs


func _add_pan(i: int) -> void:
	var pan := pivot(BURNERS[i])
	pan.rotation.y = -0.25 + 0.4 * i
	lathe([Vector2(0, 0), Vector2(0.1, 0), Vector2(0.128, 0.04), Vector2(0.131, 0.043), Vector2(0.125, 0.043), Vector2(0.098, 0.005), Vector2(0, 0.004)], Vector3.ZERO, "#c4703f r0.32 m0.6", pan)
	cylinder(0.098, 0.002, Vector3(0, 0.005, 0), "#2a2320 r0.35 m0.6", pan)
	tube([Vector3(0, 0.032, 0.125), Vector3(0, 0.055, 0.17), Vector3(0, 0.07, 0.34)], 0.009, "#3a302a r0.5 m0.8", pan)
	var spot := pivot(Vector3(0, 0.006, 0), pan)
	_pan_spots.append(spot)
	_pan_handles.append(handle("", Vector3(0.29, 0.13, 0.29), BURNERS[i] + Vector3.UP * 0.055, func(player: Player) -> void: _use_pan(i, player)))


func _use_pan(i: int, player: Player) -> void:
	var hands := Hands.of(player)
	var eggs: Array = pans[i]
	var at := BURNERS[i]
	if Hands.has(self, "egg"):
		if eggs.size() >= MOST_EGGS:
			Captions.say(self, "Three is plenty for one pan.")
			return
		hands.discard()
		eggs.append(0.0)
		sound("crack", at, -8.0)
		if not lit[i]:
			Captions.say(self, "Now some heat under it.")
	elif Hands.has(self, "plate"):
		if eggs.is_empty():
			Captions.say(self, "The pan is empty. The eggs are in the bowl.")
			return
		var done := 0.0
		for egg: float in eggs:
			done += egg / eggs.size()
		var count := eggs.size()
		eggs.clear()
		HotelFood.swap(player, HotelFood.held_dish({"id": "eggs", "count": count, "done": done}))
		sound("hotel_china", at, -10.0)
		Captions.say(self, "Barely set. Somebody will like them that way." if done < 0.75 else "Crisp at the edges. Very crisp." if done > 1.45 else "Sunny side up.")
	elif eggs.is_empty():
		Captions.say(self, "Clean and buttered. Crack an egg into it.")
	else:
		Captions.say(self, "Fetch a plate for them.")
	_draw_pan(i)


func _draw_pan(i: int) -> void:
	var eggs: Array = pans[i]
	_pan_handles[i].prompt = "Egg pan" if eggs.is_empty() else "Eggs, nearly there" if float(eggs[0]) < 0.8 else "Eggs, ready" if float(eggs[0]) < 1.45 else "Eggs, very brown"
	if Hands.has(self, "egg"):
		_pan_handles[i].prompt = "Crack the egg in"
	elif Hands.has(self, "plate") and not eggs.is_empty():
		_pan_handles[i].prompt += ". Plate them"
	var looks := ""
	for egg: float in eggs:
		looks += "%.1f " % egg
	if looks == _drawn[i]:
		return
	_drawn[i] = looks
	for old: Node in _pan_spots[i].get_children():
		old.queue_free()
	for k: int in eggs.size():
		var way := TAU * k / eggs.size() + 0.5
		var egg := HotelFood.egg(_pan_spots[i], snappedf(eggs[k], 0.1))
		egg.position = Vector3(cos(way), 0, sin(way)) * (0.045 if eggs.size() > 1 else 0.0)
		egg.rotation.y = k * 2.0


# --- Soup


func _add_soup() -> void:
	var pot := pivot(BURNERS[SOUP])
	lathe([Vector2(0, 0), Vector2(0.145, 0), Vector2(0.15, 0.01), Vector2(0.15, 0.2), Vector2(0.156, 0.204), Vector2(0.156, 0.208), Vector2(0.144, 0.208), Vector2(0.143, 0.01), Vector2(0, 0.008)], Vector3.ZERO, "#c4703f r0.3 m0.6", pot)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.148, 0.165, -0.05), Vector3(side * 0.19, 0.17, -0.04), Vector3(side * 0.19, 0.17, 0.04), Vector3(side * 0.148, 0.165, 0.05)], 0.008, "hotel_brass", pot)
	_soup_top = pivot(Vector3(0, 0.165, 0), pot)
	cylinder(0.143, 0.004, Vector3.ZERO, "#a07c50 r0.22", _soup_top)
	for i: int in 9:
		var at := Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * (0.035 + 0.011 * i)
		var bit := part(Shapes.sphere(Vector3(0.03, 0.01, 0.02), Blocks.material("#6a4c30 r0.6"), 8), at + Vector3.UP * 0.003, _soup_top)
		bit.rotation.y = i * 1.3
	for i: int in 5:
		_bubbles.append(ball(0.011, Vector3(cos(i * 1.3), 0, sin(i * 1.3)) * (0.04 + 0.02 * i), "#b89468 r0.15", _soup_top))
	var ladle := pivot(Vector3(0.05, 0.02, -0.02), pot)
	ladle.rotation = Vector3(0.1, 0.3, -0.35)
	tube([Vector3.ZERO, Vector3(0, 0.36, 0), Vector3(0, 0.385, 0.012), Vector3(0, 0.375, 0.026)], 0.005, "chrome", ladle)
	_soup_steam = HotelFood.steam(self, BURNERS[SOUP] + Vector3.UP * 0.2, 0.07, 12, 0.22)
	handle("Soup", Vector3(0.34, 0.34, 0.32), BURNERS[SOUP] + Vector3.UP * 0.17, func(player: Player) -> void:
		if Hands.has(self, "bowl"):
			HotelFood.swap(player, HotelFood.held_dish({"id": "soup", "done": 1.0 if _soup_heat > 0.5 else 0.5}))
			sound("hotel_pour", BURNERS[SOUP], -10.0)
			Captions.say(self, "Mushroom, and plenty left." if _soup_heat > 0.5 else "It has gone lukewarm. The burner is off.")
			return
		var stir := create_tween()
		stir.tween_property(_soup_top, "rotation:y", _soup_top.rotation.y + 5.0, 2.2).set_trans(Tween.TRANS_SINE)
		stir.parallel().tween_property(ladle, "rotation:y", ladle.rotation.y + TAU, 2.0).set_trans(Tween.TRANS_SINE)
		sound("hotel_pour", BURNERS[SOUP], -18.0, 0.8)
		Captions.say(self, ["Mushroom. It has been on all day.", "The pot is as full as it was.", "Thick, slow and brown.", "Something sank. It was only a mushroom."].pick_random() + (" Bring a bowl." if randf() < 0.5 else "")))


# --- Kettle


static func make_kettle() -> Held:
	var made := HotelFood.held("kettle", "Kettle", Vector3(0.24, 0.24, 0.2), Vector3(0.16, -0.36, -0.52))
	made.data = {"water": 1.0, "heat": 0.0}
	HotelFood.turned(made, [0.0, 0.0, 0.092, 0.0, 0.1, 0.012, 0.1, 0.05, 0.085, 0.105, 0.05, 0.135, 0.046, 0.142, 0.0, 0.15], Vector3.ZERO, "#c4703f r0.28 m0.6", 32)
	HotelFood.ball(made, Vector3(0.024, 0.024, 0.024), Vector3(0, 0.16, 0), "#1c1a18 r0.4")
	HotelFood.bar(made, [Vector3(0.085, 0.06, 0), Vector3(0.12, 0.085, 0), Vector3(0.14, 0.13, 0), Vector3(0.165, 0.142, 0)], 0.011, "#c4703f r0.28 m0.6")
	HotelFood.bar(made, [Vector3(-0.075, 0.115, 0), Vector3(-0.07, 0.19, 0), Vector3(-0.03, 0.225, 0), Vector3(0.03, 0.225, 0), Vector3(0.07, 0.19, 0), Vector3(0.062, 0.12, 0)], 0.007, "#1c1a18 r0.4")
	return made


func _seat_kettle() -> void:
	add_child(kettle)
	kettle.transform = Transform3D(Basis(Vector3.UP, 0.0), BURNERS[KETTLE])
	Blocks.light_from_probes(kettle)


func _use_kettle(player: Player) -> void:
	var hands := Hands.of(player)
	if kettle != null:
		var taken := kettle
		kettle = null
		remove_child(taken)
		taken.data["heat"] = _kettle_heat
		taken.title = "Hot kettle" if _kettle_heat >= 1.0 else "Kettle"
		hands.take(taken)
		_kettle_heat = 0.0
	elif Hands.has(self, "kettle"):
		kettle = hands.give()
		_kettle_heat = float(kettle.data.heat)
		_seat_kettle()
	else:
		Captions.say(self, "The kettle goes here.")
		return
	sound("hotel_cloche", BURNERS[KETTLE], -16.0, 0.6)
	_whistle.stop()


# --- Time


func _process(delta: float) -> void:
	var now := Time.get_ticks_msec()
	if _last > 0 and now - _last > 600: # Catch up with what cooked while nobody was near.
		delta = minf((now - _last) / 1000.0, 90.0)
	_last = now
	var frying := false
	for i: int in 2:
		if lit[i]:
			for k: int in pans[i].size():
				var done: float = pans[i][k]
				pans[i][k] = minf(done + delta * (1.0 / 9.0 if done < 1.0 else 1.0 / 32.0), 2.0)
				frying = true
		_draw_pan(i)
	_play(_sizzle, frying)
	_play(_simmer, lit[SOUP])
	_soup_heat = clampf(_soup_heat + delta * (0.05 if lit[SOUP] else -0.008), 0.0, 1.0)
	_soup_steam.emitting = _soup_heat > 0.5
	var beat := now / 1000.0
	for i: int in _bubbles.size():
		var swell := fposmod(beat * (0.6 + 0.13 * i) + i * 0.37, 1.0) if lit[SOUP] else 0.0
		_bubbles[i].scale = Vector3.ONE * maxf(swell if swell < 0.9 else 0.01, 0.01)
	var boiling := false
	if kettle != null:
		if lit[KETTLE] and float(kettle.data.water) > 0.05:
			_kettle_heat = minf(_kettle_heat + delta / BOILS_AFTER, 1.0)
			boiling = _kettle_heat >= 1.0
		else:
			_kettle_heat = maxf(_kettle_heat - delta / 90.0, 0.0)
	_kettle_steam.emitting = boiling
	_play(_whistle, boiling)
	_kettle_handle.prompt = "Put the kettle back" if kettle == null else "Take the boiling kettle" if boiling else "Take the kettle"
	for i: int in 6:
		if lit[i]:
			_flames[i].scale.y = 1.0 + 0.16 * sin(beat * 17.0 + i * 2.0) + 0.08 * sin(beat * 41.0 + i)
