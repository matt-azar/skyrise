class_name MobyCraftForge
extends Prop
## Perth's forge. The player blows the fire, and makes a harpoon the way chapter 113
## tells it: twelve rods from the nail-stubs of racehorses' shoes, heated, twisted, welded
## and drawn out, with barbs that were razors. It is tempered in water and nothing else.
##
## The origin is the hearth's. Its still parts, the anvil and the tub are in tools/floors/moby_craft.py.

enum Step { RODS, TWIST, WELD, DRAW, BARBS, TEMPER, SEIZE, DONE }

const FIRE := Vector3(0, 0.93, 0.08)
const ANVIL := Vector3(-0.17, 0.79, 1.67)
const TUB := Vector3(0.75, 0.5, 1.72)
const LUNGS := Vector3(1.2, 0.98, 0.1)
const RODS := 12
const HOT := 0.36 ## Below this a blow does nothing.
const COOLS := 17.0 ## Seconds from white to dull on the anvil.
const HEATS := 4.2 ## Seconds in the fire with the bellows going.
## How much one good blow does in each step.
const BLOW: Dictionary[int, float] = {Step.RODS: 0.5, Step.WELD: 0.075, Step.DRAW: 0.085, Step.BARBS: 0.1}
const TELL: Dictionary[int, String] = {
	Step.RODS: "Twelve rods first, from the nail-stubs of racing horses.",
	Step.TWIST: "All twelve together in the fire. Then wind them while they glow.",
	Step.WELD: "Wound like the strands of a tow-line. Now weld them into one.",
	Step.DRAW: "One bar. Draw it out into a shank.",
	Step.BARBS: "Now the barbs. They were razors, the best of steel.",
	Step.TEMPER: "One more heat. Then the water.",
}
const KEYS: Dictionary[int, String] = {
	Step.RODS: "Hold [W]  Blow the fire      [Space]  Strike while it glows      [Esc]  Step away",
	Step.TWIST: "Hold [W]  Blow the fire      Hold [D]  Wind it while it glows      [Esc]  Step away",
	Step.TEMPER: "Hold [W]  Blow the fire      [S]  Into the water      [Esc]  Step away",
	Step.SEIZE: "[Space]  Fit the pole      [Esc]  Step away",
	Step.DONE: "[Space]  Take your harpoon      [Esc]  Step away",
}

var step := Step.RODS
var rods := 0 ## Finished ones.
var work := 0.0 ## Of the present step, from 0 to 1.
var heat := 0.0
var blast := 0.0
var in_fire := false

var _flawed := false # The twelfth rod is always worked over again.
var _station: PropStation
var _coals: ShaderMaterial
var _flames: Array[ShaderMaterial] = []
var _light: OmniLight3D
var _roar: AudioStreamPlayer3D
var _piece: Node3D
var _iron: ShaderMaterial
var _rod: MeshInstance3D
var _bundle: MeshInstance3D
var _head: Node3D
var _finished: MeshInstance3D
var _pile: Array[MeshInstance3D] = []
var _razors: Node3D
var _hammer: Node3D
var _lever: Node3D
var _lungs: Array[MeshInstance3D] = []
var _sparks: CPUParticles3D
var _cloud: MeshInstance3D
var _breath := 0.0
var _stroke := 0.0
var _last_blow := 9.0
var _beat := 0.0
var _swing: Tween
var _moving: Tween
var _busy := false
var _flicker := 0.0
var _wind := 0.0


func _ready() -> void:
	remember()
	_build_fire()
	_build_bellows()
	_build_iron()
	_station = station("Work at the anvil", KEYS[Step.RODS], Vector3(0.75, 0.5, 0.35), ANVIL + Vector3(0, -0.02, 0.1), Vector3(-0.08, 1.7, 2.62), Vector3(-0.02, 0.88, 1.2))
	_station.field_of_view = 66.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_on_began)
	_station.finished.connect(func() -> void: _to_fire(false))
	handle("Work the bellows", Vector3(0.3, 0.9, 0.35), LUNGS + Vector3(-0.1, 0.25, 0.78), func(_player: Player) -> void: _pump())
	handle("Try the water", Vector3(0.6, 0.25, 0.6), TUB, func(_player: Player) -> void:
		sound("moby_craft_dip", TUB, -6.0)
		Captions.say(self, "Cold, and it tastes of iron. Plain water."))
	handle("Look in the bag", Vector3(0.36, 0.3, 0.36), Vector3(-1.15, 0.6, 1.42), func(_player: Player) -> void:
		sound("moby_craft_nails", Vector3(-1.15, 0.6, 1.42), -6.0)
		Captions.say(self, "Nail-stubs, from the steel shoes of racing horses. The best and stubbornest stuff there is."))
	handle("Rattle the tongs", Vector3(0.16, 0.8, 1.2), Vector3(1.5, 1.5, 1.8), func(_player: Player) -> void: sound("moby_craft_tongs", Vector3(1.5, 1.4, 1.8), -8.0))
	MobyCraft.only_near(self, 15.0, func(near: bool) -> void: _roar.playing = near)
	_show()


