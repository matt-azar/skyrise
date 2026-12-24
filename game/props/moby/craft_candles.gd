class_name MobyCraftCandles
extends Prop
## The candle works: press the oil out of a cake of spermaceti, melt it, dip wicks in it or
## pour it into the mold, trim, and carry candles away to light dark places.
##
## Its measures match works() in tools/floors/moby_craft.py.

const PRESS := Vector3(2.2, 0.52, 0)
const KETTLE := Vector3(0.85, 0.86, 0.05)
const VAT := Vector3(-1.35, 0.679, 0.1)
const MOLD := Vector3(-2.3, 0.83, 1.62)
const BOX := Vector3(-0.25, 0.83, 0)
const HUNG := 1.14 ## How high the rod of candles rests, and how low it goes.
const DIPPED := 0.83
const DIPS := 8
const BATCH := 6
const FULL := 24
const SETS := 12.0 ## Seconds for the mold.
const COOLS := 1.1 ## Seconds between dips.

var turns := 0 ## Of the press, for this cake.
var wax := 0.6 ## Melted, from 0 to 1.
var dips := 0
var poured := -1.0 ## Seconds since the mold was filled, or below 0.
var raw := 0
var stock := 6

var _station: PropStation
var _screw: Node3D
var _platen: Node3D
var _cake: MeshInstance3D
var _trickle: MeshInstance3D
var _pool: MeshInstance3D
var _melting: MeshInstance3D
var _rod: Node3D
var _candles: Array[MeshInstance3D] = []
var _cooled := 9.0
var _under := 0.0
var _was_low := false
var _mold_top: MeshInstance3D
var _press_handle: Interactable
var _cake_handle: Interactable
var _kettle_handle: Interactable
var _mold_handle: Interactable
var _box_handle: Interactable
var _laid: MultiMeshInstance3D
var _untrimmed: MultiMeshInstance3D
var _light: OmniLight3D
var _simmer: AudioStreamPlayer3D
var _look := 0.0


func _ready() -> void:
	remember()
	_build_press()
	_build_kettle()
	_build_dipping()
	_build_mold()
	_build_box()
	_light = lamp(Vector3.ZERO, MobyCraft.OIL_LIGHT, 0.0, 6.0)
	_light.hide()
	MobyCraft.only_near(self, 16.0, func(near: bool) -> void: _simmer.playing = near)
	_show()


func _build_press() -> void:
	_screw = pivot(PRESS + Vector3(0, 0.75, 0))
	var made := BowlingAssembly.new()
	made.cylinder(0.035, 0.95, Vector3(0, 0.3, 0), MobyCraft.IRON, Vector3.ZERO, 14)
	for i: int in 26:
		made.cylinder(0.041, 0.012, Vector3(0, -0.12 + 0.032 * i, 0), MobyCraft.IRON, Vector3(5, 0, 0), 14)
	made.cylinder(0.05, 0.07, Vector3(0, 0.06, 0), MobyCraft.IRON, Vector3.ZERO, 12)
	made.cylinder(0.014, 0.8, Vector3(0, 0.06, 0), MobyCraft.OAK, Vector3(0, 0, 90), 10)
	part(made.build(), Vector3.ZERO, _screw)
	_platen = pivot(PRESS + Vector3(0, 0.4, 0))
	var plate := BowlingAssembly.new()
	plate.cylinder(0.2, 0.05, Vector3.ZERO, MobyCraft.OAK, Vector3.ZERO, 22)
	plate.cylinder(0.07, 0.05, Vector3(0, 0.05, 0), MobyCraft.IRON, Vector3.ZERO, 14)
	part(plate.build(), Vector3.ZERO, _platen)
	_cake = part(cake_mesh(), PRESS + Vector3(0, 0.03, 0))
	_trickle = cylinder(0.005, 0.12, PRESS + Vector3(0, -0.04, 0.375), "#c99a4a r0.2")
	var can := BowlingAssembly.new() # Catches the winter oil
	can.lathe([Vector2(0, 0), Vector2(0.09, 0), Vector2(0.1, 0.16), Vector2(0.095, 0.16), Vector2(0.086, 0.1), Vector2(0, 0.1)], PRESS + Vector3(0, -0.52 + 0.24, 0.38), MobyCraft.TIN, Vector3.ZERO, 16)
	can.box(Vector3(0.26, 0.24, 0.24), PRESS + Vector3(0, -0.4, 0.38), MobyCraft.PINE)
	part(can.build(), Vector3.ZERO)
	_press_handle = handle("Turn the press", Vector3(0.8, 0.45, 0.35), PRESS + Vector3(0, 0.82, 0.1), _turn_press)
	_cake_handle = handle("Take the cake", Vector3(0.5, 0.3, 0.5), PRESS + Vector3(0, 0.14, 0.05), _take_cake)


