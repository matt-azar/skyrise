class_name CasinoVowsService
extends CasinoVowsProp
## The altar of the Chapel of the Eleven Minutes. The Reverend Bev Lark, on tape, marries
## whoever stands on the two spots: a pair of hats, the player, or whatever they carry.
##
## Nothing here has to be done. Bev waits for each part, and if nobody does it she sees to
## it herself. After a wedding the bell counts. `CasinoVowsProp.notes` holds the choices.

signal changed

const GROUP := &"casino_vows_service"
const PATIENCE := 24.0
const FIRST_NUMBER := 11063
const LEFT := Vector3(-0.62, 0, 0.95)
const RIGHT := Vector3(0.62, 0, 0.95)
const BUTTON := Vector3(0, 0.86, 0.085)
const RINGS: Array[String] = ["two gold bands", "two cigar bands", "two brass washers", "two drilled chips"]
const VOWS: Array[String] = ["vows_short", "vows_long", "vows_honest"]
const LAMP_ON := 1.5

## What is being waited for: "candle", "left", "right", "rings", or nothing.
var task := ""
var is_running := false

var _voice: Voice
var _hearts: Array[StandardMaterial3D] = []
var _reels: Array[Node3D] = []
var _flowers: CasinoVowsFlowers
var _hats: Array[Node3D] = []
var _stands: Array[Node3D] = []
var _walls: Array[CollisionShape3D] = []
var _halo: MeshInstance3D
var _thing: Held
var _flame: MeshInstance3D
var _bands: Array[MeshInstance3D] = []
var _cushion: Interactable
var _candle: Interactable
var _button: Interactable
var _places: Array[Interactable] = []
var _bouquet: Node3D
var _bouquet_flowers: CasinoVowsFlowers
var _take_bouquet: Interactable
var _rice: CPUParticles3D
var _stars: CPUParticles3D
var _lamp: OmniLight3D
var _time := 0.0
var _you := false


static func of(node: Node) -> CasinoVowsService:
	return node.get_tree().get_first_node_in_group(GROUP) as CasinoVowsService if node.is_inside_tree() else null


func _ready() -> void:
	add_to_group(GROUP)
	_build_wall()
	_build_arch()
	await FloorManager.breathe(self)
	_build_places()
	_build_tables()
	_voice = Voice.add_to(self, Vector3(0, 1.0, 0.1), 0.0)
	_voice.earshot = 11.0
	_lamp = lamp(Vector3(0, 2.6, 1.5), Color("ffb9a8"), LAMP_ON, 5.0)
	_lamp.hide()
	_rice = scatter(Vector3(0, 2.7, 1.1), [Color("fff8e6"), Color("f6ead0")], 320, Vector3(0.9, 0.1, 0.6), Vector3(0.012, 0.004, 0.004), 1.7)
	_stars = scatter(Vector3(0, 3.0, 1.2), [Color("ffe08a"), Color("8ff0ea"), Color("ff9fb0"), Color("fff4d8")], 260, Vector3(1.7, 0.1, 1.0), Vector3(0.03, 0.002, 0.03), 2.6)
	_stars.gravity.y = -1.0
	set_process(false)
	when_restored(refresh)