func _build_fire() -> void:
	_coals = ShaderMaterial.new()
	_coals.shader = preload("res://game/props/moby/craft_coals.gdshader")
	var bed := BowlingAssembly.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = 113
	for i: int in 90:
		var at := Vector2.from_angle(dice.randf() * TAU) * sqrt(dice.randf())
		var high := 0.09 * (1.0 - at.length_squared()) * dice.randf_range(0.6, 1.0)
		bed.ball(Vector3(dice.randf_range(0.06, 0.12), dice.randf_range(0.05, 0.075), dice.randf_range(0.06, 0.1)), Vector3(at.x * 0.56, high, at.y * 0.32), "#ffffff", Vector3(dice.randf() * 40, dice.randf() * 180, 0), 6)
	var coals := part(bed.build(), Vector3(0, 0.83, 0.02))
	coals.material_override = _coals
	coals.name = "Coals"
	_flames = HotelFlames.lay(self, Vector3(0, 0.86, 0.02), Vector2(0.62, 0.5))
	_light = lamp(Vector3(0, 1.4, 1.15), MobyCraft.FIRE_LIGHT, 1.0, 5.5)
	_roar = loop("loop_moby_craft_fire", Vector3(0, 0.9, 0), -12.0, 14.0)


func _build_bellows() -> void:
	# Two leather lungs between boards. The lower breathes in, the upper out.
	for i: int in 2:
		var made := BowlingAssembly.new()
		var pear := PackedVector2Array()
		for k: int in 17:
			var angle := TAU * k / 16.0
			pear.append(Vector2(sin(angle) * (0.24 - 0.05 * cos(angle)), cos(angle) * 0.46))
		made.prism(pear, 0.03, Vector3(0, 0, 0), MobyCraft.OAK, Vector3(90, 0, 0))
		for k: int in 4:
			var fold := PackedVector2Array()
			for point: Vector2 in pear:
				fold.append(point * (0.98 - 0.09 * (k % 2)))
			made.prism(fold, 0.055, Vector3(0, -0.045 - 0.05 * k, 0), MobyCraft.LEATHER, Vector3(90, 0, 0))
		var lung := part(made.build(), LUNGS + Vector3(0, -0.02 - 0.22 * i, 0))
		lung.name = "Lung%d" % i
		_lungs.append(lung)
	var pipe := BowlingAssembly.new()
	pipe.tube([Vector3(1.2, 0.8, -0.36), Vector3(0.95, 0.8, -0.38), Vector3(0.66, 0.92, -0.36)], 0.04, MobyCraft.IRON, 10)
	part(pipe.build(), Vector3.ZERO)
	_lever = pivot(LUNGS + Vector3(0, 0.52, 0.25))
	var beam := BowlingAssembly.new()
	beam.tube([Vector3(0, 0, -0.6), Vector3(0, 0.02, 0.0), Vector3(-0.1, 0.0, 0.62)], 0.022, MobyCraft.OAK, 7)
	beam.tube([Vector3(-0.1, 0, 0.6), Vector3(-0.1, -0.4, 0.6)], 0.009, MobyCraft.ROPE, 6)
	beam.cylinder(0.018, 0.16, Vector3(-0.1, -0.42, 0.6), MobyCraft.OAK, Vector3(0, 0, 90), 8)
	beam.tube([Vector3(0, 0, -0.55), Vector3(0, -0.5, -0.55)], 0.009, MobyCraft.ROPE, 6)
	part(beam.build(), Vector3.ZERO, _lever)


