class_name HauntedRange
extends HauntedFitted
## The kitchen range: a fire to light, a pot of soup that is never empty, a
## kettle, and ten jars on the shelf beside it that all want to go in.

const POT := Vector3(-0.62, 0.888, 0.5)
const KETTLE := Vector3(0.0, 0.888, 0.5)
const TUREEN := Vector3(0.56, 0.886, 0.52)
const SHELF := Vector3(1.95, 1.4, 0.075) # The seasoning shelf is a prop of its own.
const BOILS := 7.0
const GREW := "haunted_iron"

var lit := false

var _flames: Array[HauntedFlame] = []
var _glow: OmniLight3D
var _fire_handle: Interactable
var _pot: Node3D
var _ladle: Node3D
var _soup: MeshInstance3D
var _paint := StandardMaterial3D.new()
var _steams: Array[CPUParticles3D] = []
var _bubbles: Array[MeshInstance3D] = []
var _simmer: AudioStreamPlayer3D
var _whistle: AudioStreamPlayer3D
var _fire: AudioStreamPlayer3D
var _tureen: Node3D
var _tureen_handle: Interactable
var _kettle: Node3D
var _heat := 0.0
var _blue_for := 0.0
var _jars: Array[Node3D] = []
var _busy := false
var _voice: Voice
var _asked := false


func _ready() -> void:
	remember()
	# Doors: an oven on each side and the fire in the middle.
	add_door(Vector2(0.6, 0.5), Vector3(-0.62, 0.46, 0.67), -1.0, "left oven", "#17171a r0.4 m0.6")
	add_door(Vector2(0.6, 0.5), Vector3(0.62, 0.46, 0.67), 1.0, "right oven", "#17171a r0.4 m0.6")
	words("THE FAITHFUL No. 13", 0.035, Vector3(0, 0.79, 0.68), Color("a08048"), "serif_bold")
	_add_ovens()
	for i: int in 6:
		_flames.append(HauntedFlame.add_to(self, Vector3(-0.2 + 0.08 * i, 0.4, 0.36 + 0.05 * (i % 2)), 4.0 + i % 3, 0.0))
	for i: int in 9:
		var coal := rounded(Vector3(0.09, 0.07, 0.09), 0.02, Vector3(-0.22 + 0.055 * i, 0.38, 0.38 + 0.05 * (i % 3 - 1)), "#0c0b0b r0.6")
		coal.rotation = Vector3(i, i * 2, 0)
	for i: int in 7: # Bars across the fire.
		HotelFood.bar(self, [Vector3(-0.26 + 0.087 * i, 0.32, 0.64), Vector3(-0.26 + 0.087 * i, 0.72, 0.64)], 0.008, GREW)
	_glow = lamp(Vector3(0, 0.6, 0.85), Color(1.0, 0.5, 0.2), 0.9, 4.6)
	_fire_handle = handle("", Vector3(0.56, 0.5, 0.1), Vector3(0, 0.5, 0.68), func(_by: Player) -> void: set_lit(not lit, true))
	_fire = loop("loop_hotel_hearth", Vector3(0, 0.5, 0.5), -14.0, 9.0)
	_add_pot()
	_add_kettle()
	_tureen = pivot(TUREEN)
	HauntedSupper.tureen(_tureen)
	_tureen_handle = handle("", Vector3(0.36, 0.3, 0.32), TUREEN + Vector3(0, 0.15, 0), _use_tureen)
	_add_jars()
	_voice = Voice.add_to(self, Vector3(0.6, 1.5, 1.6))
	set_lit(false)
	HauntedSupper.when_restored(self, _refresh)
	HauntedSupper.hear(self, func(_what: StringName, _about: Dictionary) -> void: _refresh())


func capture() -> Variant:
	return {"lit": lit, "doors": super()}


func restore(state: Variant) -> void:
	super((state as Dictionary).doors)
	set_lit(bool(state.lit))