func _build_wall() -> void:
	for i: int in 3:
		var paint := Blocks.paint(["#ff5f7e g2.4", "#fff0d0 g2.4", "#4fe3e0 g2.4"][i]).duplicate() as StandardMaterial3D
		_hearts.append(paint)
		var tube_of := neon(heart(0.85 + i * 0.4), Vector3(0, 2.32, -0.69), 0.012, "#ffffff")
		tube_of.material_override = paint
	var deck := pivot(Vector3(0, 1.112, -0.12))
	rounded(Vector3(0.44, 0.07, 0.34), 0.015, Vector3(0, 0.03, 0), "#1a6a6b r0.35", deck)
	box(Vector3(0.4, 0.006, 0.3), Vector3(0, 0.067, 0), "#d9d2c0 r0.3 m0.5", deck)
	rounded(Vector3(0.09, 0.02, 0.05), 0.005, Vector3(0, 0.078, 0.11), INK, deck)
	merge_parts(deck)
	deck.rotation.x = 0.0
	for side: float in [-1.0, 1.0]:
		var reel := pivot(Vector3(side * 0.1, 1.19, -0.15))
		cylinder(0.085, 0.004, Vector3.ZERO, "#d9d2c0 r0.25 m0.6", reel)
		cylinder(0.06 if side < 0.0 else 0.045, 0.012, Vector3(0, 0.003, 0), "#4a2a1c r0.5", reel)
		for i: int in 3:
			box(Vector3(0.05, 0.003, 0.014), Vector3(cos(i * TAU / 3.0) * 0.05, 0.01, sin(i * TAU / 3.0) * 0.05), INK, reel).rotation.y = -i * TAU / 3.0
		merge_parts(reel)
		_reels.append(reel)
	words("THE REVEREND BEV LARK", 0.036, Vector3(0, 0.98, 0.066), Color("12595c"), "sign")
	words("ON TAPE", 0.026, Vector3(0, 0.94, 0.066), Color("c8452f"), "sign_light")
	cylinder(0.034, 0.025, BUTTON, "#ff5f7e g1.2").rotation.x = PI / 2.0
	cylinder(0.045, 0.012, BUTTON - Vector3(0, 0, 0.006), GOLD).rotation.x = PI / 2.0
	words("PRESS WHEN READY", 0.017, BUTTON + Vector3(0, -0.062, -0.017), Color("12595c"), "sign_light")
	_button = handle("Begin the wedding", Vector3(0.3, 0.26, 0.12), BUTTON + Vector3(0, 0.03, 0.02), func(_player: Player) -> void: begin())


func _build_arch() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = 5
	var frame: Array[Vector3] = []
	var places: Array[Transform3D] = []
	for i: int in 41:
		var share := i / 40.0
		var length := share * (1.55 * 2.0 + PI * 1.05)
		var at := Vector3.ZERO
		if length < 1.55:
			at = Vector3(-1.05, length, 0)
		elif length > 1.55 + PI * 1.05:
			at = Vector3(1.05, 1.55 * 2.0 + PI * 1.05 - length, 0)
		else:
			var turn := PI - (length - 1.55) / 1.05
			at = Vector3(cos(turn) * 1.05, 1.55 + sin(turn) * 1.05, 0)
		frame.append(at + Vector3(0, 0, 0.3))
		for n: int in 7:
			var out := Vector3(luck.randf_range(-0.12, 0.12), luck.randf_range(-0.07, 0.07), luck.randf_range(-0.02, 0.12))
			var face := Basis(Vector3.UP, luck.randf_range(-0.8, 0.8)) * Basis(Vector3.RIGHT, luck.randf_range(-0.8, 0.5)) * Basis(Vector3.BACK, luck.randf() * TAU)
			if at.y > 0.12:
				places.append(Transform3D(face, at + Vector3(0, 0, 0.33) + out))
	tube(frame, 0.03, WHITE)
	_flowers = CasinoVowsFlowers.at(self, places, 0, 0.13)
	for x: float in [-1.05, 1.05]:
		cylinder(0.15, 0.06, Vector3(x, 0.03, 0.3), WHITE)
		solid(Vector3(0.24, 2.0, 0.24), Vector3(x, 1.0, 0.3))