func _build_iron() -> void:
	_iron = ShaderMaterial.new()
	_iron.shader = preload("res://game/props/moby/craft_iron.gdshader")
	_piece = pivot(ANVIL)
	_rod = part(_rod_mesh([Vector2.ZERO], 0.0085), Vector3.ZERO, _piece)
	var ring: Array[Vector2] = []
	for i: int in 9:
		ring.append(Vector2.from_angle(TAU * i / 9.0) * 0.0195)
	for i: int in 3:
		ring.append(Vector2.from_angle(TAU * i / 3.0) * 0.0075)
	_bundle = part(_rod_mesh(ring, 0.0066), Vector3.ZERO, _piece)
	for node: MeshInstance3D in [_rod, _bundle]:
		node.material_override = _iron
		node.visibility_range_end = 0.0
	_head = pivot(Vector3(0.42, 0, 0), _piece)
	var barbs := part(Shapes.prism(_arrow(), 0.012, _iron), Vector3.ZERO, _head)
	barbs.rotation = Vector3(PI / 2.0, 0, 0)
	barbs.material_override = _iron
	for i: int in RODS:
		var made := part(_rod.mesh, ANVIL + Vector3(-0.02 + 0.006 * (i % 3), -0.245 + 0.017 * floori(i / 6.0), 0.17 + 0.0175 * (i % 6)))
		made.material_override = Blocks.paint(MobyCraft.IRON)
		_pile.append(made)
	# A shelf on the anvil's log for the finished rods
	var shelf := BowlingAssembly.new()
	shelf.box(Vector3(0.56, 0.02, 0.15), Vector3(0, -0.265, 0.215), MobyCraft.OAK)
	shelf.box(Vector3(0.03, 0.08, 0.1), Vector3(-0.2, -0.31, 0.2), MobyCraft.OAK)
	shelf.box(Vector3(0.03, 0.08, 0.1), Vector3(0.2, -0.31, 0.2), MobyCraft.OAK)
	part(shelf.build(), ANVIL)
	_razors = pivot(ANVIL + Vector3(-0.17, -0.24, 0.23))
	for i: int in 2:
		var razor := BowlingAssembly.new()
		razor.box(Vector3(0.075, 0.003, 0.018), Vector3(0.04, 0, 0), MobyCraft.STEEL)
		razor.box(Vector3(0.09, 0.008, 0.012), Vector3(-0.045, 0, 0), MobyCraft.BONE)
		part(razor.build(), Vector3(0.14 * i, 0, 0.03 * i), _razors).rotation.y = 0.3 + 0.4 * i
	_hammer = pivot(ANVIL + Vector3(0.3, 0.02, 0.2))
	var hammer := BowlingAssembly.new()
	hammer.cylinder(0.013, 0.34, Vector3(0, 0, 0.13), MobyCraft.PINE, Vector3(90, 0, 0), 10)
	hammer.box(Vector3(0.045, 0.1, 0.045), Vector3(0, 0, -0.04), MobyCraft.IRON)
	hammer.prism(PackedVector2Array([Vector2(-0.022, 0), Vector2(0.022, 0), Vector2(0.006, 0.04), Vector2(-0.006, 0.04)]), 0.045, Vector3(0, 0.05, -0.04), MobyCraft.IRON)
	part(hammer.build(), Vector3.ZERO, _hammer)
	_finished = part(harpoon_mesh(), ANVIL + Vector3(-0.95, 0.03, 0.0))
	_finished.rotation = Vector3(0, 0, -PI / 2.0)
	_sparks = MobyCraft.bits(self, ANVIL + Vector3(0, 0.02, 0), Vector3(0, 0.7, 0.5), 26, Vector3(0.003, 0.016, 0.003), Color(1, 0.6, 0.2), 3.4, 4.0, 0.55)
	_cloud = MobyCraft.steam(self, TUB + Vector3(0, 0.02, 0), 0.9, 1.5, 0.0)


## Round bars side by side along X, cut fine enough to be wound.
static func _rod_mesh(middles: Array[Vector2], radius: float) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for middle: Vector2 in middles:
		var path := PackedVector3Array()
		for i: int in 33:
			path.append(Vector3(lerpf(-0.25, 0.25, i / 32.0), middle.x, middle.y))
		tool.append_from(Shapes.tube(path, radius, null, 7), 0, Transform3D.IDENTITY)
	return tool.commit()