func set_lit(now: bool, heard := false) -> void:
	lit = now
	for flame: HauntedFlame in _flames:
		flame.lit = now
	_glow.visible = now
	_fire_handle.prompt = "Bank the fire" if now else "Light the range"
	for steam: CPUParticles3D in _steams:
		steam.emitting = now
	if now:
		_fire.play()
		_simmer.play()
	else:
		_fire.stop()
		_simmer.stop()
	if heard:
		sound("hotel_match" if now else "museum_iron", Vector3(0, 0.5, 0.6), -10.0)


func _process(delta: float) -> void:
	var house := HauntedHouse.of(self)
	if house != null and house.distance(global_position) > 14.0:
		return
	_heat = clampf(_heat + (delta / BOILS if lit else -delta / 20.0), 0.0, 1.0)
	_steams[1].emitting = _heat >= 1.0
	if (_heat >= 1.0) != _whistle.playing:
		if _heat >= 1.0:
			_whistle.play()
		else:
			_whistle.stop()
	var beat := Time.get_ticks_msec() / 1000.0
	for i: int in _bubbles.size():
		var swell := fposmod(beat * (0.6 + 0.13 * i) + i * 0.37, 1.0) if lit else 0.0
		_bubbles[i].scale = Vector3.ONE * maxf(swell if swell < 0.9 else 0.01, 0.01)
	if lit:
		_glow.light_energy = 0.9 + 0.08 * sin(beat * 8.3) + 0.06 * sin(beat * 3.1)
	if _blue_for > 0.0:
		_blue_for -= delta
		if _blue_for <= 0.0:
			_set_blue(false)


# --- Ovens


func _add_ovens() -> void:
	var tray := pivot(Vector3(-0.62, 0.32, 0.36))
	box(Vector3(0.5, 0.012, 0.4), Vector3.ZERO, "#2a2a2c r0.5 m0.6", tray)
	for i: int in 6:
		var bun := Vector3(-0.15 + 0.15 * (i % 3), 0.03, -0.09 + 0.18 * (i / 3))
		HotelFood.ball(tray, Vector3(0.11, 0.075, 0.1), bun, "#8a5a28 r0.7")
		for side: float in [-1.0, 1.0]:
			HotelFood.box(tray, Vector3(0.006, 0.004, 0.09), bun + Vector3(0, 0.036, 0), "#e8dcc0 r0.8").rotation.y = side * 0.78
	handle("Take a bun", Vector3(0.44, 0.12, 0.34), Vector3(0, 0.05, 0), func(player: Player) -> void:
		var bun := HauntedSupper.morsel("bun", "Hot cross bun", ["Warm. The oven was cold.", "Currants. Mostly currants.", "Gone. There are still six on the tray."])
		HotelFood.ball(bun, Vector3(0.11, 0.075, 0.1), Vector3(0, 0.035, 0), "#8a5a28 r0.7")
		for side: float in [-1.0, 1.0]:
			HotelFood.box(bun, Vector3(0.007, 0.004, 0.09), Vector3(0, 0.072, 0), "#e8dcc0 r0.8").rotation.y = side * 0.78
		Hands.of(player).take(bun), tray)
	var shoes := pivot(Vector3(0.62, 0.32, 0.36)) # In the other, a small pair of shoes, drying.
	box(Vector3(0.5, 0.012, 0.4), Vector3.ZERO, "#2a2a2c r0.5 m0.6", shoes)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.055, 0.05, 0.13), 0.022, Vector3(side * 0.045, 0.03, 0), "#14100e r0.25", shoes)
		rounded(Vector3(0.05, 0.075, 0.055), 0.02, Vector3(side * 0.045, 0.055, -0.035), "#14100e r0.25", shoes)
	handle("Look at the shoes", Vector3(0.3, 0.16, 0.26), Vector3(0, 0.06, 0), func(_by: Player) -> void:
		Captions.say(self, "A small pair of shoes, put in to dry in 1897. Nearly done."), shoes)


# --- Soup