func _build_kettle() -> void:
	_pool = part(Shapes.lathe(PackedVector2Array([Vector2(0.262, 0), Vector2(0, 0.0001)]), Blocks.material("#d9c9a2 r0.12"), 28), KETTLE)
	_melting = part(cake_mesh(), KETTLE)
	_melting.hide()
	var small := BowlingAssembly.new()
	small.tube([Vector3(0.1, 0.02, 0.0), Vector3(0.2, 0.2, 0.05), Vector3(0.3, 0.42, 0.09)], 0.008, MobyCraft.OAK, 6)
	small.box(Vector3(0.2, 0.12, 0.012), Vector3(0, -0.61, 0.318), "#ff6a20 g1.6")
	part(small.build(), KETTLE)
	_kettle_handle = handle("", Vector3(0.6, 0.3, 0.6), KETTLE + Vector3(0, 0.05, 0), _use_kettle)
	_simmer = loop("loop_moby_craft_simmer", KETTLE, -14.0, 10.0)
	MobyCraft.steam(self, KETTLE + Vector3(0, 0.05, 0), 0.4, 0.7, 0.07)


func _build_dipping() -> void:
	part(Blocks.box_mesh(Vector3(0.78, 0.012, 0.14), "#d9c9a2 r0.12"), VAT)
	_rod = pivot(Vector3(VAT.x, HUNG, VAT.z))
	var bar := BowlingAssembly.new()
	bar.cylinder(0.009, 0.96, Vector3.ZERO, MobyCraft.PINE, Vector3(0, 0, 90), 8)
	for i: int in BATCH:
		bar.cylinder(0.0014, 0.3, Vector3(-0.3 + 0.12 * i, -0.15, 0), "#b8ab8c r0.9", Vector3.ZERO, 5)
		bar.cylinder(0.0115, 0.012, Vector3(-0.3 + 0.12 * i, 0, 0), "#b8ab8c r0.9", Vector3(0, 0, 90), 8)
	part(bar.build(), Vector3.ZERO, _rod)
	var body := Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.006, 0.004), Vector2(0.0118, 0.02), Vector2(0.0122, 0.1), Vector2(0.011, 0.19), Vector2(0.007, 0.2), Vector2(0.001, 0.206)]), Blocks.material(MobyCraft.WAX), 12)
	for i: int in BATCH:
		_candles.append(part(body, Vector3(-0.3 + 0.12 * i, -0.3, 0), _rod))
	var pulleys := BowlingAssembly.new() # Two cords carry the rod
	for side: float in [-0.44, 0.44]:
		pulleys.cylinder(0.03, 0.014, Vector3(VAT.x + side, 1.66, VAT.z), MobyCraft.OAK, Vector3(90, 0, 0), 14)
		pulleys.cylinder(0.003, 0.5, Vector3(VAT.x + side, 1.42, VAT.z), MobyCraft.ROPE, Vector3.ZERO, 5)
	part(pulleys.build(), Vector3.ZERO)
	_station = station("Dip candles", "Hold [Space]  Lower the wicks      Let go  Lift them and let them cool      [Esc]  Step away", Vector3(0.9, 0.55, 0.3), VAT + Vector3(0, 0.3, 0.08), VAT + Vector3(0.05, 0.78, 0.82), VAT + Vector3(0, 0.18, 0))
	_station.field_of_view = 62.0
	_station.finished.connect(func() -> void: _was_low = false)