## The outline of the barbs, pointing along +X with its foot at 0.
static func _arrow() -> PackedVector2Array:
	return PackedVector2Array([Vector2(-0.02, -0.008), Vector2(0.03, -0.01), Vector2(-0.025, -0.062), Vector2(-0.012, -0.066), Vector2(0.08, -0.028), Vector2(0.17, 0),
			Vector2(0.08, 0.028), Vector2(-0.012, 0.066), Vector2(-0.025, 0.062), Vector2(0.03, 0.01), Vector2(-0.02, 0.008)])


## The harpoon, 2.3 m long, standing on the end of its pole.
static func harpoon_mesh() -> Mesh:
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0, 0), Vector2(0.017, 0), Vector2(0.021, 0.02), Vector2(0.019, 0.5), Vector2(0.021, 0.9), Vector2(0.018, 1.36)], Vector3.ZERO, MobyCraft.HICKORY, Vector3.ZERO, 10)
	for i: int in 5: # Knots in the bark
		made.ball(Vector3(0.018, 0.03, 0.014), Vector3(sin(i * 2.3) * 0.017, 0.2 + 0.23 * i, cos(i * 2.3) * 0.017), MobyCraft.HICKORY, Vector3.ZERO, 6)
	made.lathe([Vector2(0.021, 0), Vector2(0.025, 0.01), Vector2(0.022, 0.09), Vector2(0.011, 0.17)], Vector3(0, 1.32, 0), MobyCraft.IRON, Vector3.ZERO, 12)
	var strands: Array[Vector3] = []
	for i: int in 60: # The shank still shows how it was wound
		strands.append(Vector3(sin(i * 0.75) * 0.0035, 1.48 + 0.0108 * i, cos(i * 0.75) * 0.0035))
	made.tube(strands, 0.0075, MobyCraft.IRON, 6)
	made.prism(_arrow(), 0.011, Vector3(0, 2.13, 0), MobyCraft.STEEL, Vector3(0, 0, 90))
	for i: int in 9: # Seizings of twine around the socket and halfway down
		made.cylinder(0.026, 0.006, Vector3(0, 1.31 + 0.0085 * i, 0), MobyCraft.ROPE, Vector3.ZERO, 10)
		if i < 5:
			made.cylinder(0.0235, 0.006, Vector3(0, 0.7 + 0.0085 * i, 0), MobyCraft.ROPE, Vector3.ZERO, 10)
	made.tube([Vector3(0.024, 1.36, 0), Vector3(0.03, 1.2, 0.008), Vector3(0.026, 1.0, 0.012), Vector3(0.028, 0.82, 0.006), Vector3(0.024, 0.72, 0), Vector3(0.05, 0.6, 0.02), Vector3(0.03, 0.42, 0.035), Vector3(0.045, 0.3, 0.01)], 0.0065, MobyCraft.ROPE, 6)
	return made.build()


## The harpoon to carry, held low with its point ahead.
static func harpoon() -> Held:
	var made := MobyCraft.held(&"craft_harpoon", "Your harpoon", harpoon_mesh(), Transform3D(Basis.from_euler(Vector3(-1.38, -0.12, 0)), Vector3(0.24, -0.34, 0.75)))
	made.size = Vector3(0.12, 2.3, 0.12)
	made.mass = 3.0
	made.verb = "Heft"
	made.on_use = func(player: Player) -> void:
		var tween := made.create_tween().set_trans(Tween.TRANS_SINE)
		tween.tween_property(made, "rotation:x", made.pose.basis.get_euler().x + 0.16, 0.18)
		tween.tween_property(made, "rotation:x", made.pose.basis.get_euler().x, 0.4)
		Sounds.play(player.camera, "moby_craft_heft", Vector3(0.2, -0.3, -0.5), -10.0)
	return made


func capture() -> Dictionary:
	return {"step": step, "rods": rods, "work": work, "flawed": _flawed}


func restore(state: Dictionary) -> void:
	step = clampi(int(state.get("step", 0)), 0, Step.DONE) as Step
	rods = int(state.get("rods", 0))
	work = float(state.get("work", 0.0))
	_flawed = bool(state.get("flawed", false))
	_show()


func _on_began() -> void:
	_beat = 0.0
	_last_blow = 9.0
	_tell()


func _tell() -> void:
	_station.say_hint(KEYS.get(step, KEYS[Step.RODS]) as String)
	if TELL.has(step):
		Captions.say(self, TELL[step], 4.0)


func _on_pressed(event: InputEvent) -> void:
	if _busy:
		return
	if event.is_action_pressed(&"fire"):
		match step:
			Step.SEIZE:
				_seize()
			Step.DONE:
				_take()
			_:
				_strike()
	elif event.is_action_pressed(&"back") and not in_fire:
		_plunge()