func _add_pot() -> void:
	_pot = pivot(POT)
	lathe([Vector2(0, 0), Vector2(0.17, 0), Vector2(0.185, 0.02), Vector2(0.185, 0.23), Vector2(0.194, 0.236), Vector2(0.194, 0.242), Vector2(0.177, 0.242), Vector2(0.176, 0.02), Vector2(0, 0.012)], Vector3.ZERO, "#8c4a2a r0.35 m0.75", _pot)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.182, 0.18, -0.06), Vector3(side * 0.23, 0.19, -0.045), Vector3(side * 0.23, 0.19, 0.045), Vector3(side * 0.182, 0.18, 0.06)], 0.009, "haunted_brass", _pot)
	_paint.roughness = 0.18
	_soup = cylinder(0.177, 0.004, Vector3(0, 0.195, 0), "#96642e", _pot)
	_soup.material_override = _paint
	for i: int in 9:
		var bit := HotelFood.ball(_soup, Vector3(0.03, 0.012, 0.024), Vector3(cos(i * 2.4), 0.05, sin(i * 2.4)) * Vector3(0.04 + 0.013 * i, 0.06, 0.04 + 0.013 * i), ["#c07030 r0.5", "#d8cca0 r0.5", "#5a6a30 r0.6"][i % 3], 8)
		bit.rotation.y = i
	for i: int in 6:
		_bubbles.append(HotelFood.ball(_soup, Vector3.ONE * 0.026, Vector3(cos(i * 1.3), 0, sin(i * 1.3)) * (0.04 + 0.02 * i), "#b8905c r0.15 a0.8", 8))
	_ladle = pivot(Vector3(0.02, 0.03, 0.0), _pot)
	_ladle.rotation = Vector3(0.15, 0.3, -0.4)
	HotelFood.bar(_ladle, [Vector3.ZERO, Vector3(0, 0.36, 0), Vector3(0, 0.385, 0.012), Vector3(0, 0.375, 0.026)], 0.006, "haunted_silver")
	_steams.append(HotelFood.steam(self, POT + Vector3.UP * 0.24, 0.08, 14, 0.24))
	_simmer = loop("loop_hotel_simmer", POT + Vector3.UP * 0.2, -14.0, 9.0)
	handle("Taste the soup", Vector3(0.42, 0.34, 0.4), POT + Vector3.UP * 0.17, func(_by: Player) -> void: taste())


func taste() -> void:
	var stir := create_tween()
	stir.tween_property(_soup, ^"rotation:y", _soup.rotation.y + 5.0, 2.2).set_trans(Tween.TRANS_SINE)
	stir.parallel().tween_property(_ladle, ^"rotation:y", _ladle.rotation.y + TAU, 2.0).set_trans(Tween.TRANS_SINE)
	sound("slurp", POT + Vector3.UP * 0.3, -10.0)
	Captions.say(self, HauntedSupper.taste(self) if lit else "Cold. It needs a fire under it.")


func _use_tureen(player: Player) -> void:
	if HauntedSupper.is_laid(self, HauntedSupper.TUREEN):
		Captions.say(self, "The tureen is on the table already.")
		return
	if Hands.has(self, HauntedSupper.TUREEN):
		Hands.of(player).discard()
		_refresh()
		return
	if not lit:
		Captions.say(self, "The soup is cold. Light the range first.")
		return
	sound("hotel_pour", POT + Vector3.UP * 0.2, -8.0, 0.8)
	Hands.of(player).take(HauntedSupper.held(HauntedSupper.TUREEN))
	_tureen.hide()
	Captions.say(self, "Soup for thirteen, and the pot is no emptier. Take it through to the table.")


func _refresh() -> void:
	_paint.albedo_color = HauntedSupper.soup_color(self)
	var gone := HauntedSupper.is_laid(self, HauntedSupper.TUREEN)
	_tureen.visible = not gone and not Hands.has(self, HauntedSupper.TUREEN)
	_tureen_handle.prompt = "Where the tureen was" if gone else "Fill the tureen, and take it"


# --- Kettle