func _build_mold() -> void:
	var tin := BowlingAssembly.new()
	tin.box(Vector3(0.17, 0.02, 0.25), Vector3(0, 0.235, 0), MobyCraft.TIN)
	for edge: float in [-1.0, 1.0]:
		tin.box(Vector3(0.17, 0.03, 0.004), Vector3(0, 0.255, edge * 0.125), MobyCraft.TIN)
		tin.box(Vector3(0.004, 0.03, 0.25), Vector3(edge * 0.085, 0.255, 0), MobyCraft.TIN)
	for i: int in BATCH:
		tin.lathe([Vector2(0, 0), Vector2(0.004, 0.004), Vector2(0.014, 0.02), Vector2(0.016, 0.225)], Vector3(-0.045 + 0.09 * (i % 2), 0.02, -0.08 + 0.08 * floori(i / 2.0)), MobyCraft.TIN, Vector3.ZERO, 12)
	tin.box(Vector3(0.19, 0.02, 0.28), Vector3(0, 0.01, 0), MobyCraft.TIN)
	tin.box(Vector3(0.02, 0.012, 0.32), Vector3(0, 0.275, 0), MobyCraft.OAK)
	part(tin.build(), MOLD)
	_mold_top = part(Blocks.box_mesh(Vector3(0.162, 0.006, 0.244), MobyCraft.WAX), MOLD + Vector3(0, 0.254, 0))
	var ladle := BowlingAssembly.new()
	ladle.lathe([Vector2(0, 0.004), Vector2(0.03, 0), Vector2(0.045, 0.035), Vector2(0.042, 0.035), Vector2(0.028, 0.006), Vector2(0, 0.007)], Vector3.ZERO, MobyCraft.COPPER, Vector3.ZERO, 14)
	ladle.tube([Vector3(0.04, 0.032, 0), Vector3(0.14, 0.05, 0.03), Vector3(0.28, 0.03, 0.06)], 0.005, MobyCraft.IRON, 6)
	part(ladle.build(), MOLD + Vector3(-0.08, 0, -0.32))
	_mold_handle = handle("", Vector3(0.3, 0.36, 0.36), MOLD + Vector3(0, 0.15, 0), _use_mold)


func _build_box() -> void:
	var small := BowlingAssembly.new() # Snuffer scissors
	for side: float in [-1.0, 1.0]:
		small.box(Vector3(0.012, 0.004, 0.11), Vector3(-0.39 + side * 0.008, 0.006, 0.14), MobyCraft.STEEL, Vector3(0, side * 9.0, 0))
		small.add(Shapes.tube(MobyCraft.ring(0.014), 0.003, null, 5), Vector3(-0.39 - side * 0.016, 0.006, 0.205), MobyCraft.IRON)
	part(small.build(), BOX)
	var lying := BowlingAssembly.new()
	lying.add(MobyCraft.candle_mesh(), Vector3.ZERO, MobyCraft.WAX, Vector3(0, 0, -90))
	var mesh := lying.build()
	_laid = PierFood.many(mesh, FULL, self)
	_laid.position = BOX + Vector3(0.09, 0.029, 0)
	_untrimmed = PierFood.many(mesh, FULL, self)
	for i: int in FULL:
		_laid.multimesh.set_instance_color(i, Color.WHITE)
		_untrimmed.multimesh.set_instance_color(i, Color.WHITE)
	_untrimmed.position = BOX + Vector3(-0.24, 0.013, 0)
	for i: int in FULL:
		_laid.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(0.012 * (floori(i / 8.0) % 2), 0.022 * floori(i / 8.0), -0.1 + 0.028 * (i % 8))))
		_untrimmed.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, sin(i * 5.0) * 0.12), Vector3(0, 0.022 * floori(i / 6.0), -0.09 + 0.03 * (i % 6))))
	_box_handle = handle("", Vector3(0.6, 0.24, 0.45), BOX + Vector3(0.13, 0.1, 0), _use_box) # The candle dish stands at its left.


static func cake_mesh() -> Mesh:
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0, 0), Vector2(0.175, 0), Vector2(0.19, 0.012), Vector2(0.188, 0.085), Vector2(0.17, 0.1), Vector2(0, 0.102)], Vector3.ZERO, "#e8ddc2 r0.5", Vector3.ZERO, 26)
	for i: int in 9: # The weave of the press-cloth
		made.box(Vector3(0.3, 0.002, 0.003), Vector3(0, 0.1025, -0.12 + 0.03 * i), "#d2c4a2 r0.6")
	return made.build()