func _build_places() -> void:
	for i: int in 2:
		var at: Vector3 = [LEFT, RIGHT][i]
		var stand := pivot(at)
		lathe([Vector2(0, 0), Vector2(0.17, 0), Vector2(0.17, 0.015), Vector2(0.03, 0.05), Vector2(0.014, 0.1), Vector2(0.014, 1.36), Vector2(0.05, 1.38), Vector2(0.075, 1.46), Vector2(0.06, 1.54), Vector2(0, 1.57)], Vector3.ZERO, GOLD, stand)
		var hat := pivot(at)
		if i == 0: # A gray fedora.
			lathe([Vector2(0.165, 0.0), Vector2(0.17, 0.012), Vector2(0.1, 0.018), Vector2(0.098, 0.1), Vector2(0.08, 0.125), Vector2(0.03, 0.105), Vector2(0, 0.1)], Vector3(0, 1.5, 0), "#5d6468 r0.95", hat)
			cylinder(0.1025, 0.03, Vector3(0, 1.537, 0), "#8e2630 r0.6", hat)
			rounded(Vector3(0.1, 0.055, 0.02), 0.008, Vector3(0, 1.31, 0.02), "#8e2630 r0.5", stand)
		else: # A pillbox with a veil.
			lathe([Vector2(0.09, 0), Vector2(0.095, 0.01), Vector2(0.092, 0.06), Vector2(0.078, 0.07), Vector2(0, 0.074)], Vector3(0, 1.5, 0), "#f6f0e2 r0.8", hat)
			part(folded([Vector2(0.24, -0.62), Vector2(0.19, -0.3), Vector2(0.13, -0.05), Vector2(0.096, 0.05)], Vector2(1, 1), 11, 0.14, cloth("#ffffff r0.9 a0.3")), Vector3(0, 1.51, -0.02), hat)
		merge_parts(stand)
		merge_parts(hat)
		_hats.append(hat)
		_stands.append(stand)
		_walls.append(solid(Vector3(0.24, 1.6, 0.24), at + Vector3(0, 0.8, 0)))
		_places.append(handle("", Vector3(0.44, 0.75, 0.44), at + Vector3(0, 1.4, 0), func(player: Player) -> void: _at_place(i, player)))
	_halo = part(Shapes.lathe(PackedVector2Array([Vector2(0.27, 0), Vector2(0.3, 0.0), Vector2(0.3, 0.012), Vector2(0.27, 0.012), Vector2(0.27, 0)]), Blocks.material("#ffd68a g2")), LEFT + Vector3(0, 0.01, 0))
	_halo.hide()


func _build_tables() -> void:
	var candle := Vector3(-1.75, 0.75, 0.55)
	cylinder(0.035, 0.2, candle + Vector3(0, 0.12, 0), "#fbf3df r0.6")
	lathe([Vector2(0.09, 0), Vector2(0.09, 0.008), Vector2(0.04, 0.02), Vector2(0.045, 0.04), Vector2(0, 0.04)], candle, BRASS)
	tube([candle + Vector3(0, 0.215, 0), candle + Vector3(0.002, 0.235, 0)], 0.0015, INK)
	_flame = lathe([Vector2(0, -0.022), Vector2(0.007, -0.012), Vector2(0.009, 0.0), Vector2(0.005, 0.018), Vector2(0, 0.032)], candle + Vector3(0, 0.255, 0), "#ffc060 g3.4")
	_flame.hide()
	_candle = handle("Light the candle", Vector3(0.3, 0.36, 0.3), candle + Vector3(0, 0.15, 0), func(_player: Player) -> void: light_candle(not _flame.visible))
	var table := Vector3(1.75, 0.75, 0.55)
	rounded(Vector3(0.2, 0.05, 0.16), 0.022, table + Vector3(-0.05, 0.025, 0.08), "#f1ebdd r0.5")
	for side: float in [-1.0, 1.0]:
		var band := part(Shapes.lathe(PackedVector2Array([Vector2(0.012, 0), Vector2(0.0145, 0), Vector2(0.0145, 0.006), Vector2(0.012, 0.006), Vector2(0.012, 0)]), null, 20), table + Vector3(-0.05 + side * 0.022, 0.052, 0.08))
		_bands.append(band)
	_cushion = handle("Give the rings", Vector3(0.24, 0.16, 0.22), table + Vector3(-0.05, 0.06, 0.08), func(_player: Player) -> void: _ring_handle())
	lathe([Vector2(0.03, 0), Vector2(0.07, 0.02), Vector2(0.085, 0.05), Vector2(0.078, 0.05), Vector2(0.06, 0.022), Vector2(0, 0.016)], table + Vector3(0.1, 0, -0.06), TURQUOISE)
	cylinder(0.072, 0.012, table + Vector3(0.1, 0.036, -0.06), "#fff6e0 r1")
	handle("Throw rice", Vector3(0.18, 0.14, 0.18), table + Vector3(0.1, 0.05, -0.08), func(_player: Player) -> void: throw_rice())
	_bouquet = pivot(table + Vector3(-0.1, 0.0, -0.1))
	_bouquet_flowers = _make_bouquet(_bouquet)
	_take_bouquet = handle("Take the bouquet", Vector3(0.2, 0.3, 0.2), _bouquet.position + Vector3(0, 0.16, 0), func(player: Player) -> void: _give_bouquet(player))
	_show_bouquet(false)