func _add_kettle() -> void:
	_kettle = pivot(KETTLE)
	HotelFood.turned(_kettle, [0.0, 0.0, 0.1, 0.0, 0.11, 0.012, 0.11, 0.055, 0.09, 0.115, 0.05, 0.145, 0.046, 0.152, 0.0, 0.16], Vector3.ZERO, "#8c4a2a r0.3 m0.75", 30)
	HotelFood.ball(_kettle, Vector3.ONE * 0.025, Vector3(0, 0.17, 0), "#1c1a18 r0.4")
	HotelFood.bar(_kettle, [Vector3(0.09, 0.06, 0), Vector3(0.13, 0.09, 0), Vector3(0.15, 0.14, 0), Vector3(0.175, 0.152, 0)], 0.012, "#8c4a2a r0.3 m0.75")
	HotelFood.bar(_kettle, [Vector3(-0.08, 0.12, 0), Vector3(-0.075, 0.2, 0), Vector3(-0.03, 0.235, 0), Vector3(0.03, 0.235, 0), Vector3(0.075, 0.2, 0), Vector3(0.066, 0.13, 0)], 0.008, "#1c1a18 r0.4")
	_kettle.rotation.y = 0.5
	_steams.append(HotelFood.steam(self, KETTLE + Vector3(0.15, 0.2, -0.08), 0.02, 14, 0.3))
	_whistle = loop("loop_hotel_kettle", KETTLE + Vector3.UP * 0.2, -20.0, 12.0)
	handle("Make a cup of tea", Vector3(0.3, 0.28, 0.28), KETTLE + Vector3.UP * 0.14, func(player: Player) -> void:
		if _heat < 1.0:
			Captions.say(self, "Not yet. It screams when it is ready." if lit else "Cold. Light the range first.")
			return
		_heat = 0.2
		sound("hotel_pour", KETTLE + Vector3.UP * 0.2, -10.0, 1.2)
		var fortune: String = (HauntedSupper.data().tea as Array).pick_random()
		Hands.of(player).take(HauntedSupper.drink("tea", "Cup of tea", "#3a1a0c r0.1", ["Black, and strong enough to stand up.", "It tastes of condolences.", fortune], fortune))
		if not _asked and not HauntedSupper.is_served(self):
			_asked = true
			create_tween().tween_callback(_voice.speak.bind("haunted_table/tansy_kettle")).set_delay(2.0))


# --- Seasonings


func _add_jars() -> void:
	var listed: Array = HauntedSupper.data().seasonings
	for i: int in listed.size():
		var seasoning: Dictionary = listed[i]
		var home := SHELF + Vector3(-0.4 + 0.2 * (i % 5), 0.02 if i < 5 else 0.26, 0.0)
		var jar := pivot(home)
		HotelFood.turned(jar, [0.0, 0.0, 0.034, 0.0, 0.036, 0.006, 0.036, 0.09, 0.026, 0.104, 0.026, 0.115, 0.0, 0.115], Vector3.ZERO, "#c8d4d0 r0.08 a0.3", 14)
		HotelFood.turned(jar, [0.0, 0.004, 0.032, 0.004, 0.032, 0.075, 0.0, 0.078], Vector3.ZERO, String(seasoning.color) + " r0.9", 14)
		HotelFood.turned(jar, [0.0, 0.115, 0.03, 0.115, 0.03, 0.13, 0.0, 0.133], Vector3.ZERO, "#7a5c3c r0.9", 12)
		HotelFood.box(jar, Vector3(0.07, 0.036, 0.001), Vector3(0, 0.06, 0.0365), "#d8ceb0 r1")
		var label := words(String(seasoning.label).replace(" ", "\n"), 0.0125 if String(seasoning.label).length() < 8 else 0.011, Vector3(0, 0.06, 0.0378), Color("2a1a14"), "serif_bold", jar)
		label.visibility_range_end = 5.0
		handle("Add " + String(seasoning.label).to_lower(), Vector3(0.1, 0.16, 0.12), home + Vector3(0, 0.07, 0.02), func(_by: Player) -> void: season(i))
		_jars.append(jar)