static func candle(is_lit := false) -> Held:
	var made := MobyCraft.held(&"craft_candle", "Sperm candle", MobyCraft.candle_mesh(), Transform3D(Basis.from_euler(Vector3(0.08, 0, -0.08)), Vector3(0.17, -0.3, -0.45)))
	var burning := MobyCraft.flame(made, Vector3(0, 0.168, 0))
	made.mass = 0.05
	made.data["lit"] = is_lit
	burning.visible = is_lit
	made.verb = "Blow out" if is_lit else "Light"
	made.on_use = func(player: Player) -> void:
		var now := not bool(made.data["lit"])
		made.data["lit"] = now
		burning.visible = now
		made.verb = "Blow out" if now else "Light"
		Sounds.play(player.camera, "moby_craft_match" if now else "moby_craft_blow", Vector3(0.15, -0.15, -0.45), -10.0)
		Hands.of(player).describe()
	return made


func capture() -> Dictionary:
	return {"turns": turns, "wax": wax, "dips": dips, "poured": poured, "raw": raw, "stock": stock}


func restore(state: Dictionary) -> void:
	turns = int(state.get("turns", turns))
	wax = float(state.get("wax", wax))
	dips = int(state.get("dips", dips))
	poured = float(state.get("poured", poured))
	raw = int(state.get("raw", raw))
	stock = int(state.get("stock", stock))
	_show()


func _process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = 0.3
		_name_things()
		_shine()
	if poured >= 0.0 and poured < SETS:
		poured += delta
		if poured >= SETS:
			sound("moby_craft_tin", MOLD, -14.0, 1.4)
			_name_things()
	_cooled += delta
	var down := _station.is_held() and wax > 0.02 and dips < DIPS
	_rod.position.y = move_toward(_rod.position.y, DIPPED if down else HUNG, delta * 0.75)
	var low := _rod.position.y < DIPPED + 0.03
	if low and not _was_low:
		sound("moby_craft_dip", VAT, -12.0, 1.2)
	_under = _under + delta if low else 0.0
	if _was_low and not low:
		_lift_out()
	_was_low = low


func _lift_out() -> void:
	if not _station.in_use():
		return
	sound("moby_craft_drip", VAT, -12.0, 1.2)
	if _cooled < COOLS:
		Captions.say(self, "Too soon. The last coat melted off again. Let them cool between dips.", 3.0)
		_cooled = 0.0
		return
	_cooled = 0.0
	dips += 1
	wax = maxf(wax - 0.045, 0.0)
	if dips >= DIPS:
		Captions.say(self, "Eight coats. They hang as straight as rigging.", 3.0)
		sound("moby_craft_set", _rod.position, -8.0)
		raw = mini(raw + BATCH, FULL)
		get_tree().create_timer(1.6, false).timeout.connect(func() -> void:
			dips = 0
			_show())
	elif wax <= 0.02:
		Captions.say(self, "The vat is low. Melt another cake.", 3.0)
	_show()


func _turn_press(_player: Player) -> void:
	if turns >= 4:
		Captions.say(self, "It will not go further. The cake is dry.")
		return
	turns += 1
	sound("moby_craft_screw", PRESS + Vector3(0, 0.8, 0), -3.0, 1.0 - 0.06 * turns)
	sound("moby_craft_drip", PRESS, -9.0)
	create_tween().tween_property(_screw, "rotation:y", _screw.rotation.y - TAU * 0.6, 0.8).set_trans(Tween.TRANS_SINE)
	if turns == 4:
		Captions.say(self, "The oil has run out of it, and what is left is as white as a bone.", 3.5)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_method(_press_to, turns - 1.0, float(turns), 0.8)
	_trickle.show()
	get_tree().create_timer(2.2, false).timeout.connect(_trickle.hide)
	_name_things()


func _press_to(amount: float) -> void:
	_screw.position.y = PRESS.y + 0.75 - 0.035 * amount
	_cake.scale = Vector3(1.0 + 0.02 * amount, 1.6 - 0.15 * amount, 1.0 + 0.02 * amount)
	_platen.position.y = PRESS.y + 0.055 + 0.102 * _cake.scale.y + (0.12 if amount <= 0.0 else 0.0)


func _take_cake(player: Player) -> void:
	if turns < 4:
		Captions.say(self, "Spermaceti, still full of oil. Four turns of the screw will see to that.")
		return
	turns = 0
	sound("moby_craft_set", PRESS, -6.0, 0.7)
	var cake := MobyCraft.held(&"craft_cake", "Cake of spermaceti", cake_mesh(), Transform3D(Basis.from_euler(Vector3(0.7, 0.2, 0)), Vector3(0.2, -0.33, -0.55)))
	cake.mass = 2.0
	Hands.of(player).take(cake)
	_show()