static func _make_bouquet(at: Node3D) -> CasinoVowsFlowers:
	var stem := MeshInstance3D.new()
	stem.mesh = Shapes.lathe(PackedVector2Array([Vector2(0.016, 0), Vector2(0.02, 0.1), Vector2(0.05, 0.17), Vector2(0, 0.18)]), Blocks.material("#2f7a4c r0.8"), 12)
	at.add_child(stem)
	var ribbon := MeshInstance3D.new()
	ribbon.mesh = Blocks.cylinder_mesh(Vector3(0.046, 0.03, 0.046), "#f6f0e2 r0.4")
	ribbon.position.y = 0.08
	at.add_child(ribbon)
	var places: Array[Transform3D] = []
	for i: int in 18:
		var up := 1.0 - (i + 0.5) / 18.0 * 0.95
		var turn := i * 2.4
		var way := Vector3(cos(turn) * sqrt(1.0 - up * up), up, sin(turn) * sqrt(1.0 - up * up))
		places.append(Transform3D(Basis(Quaternion(Vector3.BACK, way)), Vector3(0, 0.18, 0) + way * 0.075))
	return CasinoVowsFlowers.at(at, places, 0, 0.075)


func _show_bouquet(now: bool) -> void:
	_bouquet.visible = now
	_take_bouquet.enabled = now
	_take_bouquet.collision_layer = Interactable.LAYER if now else 0


## Shows the choices made at the counter.
func refresh() -> void:
	var about := notes(self)
	_flowers.show_kind(clampi(int(about.get("flowers", 1)), 0, 2))
	_bouquet_flowers.show_kind(clampi(int(about.get("flowers", 1)), 0, 2))
	var ring := clampi(int(about.get("rings", 0)), 0, 3)
	for band: MeshInstance3D in _bands:
		band.material_override = Blocks.material(["#ffcf6a r0.18 m1", "#a33a2a r0.5", "#b08d4a r0.4 m0.9", "#f3ead2 r0.4"][ring])
	_show_places()


func _show_places() -> void:
	_hats[0].visible = not _you
	_stands[0].visible = not _you
	_walls[0].set_deferred(&"disabled", _you)
	_hats[1].position.y = _thing.size.y - 0.03 if _thing != null else 0.0 # The veil goes over whoever is there.
	_halo.visible = _you
	for i: int in 2:
		if task == ["left", "right"][i]:
			_places[i].prompt = "Say “I do”"
		elif i == 0:
			_places[0].prompt = "Give the place back to the hat" if _you else "Take the hat's place yourself"
		else:
			_places[1].prompt = "Take back the %s" % _thing.title.to_lower() if _thing != null else "Put what you carry here"
		_places[i].enabled = not is_running or task == ["left", "right"][i]


func _at_place(i: int, player: Player) -> void:
	if not task.is_empty():
		if task == ["left", "right"][i]:
			finish_task(task)
			_voice.quiet()
			Captions.say(self, "“I do.”" if (i == 0 and _you) else "“I do,” you say, on behalf of the %s." % (_thing.title.to_lower() if i == 1 and _thing != null else "hat"), 2.5)
		return
	if i == 0:
		_you = not _you
		if _you:
			Captions.say(self, "The hat steps aside. Stand in the light when Bev starts.", 3.5)
		sound("bowling_bar_cloth", LEFT + Vector3.UP * 1.5, -10.0)
	elif _thing != null:
		var back := _thing
		_thing = null
		remove_child(back)
		Hands.of(player).take(back)
	elif Hands.of(player).item != null:
		_thing = Hands.of(player).give()
		add_child(_thing)
		_thing.transform = Transform3D(Basis.IDENTITY, RIGHT + Vector3(0, 1.56, 0))
		sound("bowling_bar_cloth", RIGHT + Vector3.UP * 1.5, -10.0)
		Captions.say(self, "The %s stands up very straight." % _thing.title.to_lower(), 3.5)
	else:
		Captions.say(self, "A hat with a veil. Bring something you're fond of, and it can stand here instead.", 4.5)
	_show_places()