func season(i: int) -> void:
	if _busy:
		return
	_busy = true
	var seasoning: Dictionary = HauntedSupper.data().seasonings[i]
	var jar := _jars[i]
	var home := jar.position
	sound("aquarium_jar_twist", home, -14.0)
	var over := POT + Vector3(0.14, 0.5, 0.05)
	var trip := create_tween() # Nobody carries it.
	trip.tween_property(jar, ^"position", home + Vector3(0, 0.12, 0.35), 0.4).set_trans(Tween.TRANS_SINE)
	trip.tween_property(jar, ^"position", over, 0.9).set_trans(Tween.TRANS_SINE)
	trip.tween_property(jar, ^"rotation:z", 2.3, 0.3)
	for k: int in 3:
		trip.tween_callback(sound.bind("greenhouse_sow", over, -12.0))
		trip.tween_property(jar, ^"position:y", over.y + 0.05, 0.1)
		trip.tween_property(jar, ^"position:y", over.y, 0.1)
	trip.tween_callback(func() -> void:
		var added := HauntedSupper.seasoned(self)
		added[seasoning.id] = int(added.get(seasoning.id, 0)) + 1
		_refresh()
		Captions.say(self, seasoning.says)
		_effect(String(seasoning.get("effect", ""))))
	trip.tween_property(jar, ^"rotation:z", 0.0, 0.3)
	trip.tween_property(jar, ^"position", home + Vector3(0, 0.12, 0.35), 0.8).set_trans(Tween.TRANS_SINE)
	trip.tween_property(jar, ^"position", home, 0.4).set_trans(Tween.TRANS_SINE)
	trip.tween_callback(func() -> void: _busy = false)


func _effect(what: String) -> void:
	var house := HauntedHouse.of(self)
	match what:
		"blue":
			_set_blue(true)
			_blue_for = 20.0
		"thunder":
			sound("foley_thunder", POT + Vector3.UP, -10.0)
			if house != null:
				house.gutter(global_position, 9.0, 1.6)
			var rattle := create_tween()
			for k: int in 8:
				rattle.tween_property(_pot, ^"rotation:z", 0.03 * (1 if k % 2 else -1), 0.05)
			rattle.tween_property(_pot, ^"rotation:z", 0.0, 0.05)
		"laugh":
			sound("haunted_table_giggle", Vector3(0, 3.6, 1.0), -14.0)
		"bells":
			HauntedSupper.tell(self, &"table_all_bells")
		"moth":
			_fly_moth()


func _set_blue(now: bool) -> void:
	for flame: HauntedFlame in _flames:
		flame.cold = now
	_glow.light_color = HauntedFlame.COLD if now else Color(1.0, 0.5, 0.2)


func _fly_moth() -> void:
	var moth := pivot(POT + Vector3.UP * 0.3)
	var wings: Array[Node3D] = []
	for side: float in [-1.0, 1.0]:
		var wing := pivot(Vector3.ZERO, moth)
		HotelFood.ball(wing, Vector3(0.05, 0.002, 0.036), Vector3(side * 0.027, 0, 0), "#a08c64 r1", 8)
		wings.append(wing)
	HotelFood.ball(moth, Vector3(0.01, 0.01, 0.03), Vector3.ZERO, "#5a4a30 r1", 8)
	var trip := create_tween()
	trip.tween_method(func(t: float) -> void:
		moth.position = POT + Vector3(sin(t * 5.0) * 0.5 * t, 0.3 + t * 0.55 + 0.1 * sin(t * 17.0), 0.2 + 0.5 * t + 0.35 * sin(t * 7.0))
		moth.rotation.y = t * 6.0
		for i: int in 2:
			wings[i].rotation.z = (1.0 if i == 0 else -1.0) * sin(t * 90.0), 0.0, 4.0, 8.0)
	trip.tween_callback(moth.queue_free)