func _process(delta: float) -> void:
	_flicker += delta
	_last_blow += delta
	blast = maxf(blast - delta / 2.2, 0.0)
	var using := _station.in_use()
	if using and not _busy and step < Step.SEIZE:
		var stick := _station.stick()
		_to_fire(stick.y < -0.5)
		if in_fire and _breath <= 0.0:
			_pump()
		if step == Step.TWIST and not in_fire and stick.x > 0.4:
			_wind_iron(delta)
	_breath -= delta
	if in_fire:
		heat = minf(heat + delta / HEATS * (0.35 + blast), 1.0)
	else:
		heat = maxf(heat - delta / COOLS, 0.0)
	_stroke = move_toward(_stroke, 0.0, delta * 1.4)
	var full := sin(clampf(_stroke, 0.0, 1.0) * PI)
	_lungs[0].scale.y = 1.0 + 0.35 * blast
	_lungs[1].position.y = LUNGS.y - 0.24 - 0.12 * full
	_lever.rotation.x = 0.24 * full
	_coals.set_shader_parameter(&"blast", blast)
	for look: ShaderMaterial in _flames:
		look.set_shader_parameter(&"strength", 0.32 + 0.75 * blast)
	_light.light_energy = (0.75 + 1.7 * blast) * (0.92 + 0.05 * sin(_flicker * 11.0) + 0.04 * sin(_flicker * 27.0))
	_roar.volume_db = lerpf(-15.0, -5.0, blast)
	_iron.set_shader_parameter(&"heat", heat)


func _pump() -> void:
	_breath = 0.85
	_stroke = 1.0
	blast = minf(blast + 0.42, 1.0)
	sound("moby_craft_bellows", LUNGS, -5.0, randf_range(0.94, 1.05))


func _to_fire(now: bool) -> void:
	if now == in_fire:
		return
	in_fire = now
	sound("moby_craft_tongs", FIRE if now else ANVIL, -13.0, randf_range(0.95, 1.1))
	if _moving != null:
		_moving.kill()
	_moving = create_tween().set_trans(Tween.TRANS_SINE)
	_moving.tween_property(_piece, "position", (FIRE + ANVIL) / 2.0 + Vector3(0, 0.12, 0), 0.16)
	_moving.tween_property(_piece, "position", FIRE if now else ANVIL, 0.16)


func _strike() -> void:
	if in_fire or step == Step.TEMPER or step == Step.TWIST:
		return
	var gap := _last_blow
	_last_blow = 0.0
	# Even blows do more. The gap only has to be about as long as the last one.
	var even := _beat > 0.0 and absf(gap - _beat) < 0.3 * _beat and gap < 1.3
	_beat = gap if gap < 1.3 else 0.0
	_swing_hammer()
	if heat < HOT:
		sound("moby_craft_dull", ANVIL, -4.0, randf_range(0.95, 1.05))
		Captions.say(self, "It has gone dull. Back in the fire.", 2.0)
		return
	sound("moby_craft_strike_%d" % (randi() % 3), ANVIL, -3.0, 1.04 if even else 0.96)
	_sparks.restart()
	work += BLOW[step] * (1.3 if even else 0.85) * (0.7 + 0.5 * heat)
	heat = maxf(heat - 0.012, 0.0)
	if work >= 1.0:
		_advance()
	_show()


func _swing_hammer() -> void:
	if _swing != null:
		_swing.kill()
	var rest := ANVIL + Vector3(0.3, 0.02, 0.2)
	_hammer.position = ANVIL + Vector3(0.02, 0.06, 0.05)
	_hammer.rotation = Vector3(0.05, 0.25, 0)
	_swing = create_tween()
	_swing.tween_property(_hammer, "position", ANVIL + Vector3(0.04, 0.3, 0.09), 0.16).set_ease(Tween.EASE_OUT)
	_swing.parallel().tween_property(_hammer, "rotation:x", 0.85, 0.16)
	_swing.tween_interval(0.7)
	_swing.tween_property(_hammer, "position", rest, 0.3)
	_swing.parallel().tween_property(_hammer, "rotation", Vector3.ZERO, 0.3)