## Who is getting married, for the license and the book.
func couple() -> Array[String]:
	var about := notes(self)
	var left := String(about.get("left", ""))
	var right := String(about.get("right", ""))
	return [left if not left.is_empty() else "You" if _you else "A Hat", right if not right.is_empty() else _thing.title if _thing != null else "Another Hat"]


# --- The wedding


func begin() -> void:
	if is_running:
		return
	is_running = true
	_button.enabled = false
	_cushion.enabled = true
	var about := notes(self)
	var package := clampi(int(about.get("package", 1)), 0, 2)
	about["bell"] = false
	_show_bouquet(false)
	for band: MeshInstance3D in _bands:
		band.show()
	light_candle(false, false)
	sound("click", BUTTON, -6.0)
	_lamp.light_energy = 0.0
	_lamp.show()
	create_tween().tween_property(_lamp, "light_energy", LAMP_ON, 2.0)
	set_process(true)
	_show_places()
	var organ := CasinoVowsOrgan.of(self)
	if organ != null and organ.bench.player == null:
		organ.play(clampi(int(about.get("music", 0)), 0, 3))
		await _wait([4.5, 9.0, 13.0][package])
		organ.stop()
		await _wait(0.8)
	if package == 0:
		await _say("quick")
	else:
		await _say("welcome" if int(about.get("weddings", 0)) == 0 else "again")
		await _say("gather")
		await _ask("candle", "candle")
		light_candle(true, false)
		await _say("candle_done")
	if package == 2:
		_stars.restart()
		await _say("comet")
	await _say(VOWS[clampi(int(about.get("vows", 1)), 0, 2)])
	await _ask("left", "ask_left")
	await _wait(1.6)
	await _ask("right", "ask_right")
	await _wait(1.6)
	await _ask("rings", "rings")
	for band: MeshInstance3D in _bands:
		band.hide()
	if package > 0:
		await _say("rings_done")
	await _say("pronounce")
	_married()
	await _say("kiss")
	throw_rice()
	if package == 2:
		_stars.restart()
	if organ != null and organ.bench.player == null:
		organ.play(1)
	await _say("bell")
	await _wait([1.0, 4.0, 9.0][package])
	if organ != null and organ.bench.player == null:
		organ.stop()
	_end()


func _married() -> void:
	var about := notes(self)
	var pair := couple()
	var number := FIRST_NUMBER + int(about.get("weddings", 0))
	about["weddings"] = int(about.get("weddings", 0)) + 1
	about["bell"] = true
	about["license"] = [number, pair[0], pair[1]]
	var list: Array = about.get_or_add("book", [])
	list.append([number, pair[0], pair[1]])
	if list.size() > 12:
		list.pop_front()
	sound("casino_vows_chime", Vector3(0, 2.0, 0), -4.0)
	_show_bouquet(true)
	fact("casino_vows_wedding")
	var casino := Casino.of(self)
	if casino != null:
		casino.tell(&"wedding", {"left": pair[0], "right": pair[1]})
	changed.emit()


func _end() -> void:
	is_running = false
	_button.enabled = true
	create_tween().tween_property(_lamp, "light_energy", 0.0, 1.5)
	await _wait(1.6)
	if not is_running:
		_lamp.hide()
		set_process(false)
		for paint: StandardMaterial3D in _hearts:
			paint.emission_energy_multiplier = 2.4
	_show_places()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


func _say(id: String) -> void:
	_voice.speak("casino_vows/" + id)
	while _voice.is_speaking():
		await get_tree().process_frame