func _use_kettle(player: Player) -> void:
	if not Hands.has(self, "craft_cake"):
		sound("moby_craft_dip", KETTLE, -10.0, 0.9)
		Captions.say(self, "Clear as water, and it smells of nothing but clean." if wax > 0.05 else "Nearly dry. It wants a pressed cake.")
		return
	Hands.of(player).discard()
	sound("moby_craft_dip", KETTLE, -4.0, 0.7)
	_melting.show()
	_melting.scale = Vector3.ONE
	_melting.position = KETTLE + Vector3(0, -0.02, 0)
	var from := wax
	wax = minf(wax + 0.8, 1.0)
	var tween := create_tween()
	tween.tween_property(_melting, "scale", Vector3(0.5, 0.1, 0.5), 6.0)
	tween.parallel().tween_property(_melting, "position:y", KETTLE.y - 0.03, 6.0)
	tween.parallel().tween_method(func(now: float) -> void: _pool.position.y = KETTLE.y - 0.12 * (1.0 - now), from, wax, 6.0)
	tween.tween_callback(_melting.hide)
	_name_things()


func _use_mold(_player: Player) -> void:
	if poured >= SETS:
		poured = -1.0
		raw = mini(raw + BATCH, FULL)
		sound("moby_craft_tin", MOLD, -5.0)
		Captions.say(self, "Six, out of the tin with a squeak. They want trimming.", 3.0)
	elif poured >= 0.0:
		sound("moby_craft_tin", MOLD, -14.0, 1.2)
		Captions.say(self, "Still soft in the middle. Give it a little time.")
	elif wax < 0.3:
		Captions.say(self, "Not enough in the copper to fill it. Melt a cake.")
	else:
		wax -= 0.3
		poured = 0.0
		sound("moby_craft_pour", MOLD, -5.0)
	_show()


func _use_box(player: Player) -> void:
	if raw > 0:
		for i: int in 3:
			get_tree().create_timer(0.22 * i, false).timeout.connect(func() -> void: sound("moby_craft_snip", BOX, -6.0, randf_range(0.95, 1.1)))
		stock = mini(stock + raw, FULL)
		raw = 0
		Captions.say(self, "Trimmed, and laid in the box.", 2.5)
		Pequod.enter(self, "candles")
	elif stock > 0:
		stock -= 1
		sound("moby_craft_set", BOX, -10.0)
		Hands.of(player).take(candle())
	else:
		Captions.say(self, "The box is empty. Dip some, or pour the mold.")
	_show()


func _name_things() -> void:
	_press_handle.prompt = "Turn the press" if turns < 4 else "The press is down"
	_cake_handle.prompt = "Take the pressed cake" if turns >= 4 else "Look at the cake"
	_kettle_handle.prompt = "Put the cake in the copper" if Hands.has(self, "craft_cake") else "Look in the copper"
	_mold_handle.prompt = "Draw the candles" if poured >= SETS else ("The mold is setting" if poured >= 0.0 else "Pour the candle mold")
	_box_handle.prompt = "Trim the wicks" if raw > 0 else ("Take a candle" if stock > 0 else "The candle box")


func _show() -> void:
	_name_things()
	_press_to(float(turns))
	_trickle.hide()
	_pool.position.y = KETTLE.y - 0.12 * (1.0 - wax)
	_mold_top.visible = poured >= 0.0
	for body: MeshInstance3D in _candles:
		body.visible = dips > 0
		body.scale = Vector3(0.22 + 0.78 * dips / DIPS, 1.0, 0.22 + 0.78 * dips / DIPS)
	_laid.multimesh.visible_instance_count = stock
	_untrimmed.multimesh.visible_instance_count = raw


## One small light stands in for every candle burning near the bath.
func _shine() -> void:
	var middle := Vector3.ZERO
	var count := 0
	for node: Node in get_tree().get_nodes_in_group(MobyCraftHolder.GROUP):
		var holder := node as MobyCraftHolder
		if holder.lit and holder.global_position.distance_to(global_position + Vector3(0, 0, 2.0)) < 4.6:
			middle += holder.global_position
			count += 1
	_light.visible = count > 0
	if count > 0:
		_light.global_position = middle / count + Vector3(0, 0.45, 0)
		_light.light_energy = 0.35 + 0.22 * minf(count, 5.0)