func _wind_iron(delta: float) -> void:
	if heat < HOT:
		if _wind <= 0.0:
			Captions.say(self, "It won't wind cold. Back in the fire.", 2.0)
			_wind = 2.0
		_wind -= delta
		return
	work += delta * 0.22
	_wind -= delta
	if _wind <= 0.0:
		_wind = 0.5
		sound("moby_craft_wind", ANVIL, -8.0, 0.85 + 0.3 * work)
	if work >= 1.0:
		_wind = 0.0
		_advance()
	_show()


func _advance() -> void:
	work = 0.0
	if step == Step.RODS:
		rods += 1
		sound("moby_craft_rod", ANVIL, -6.0, randf_range(0.95, 1.08))
		if rods < RODS:
			return
		if not _flawed: # So Ahab found, when he tried them one by one.
			_flawed = true
			rods -= 1
			Captions.say(self, "“A flaw!” Twelve rods, and the last is never right the first time. Work that one over again.", 4.5)
			return
	step = (step + 1) as Step
	heat = minf(heat, 0.3) if step == Step.TWIST else heat
	_tell()


func _plunge() -> void:
	if step != Step.TEMPER:
		sound("moby_craft_dip", TUB, -8.0)
		Captions.say(self, "Not yet. The water comes last.", 2.0)
		return
	if heat < 0.45:
		Captions.say(self, "It wants a cherry heat first.", 2.0)
		return
	_busy = true
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_piece, "position", TUB + Vector3(0, 0.45, 0), 0.3)
	tween.parallel().tween_property(_piece, "rotation:z", -1.25, 0.3)
	tween.tween_property(_piece, "position", TUB + Vector3(-0.05, -0.05, 0), 0.18)
	tween.tween_callback(func() -> void:
		sound("moby_craft_quench", TUB, 0.0)
		_steam(1.0))
	tween.tween_property(self, "heat", 0.0, 1.2)
	tween.tween_callback(func() -> void: Captions.say(self, "Tempered in plain water. Nobody was asked for anything else.", 4.5))
	tween.tween_property(_piece, "position", ANVIL, 0.5)
	tween.parallel().tween_property(_piece, "rotation:z", 0.0, 0.5)
	tween.tween_callback(func() -> void:
		_busy = false
		step = Step.SEIZE
		_station.say_hint(KEYS[step])
		_show())


func _steam(amount: float) -> void:
	var paint := (_cloud.mesh as QuadMesh).material as ShaderMaterial
	create_tween().tween_method(func(now: float) -> void: paint.set_shader_parameter(&"strength", now), amount, 0.0, 4.5)


func _seize() -> void:
	step = Step.DONE
	sound("moby_craft_rope", ANVIL, -4.0)
	sound("moby_craft_knock", ANVIL, -4.0)
	Captions.say(self, "A hickory pole with the bark still on it, and new tow-line, woven around the socket.", 4.0)
	_station.say_hint(KEYS[step])
	Pequod.enter.call_deferred(self, "harpoon")
	_show()


func _take() -> void:
	var player := _station.player
	step = Step.RODS
	rods = 0
	work = 0.0
	heat = 0.0
	_flawed = false
	_show()
	_station.leave()
	sound("moby_craft_heft", ANVIL, -6.0)
	var ship := Pequod.of(self)
	if ship != null:
		ship.memory["craft_harpoon"] = true
	Hands.of(player).take(harpoon())


func _show() -> void:
	_rod.visible = step == Step.RODS
	_rod.scale = Vector3(0.45 + 0.55 * work, 1.5 - 0.5 * work, 1.5 - 0.5 * work)
	_bundle.visible = step > Step.RODS and step < Step.DONE
	for i: int in RODS:
		_pile[i].visible = step == Step.RODS and i < rods
	_razors.visible = step < Step.BARBS or step == Step.DONE
	_head.visible = step >= Step.BARBS and step < Step.DONE
	_head.scale = Vector3.ONE * (0.4 + 0.6 * work if step == Step.BARBS else 1.0)
	_finished.visible = step == Step.DONE
	_iron.set_shader_parameter(&"twist", 0.0 if step < Step.TWIST else (3.0 * work if step == Step.TWIST else 3.0))
	_iron.set_shader_parameter(&"weld", 0.0 if step < Step.WELD else (work if step == Step.WELD else 1.0))
	_iron.set_shader_parameter(&"stretch", 1.0 if step < Step.DRAW else (1.0 + 0.68 * work if step == Step.DRAW else 1.68))
	_station.prompt = "Take your harpoon" if step == Step.DONE else "Work at the anvil"