## Bev asks for something and waits, but not for ever.
func _ask(what: String, id: String) -> void:
	task = what
	_show_places()
	_voice.speak("casino_vows/" + id)
	var left := PATIENCE
	var nudged := false
	while task == what and left > 0.0:
		await get_tree().process_frame
		left -= get_process_delta_time()
		if not nudged and left < PATIENCE * 0.5 and what in ["left", "right"]:
			nudged = true
			_voice.speak("casino_vows/nudge")
	task = ""
	_show_places()
	while _voice.is_speaking():
		await get_tree().process_frame


func finish_task(what: String) -> void:
	if task == what:
		task = ""


func light_candle(now: bool, aloud := true) -> void:
	if _flame.visible == now:
		return
	_flame.visible = now
	_candle.prompt = "Blow out the candle" if now else "Light the candle"
	if aloud or now:
		sound("hotel_match" if now else "casino_vows_puff", _flame.position, -8.0)
	if now:
		finish_task("candle")


func _ring_handle() -> void:
	if task == "rings":
		sound("casino_star", _cushion.position, -16.0, 1.6)
		finish_task("rings")
		return
	Captions.say(self, "On the cushion: %s. They can be changed at the counter." % RINGS[clampi(int(notes(self).get("rings", 0)), 0, 3)] if _bands[0].visible else "An empty cushion. They were a good fit.", 3.5)


func throw_rice() -> void:
	_rice.restart()
	sound("casino_vows_rice", Vector3(0, 1.8, 1.0), -4.0, randf_range(0.95, 1.05))


func _give_bouquet(player: Player) -> void:
	_show_bouquet(false)
	var kind := clampi(int(notes(self).get("flowers", 1)), 0, 2)
	var held := carried(&"casino_vows_bouquet", CasinoVowsFlowers.KINDS[kind].capitalize() + " bouquet", Vector3(0.18, 0.28, 0.18), func(at: Held) -> void: _make_bouquet(at).show_kind(kind), "Toss it", _toss)
	held.pose = Transform3D(Basis.from_euler(Vector3(-0.3, 0, -0.15)), Vector3(0.2, -0.34, -0.5))
	Hands.of(player).take(held)


## Over the shoulder is traditional, but forward is easier to aim.
func _toss(player: Player) -> void:
	var ahead := -player.camera.global_basis.z
	var thrown := Hands.of(player).put_down()
	if thrown == null:
		return
	thrown.linear_velocity = ahead * 4.2 + Vector3.UP * 2.6
	thrown.angular_velocity = Vector3(5, 2, 1)
	sound("casino_vows_puff", to_local(player.global_position), -10.0, 0.7)
	await get_tree().create_timer(2.0, false).timeout
	if not is_inside_tree() or not is_instance_valid(thrown) or not thrown.is_inside_tree():
		return
	var best: Node3D
	for node: Node in get_parent().get_children():
		if String(node.name).begins_with("VowsChapelPew"):
			var pew := node as Node3D
			if best == null or pew.global_position.distance_to(thrown.global_position) < best.global_position.distance_to(thrown.global_position):
				best = pew
	if best == null or best.global_position.distance_to(thrown.global_position) > 1.4:
		Captions.say(self, "Nobody was ready. It landed very nicely, though.", 3.5)
		return
	var row := clampi(roundi((to_local(best.global_position).z - 2.15) / 1.0), 0, 2)
	Captions.say(self, "Caught by the %s pew on the %s. It will be next." % [["front", "middle", "back"][row], "left" if to_local(best.global_position).x < 0.0 else "right"], 4.0)


## Runs only during a wedding: the reels turn and the hearts beat.
func _process(delta: float) -> void:
	_time += delta
	for reel: Node3D in _reels:
		reel.rotation.y += delta * 2.2
	for i: int in 3:
		_hearts[i].emission_energy_multiplier = 1.3 + 1.7 * pow(maxf(sin(_time * 3.2 - i * 0.9), 0.0), 2.0)
	_flame.scale.y = 1.0 + 0.12 * sin(_time * 9.0)
