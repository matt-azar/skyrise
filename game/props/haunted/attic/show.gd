class_name HauntedPaperShow
extends HauntedAtticProp
## The House That Went Up: a clockwork play in six scenes with paper scenery.
## The crank runs it from the beginning. The desk works it by hand.
##
## The origin is on the ground at the middle of the front, and the seats are
## toward +Z. It tells the house "show" {"on"} and "show_scene" {"scene"}.

const FLOOR := 1.0
const SCENES := 6
const HIDDEN := -1.45
const STEPS := 14.0 # Clockwork moves in small jerks.

var scene := -1 ## Counting from 0, or -1 when nothing is set.
var is_playing := false
var curtain := 0.0 ## How far open, from 0 to 1.
var is_moonlit := true

var _pieces: Dictionary[String, Node3D] = {}
var _wanted: Dictionary[String, Vector3] = {}
var _drapes: Array[Node3D] = []
var _open := 0.0
var _voice: Voice
var _organ: AudioStreamPlayer3D
var _foot: OmniLight3D
var _foot_on := true
var _flames: Array[HauntedFlame] = []
var _moon: StandardMaterial3D
var _crank: Node3D
var _clock := 0.0
var _own := 0.0
var _rest := 0.0
var _flash := 0.0
var _curtain_lever: Interactable
var _levers: Array[Node3D] = []


func _ready() -> void:
	_build_paper()
	_build_drapes()
	_build_desk()
	_voice = Voice.add_to(self, Vector3(0, 1.8, 0.2), 2.0)
	_voice.earshot = 12.0
	_organ = loop("loop_haunted_attic_organ", Vector3(-1.9, 1.0, -0.2), -12.0, 24.0)
	_foot = lamp(Vector3(0, FLOOR + 0.25, 0.12), Color("ffc078"), 1.1, 2.6)
	for i: int in 5: # Footlights, in tin shells.
		var x := -1.0 + i * 0.5
		lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.055, 0.02), Vector2(0, 0.02)], Vector3(x, FLOOR + 0.02, 0.1), "haunted_brass")
		_flames.append(HauntedFlame.add_to(self, Vector3(x, FLOOR + 0.04, 0.1), 1.1))
	_crank = pivot(Vector3(-1.95, 1.0, 0.09))
	tube([Vector3.ZERO, Vector3(0, 0, 0.09), Vector3(0, -0.2, 0.11)], 0.014, "haunted_iron", _crank)
	cylinder(0.02, 0.12, Vector3(0, -0.2, 0.17), "haunted_wood", _crank).rotation.x = PI / 2.0
	handle("Wind up the show", Vector3(0.44, 0.56, 0.3), Vector3(-1.95, 0.96, 0.14), func(_by: Player) -> void: play())
	words("THE HOUSE THAT WENT UP", 0.13, Vector3(0, 2.62, 0.075), Color("e8c98a"), "deco")
	_set_scene(-1)
	_lay(1.0)
	_show_drapes()
	set_process(false)


# --- The paper


func _build_paper() -> void:
	_moon = paint(Color("f6ecd0"), 1.4)
	var moon := _piece("moon", -0.78)
	part(HauntedShapes.prism(_disc(0.17, 40), 0.004, _moon), Vector3.ZERO, moon)
	var hills := _piece("hills", -0.7)
	_cut([[-1.4, 0], [1.4, 0], [1.4, 0.32], [0.9, 0.42], [0.4, 0.3], [-0.2, 0.36], [-0.7, 0.5], [-1.1, 0.36], [-1.4, 0.4]], "#2c3440 r1", hills)
	for i: int in 3: # Trees with no leaves.
		var x := -1.05 + i * 0.95
		_cut([[x - 0.02, 0.3], [x + 0.02, 0.3], [x + 0.012, 0.62], [x + 0.12, 0.8], [x + 0.01, 0.7], [x, 0.9], [x - 0.012, 0.72], [x - 0.13, 0.84], [x - 0.012, 0.6]], "#1c2028 r1", hills)
	# The house, with lit windows.
	var home := _piece("house", -0.45)
	_cut([[-0.36, 0], [0.36, 0], [0.36, 0.44], [0.42, 0.44], [0.24, 0.68], [0.12, 0.68], [0.12, 0.78], [0.05, 0.92], [-0.02, 0.78], [-0.02, 0.68], [-0.24, 0.68], [-0.42, 0.44], [-0.36, 0.44]], "#6b6a72 r1", home)
	_cut([[-0.44, 0.43], [0.44, 0.43], [0.25, 0.69], [-0.25, 0.69]], "#34303a r1", home, 0.006)
	_cut([[-0.055, 0], [0.055, 0], [0.055, 0.19], [0, 0.22], [-0.055, 0.19]], "#2a1a1c r1", home, 0.007)
	for spot: Array in [[-0.25, 0.09], [0.17, 0.09], [-0.25, 0.27], [-0.04, 0.27], [0.17, 0.27], [-0.03, 0.5]]:
		_cut([[spot[0], spot[1]], [spot[0] + 0.08, spot[1]], [spot[0] + 0.08, spot[1] + 0.12], [spot[0], spot[1] + 0.12]], "#ffc56a g1.3", home, 0.009)
	# The tower comes in three slabs, one behind another.
	for i: int in 3:
		var slab := _piece("tower%d" % i, -0.56 - i * 0.04)
		var wide := 0.62 - i * 0.12
		_cut([[-wide, 0], [wide, 0], [wide, 1.1 + i * 0.12], [-wide, 1.1 + i * 0.12]], ["#4a5262 r1", "#3e4656 r1", "#343b4a r1"][i], slab)
		for row: int in 6:
			for column: int in 7 - i:
				if (row * 3 + column * 5 + i) % 4 != 0:
					var x := -wide + 0.08 + column * (wide * 2.0 - 0.12) / (7 - i)
					_cut([[x, 0.1 + row * 0.17], [x + 0.06, 0.1 + row * 0.17], [x + 0.06, 0.2 + row * 0.17], [x, 0.2 + row * 0.17]], "#ffd890 g0.5" if (row + column * 3) % 5 == 0 else "#232936 r1", slab, 0.006)
	# Under the house, floors are slid in like drawers.
	var ledge := _piece("ledge", -0.42)
	_cut([[-0.7, -1.2], [0.7, -1.2], [0.7, 0], [-0.7, 0]], "#586070 r1", ledge)
	for i: int in 6:
		_cut([[-0.72, -0.2 * i - 0.03], [0.72, -0.2 * i - 0.03], [0.72, -0.2 * i], [-0.72, -0.2 * i]], "#8a90a0 r1", ledge, 0.006)
	_man(_piece("josiah", -0.3), "#17151b r1", true)
	_lady(_piece("adelaide", -0.26), "#4a2038 r1")
	for i: int in 3:
		_man(_piece("gent%d" % i, -0.2 - i * 0.03), ["#5a4a34 r1", "#4c4238 r1", "#62503a r1"][i], false)
	var deed := _piece("deed", -0.14)
	_cut([[-0.1, 0], [0.1, 0], [0.1, 0.26], [-0.1, 0.26]], "#f0e6cc r1", deed)
	words("SELL", 0.07, Vector3(0, 0.17, 0.006), Color("7a1c1c"), "deco", deed)
	for i: int in 5: # The family, going up.
		var soul := _piece("soul%d" % i, -0.36 - i * 0.02)
		_cut([[-0.09, 0.02], [-0.03, 0.06], [0.02, 0], [0.09, 0.05], [0.07, 0.25], [0.045, 0.36], [0, 0.4], [-0.045, 0.36], [-0.07, 0.25]], "#e6ecec r1 g0.25", soul)
		for side: float in [-1.0, 1.0]:
			_cut([[side * 0.02 - 0.008, 0.29], [side * 0.02 + 0.008, 0.29], [side * 0.02 + 0.008, 0.315], [side * 0.02 - 0.008, 0.315]], "#20262c r1", soul, 0.006)
	# The last scene is this room: a small stage, and somebody on a bench.
	var room := _piece("attic", -0.5)
	_cut([[-1.2, 0], [1.2, 0], [1.2, 0.8], [0.7, 1.2], [-0.7, 1.2], [-1.2, 0.8]], "#4a3a2c r1", room)
	_cut([[-0.4, 0.3], [0.4, 0.3], [0.4, 0.8], [-0.4, 0.8]], "#e8b060 g0.7", room, 0.006)
	_cut([[-0.46, 0.2], [0.46, 0.2], [0.46, 0.32], [-0.46, 0.32]], "#6a1c28 r1", room, 0.008)
	for side: float in [-1.0, 1.0]:
		_cut([[side * 0.46, 0.3], [side * 0.3, 0.3], [side * 0.34, 0.84], [side * 0.46, 0.84]], "#6a1c28 r1", room, 0.009)
	var you := _piece("you", -0.3)
	_cut([[-0.34, 0], [0.34, 0], [0.34, 0.1], [-0.34, 0.1]], "#2c2018 r1", you)
	_cut([[-0.11, 0.1], [0.11, 0.1], [0.12, 0.26], [0.05, 0.34], [-0.05, 0.34], [-0.12, 0.26]], "#23262e r1", you, 0.004)
	part(HauntedShapes.prism(_disc(0.062, 20), 0.006, Blocks.material("#2e241c r1")), Vector3(0, 0.4, 0.004), you)
	var crowd := _piece("crowd", -0.12)
	for i: int in 7:
		var x := -1.05 + i * 0.35
		_cut([[x - 0.12, 0], [x + 0.12, 0], [x + 0.11, 0.16 + 0.05 * (i % 2)], [x + 0.04, 0.24 + 0.05 * (i % 2)], [x - 0.04, 0.24 + 0.05 * (i % 2)], [x - 0.11, 0.16 + 0.05 * (i % 2)]], "#dfe6e6 r1 g0.2", crowd)
		part(HauntedShapes.prism(_disc(0.055, 18), 0.006, Blocks.material("#dfe6e6 r1 g0.2")), Vector3(x, 0.3 + 0.05 * (i % 2), 0.002), crowd)


func _piece(id: String, depth: float) -> Node3D:
	var made := pivot(Vector3(0, FLOOR + HIDDEN, depth))
	_pieces[id] = made
	_wanted[id] = Vector3(0, HIDDEN, 0)
	return made


func _cut(points: Array, color: String, parent: Node3D, forward := 0.0) -> void:
	var outline := PackedVector2Array()
	for point: Array in points:
		outline.append(Vector2(point[0], point[1]))
	part(HauntedShapes.prism(outline, 0.005, Blocks.material(color)), Vector3(0, 0, forward), parent)


static func _disc(out: float, sides: int) -> PackedVector2Array:
	var outline := PackedVector2Array()
	for i: int in sides:
		outline.append(Vector2(cos(TAU * i / sides), sin(TAU * i / sides)) * out)
	return outline


func _man(who: Node3D, coat: String, tall: bool) -> void:
	_cut([[-0.06, 0], [-0.015, 0], [0, 0.17], [0.015, 0], [0.06, 0], [0.085, 0.3], [0.05, 0.42], [-0.05, 0.42], [-0.085, 0.3]], coat, who)
	part(HauntedShapes.prism(_disc(0.044, 18), 0.005, Blocks.material("#e2c8a4 r1")), Vector3(0, 0.465, 0.002), who)
	if tall:
		_cut([[-0.075, 0.495], [0.075, 0.495], [0.075, 0.507], [0.046, 0.507], [0.05, 0.62], [-0.05, 0.62], [-0.046, 0.507], [-0.075, 0.507]], "#0e0d11 r1", who, 0.004)
	else:
		_cut([[-0.07, 0.495], [0.07, 0.495], [0.05, 0.51], [0.035, 0.555], [-0.035, 0.555], [-0.05, 0.51]], "#2a2018 r1", who, 0.004)
	_cut([[-0.03, 0.44], [0.03, 0.44], [0.0, 0.455]], "#2a1c14 r1", who, 0.005) # A mustache.


func _lady(who: Node3D, gown: String) -> void:
	_cut([[-0.13, 0], [0.13, 0], [0.04, 0.27], [0.06, 0.39], [0.03, 0.42], [-0.03, 0.42], [-0.06, 0.39], [-0.04, 0.27]], gown, who)
	part(HauntedShapes.prism(_disc(0.04, 18), 0.005, Blocks.material("#e8d0b0 r1")), Vector3(0, 0.46, 0.002), who)
	_cut([[-0.05, 0.46], [-0.045, 0.51], [0, 0.535], [0.045, 0.51], [0.05, 0.46], [0.03, 0.49], [-0.03, 0.49]], "#33221a r1", who, 0.004)
	_cut([[0.05, 0.3], [0.13, 0.36], [0.17, 0.35], [0.14, 0.4], [0.17, 0.44], [0.12, 0.42], [0.1, 0.46], [0.1, 0.38], [0.04, 0.33]], "#efe8dc r1", who, 0.006) # Lilies.


## Where everything goes in a scene, `t` seconds in: x, height and lean.
func _plan(which: int, t: float) -> Dictionary[String, Vector3]:
	var on: Dictionary[String, Vector3] = {}
	var sway := sin(t * 2.2)
	if which >= 0 and which < 5:
		on["moon"] = Vector3(0.85 - which * 0.12, 0.85 + which * 0.08, 0)
	match which:
		0:
			on["hills"] = Vector3.ZERO
			on["house"] = Vector3(0.15, 0, 0)
			on["josiah"] = Vector3(lerpf(-1.5, -0.5, smoothstep(2.0, 6.0, t)), absf(sin(t * 5.0)) * 0.015 if t < 6.0 else 0.0, sway * 0.03)
		1:
			on["hills"] = Vector3.ZERO
			on["house"] = Vector3(0.15, 0, 0)
			on["josiah"] = Vector3(-0.72, 0, 0.16 if fmod(t, 4.0) > 3.0 else 0.0)
			on["adelaide"] = Vector3(lerpf(0.0, -0.4, smoothstep(1.0, 3.5, t)), 0, sway * 0.05)
		2:
			on["house"] = Vector3(0.45, 0, 0)
			on["adelaide"] = Vector3(0.35, 0, sin(t * 7.0) * 0.12 if fmod(t, 5.0) > 3.0 else 0.0)
			for i: int in 3:
				on["gent%d" % i] = Vector3(lerpf(-1.7, -0.35 - i * 0.28, smoothstep(0.5 + i * 0.4, 3.5 + i * 0.4, t)), absf(sin(t * 4.0 + i)) * 0.012, 0.0 if t < 9.0 else -0.5)
			on["deed"] = Vector3(lerpf(-1.5, -0.12, smoothstep(2.0, 4.5, t)), 0.3, sway * 0.1)
		3:
			var up := smoothstep(3.0, 11.0, t)
			on["house"] = Vector3(0, up * 0.5, sway * 0.02 * (1.0 - up))
			on["ledge"] = Vector3(0, up * 0.5, 0)
			for i: int in 3:
				on["tower%d" % i] = Vector3([-0.75, 0.75, 0.0][i], lerpf(HIDDEN, -0.15 + i * 0.06, smoothstep(0.5 + i * 1.6, 5.0 + i * 1.6, t)), 0)
		4:
			on["house"] = Vector3(0, 0.36, sway * 0.012)
			on["ledge"] = Vector3(0, 0.36, 0)
			for i: int in 5:
				var rise := smoothstep(1.0 + i * 1.3, 8.0 + i * 1.3, t)
				on["soul%d" % i] = Vector3(-0.6 + i * 0.3 + sin(t + i * 2.0) * 0.06, lerpf(0.1, 1.0 - 0.09 * absf(i - 2), rise), sin(t * 1.3 + i) * 0.12)
		5:
			on["attic"] = Vector3.ZERO
			on["you"] = Vector3(0, 0.0, 0.0)
			on["crowd"] = Vector3(0, lerpf(-0.5, 0.02, smoothstep(5.0, 8.0, t)) + sway * 0.008, 0)
	return on


# --- Curtains, desk and light


func _build_drapes() -> void:
	const FOLDS := 7
	for side: float in [-1.0, 1.0]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i: int in FOLDS * 8 + 1:
			var along := i / (FOLDS * 8.0)
			var angle := along * FOLDS * TAU
			for y: float in [0.0, 1.52]:
				tool.set_normal(Vector3(-cos(angle) * 0.9, 0, 1).normalized())
				tool.set_uv(Vector2(along * 1.3, y))
				tool.add_vertex(Vector3(-side * along * 1.36, y, sin(angle) * 0.02))
		for i: int in FOLDS * 8:
			for index: int in ([0, 1, 2, 2, 1, 3] if side < 0.0 else [0, 2, 1, 2, 3, 1]):
				tool.add_index(i * 2 + index)
		var cloth := tool.commit()
		var both := Blocks.material("haunted_velvet_plum").duplicate() as StandardMaterial3D
		both.cull_mode = BaseMaterial3D.CULL_DISABLED
		cloth.surface_set_material(0, both)
		var drape := pivot(Vector3(side * 1.36, FLOOR + 0.01, -0.02))
		part(cloth, Vector3.ZERO, drape)
		_drapes.append(drape)


func _show_drapes() -> void:
	for drape: Node3D in _drapes:
		drape.scale.x = lerpf(1.0, 0.14, smoothstep(0.0, 1.0, _open))


## The desk's shell is in the prop's data. Its levers are here, facing the stage's side.
func _build_desk() -> void:
	var names: Array[String] = ["Draw the curtain", "Turn down the footlights", "Change the scene", "Shake the thunder sheet", "Dim the moon"]
	for i: int in 5:
		var lever := pivot(Vector3(2.42 + i * 0.2, 0.98, 0.62))
		tube([Vector3.ZERO, Vector3(0, 0.17, 0.02)], 0.009, "haunted_iron", lever)
		ball(0.022, Vector3(0, 0.18, 0.02), ["#7a2430 r0.3", "#d8a040 r0.3", "haunted_bone", "#3a4a5a r0.3", "#e8e0c8 r0.3"][i], lever)
		_levers.append(lever)
		var tag := words(["CURTAIN", "FOOTLIGHTS", "SCENE", "THUNDER", "MOON"][i], 0.022, Vector3(2.42 + i * 0.2, 0.93, 0.812), Color("e8d2a0"), "deco")
		tag.rotation.x = -0.2
		var made := handle(names[i], Vector3(0.17, 0.3, 0.26), Vector3(2.42 + i * 0.2, 1.05, 0.66), func(_by: Player) -> void: _work(i))
		if i == 0:
			_curtain_lever = made


func _work(which: int) -> void:
	var pull := create_tween()
	pull.tween_property(_levers[which], ^"rotation:x", 0.6, 0.12)
	pull.tween_property(_levers[which], ^"rotation:x", 0.0, 0.4)
	sound("haunted_attic_crank", _levers[which].position, -12.0, 1.2)
	match which:
		0:
			set_curtain(curtain < 0.5)
		1:
			set_footlights(not _foot_on)
		2:
			is_playing = false
			_organ.stop()
			_voice.quiet()
			_set_scene((scene + 1) % SCENES)
			if curtain < 0.5:
				set_curtain(true)
		3:
			sound("foley_thunder", Vector3(0, 2.0, -0.4), -2.0, randf_range(0.9, 1.1))
			_flash = 1.0
			set_process(true)
		4:
			is_moonlit = not is_moonlit
			create_tween().tween_property(_moon, ^"emission_energy_multiplier", 1.4 if is_moonlit else 0.03, 0.8)


func set_curtain(now: bool) -> void:
	curtain = 1.0 if now else 0.0
	_curtain_lever.prompt = "Close the curtain" if now else "Open the curtain"
	sound("curtain", Vector3(0, 1.8, 0), -10.0, 0.9)
	set_process(true)


func set_footlights(now: bool) -> void:
	_foot_on = now
	for flame: HauntedFlame in _flames:
		flame.lit = now
	_foot.visible = now


func _set_scene(which: int) -> void:
	scene = which
	_own = 0.0
	if which >= 0:
		sound("haunted_attic_gears", Vector3(0, 0.7, -0.4), -12.0)
		if house() != null:
			house().tell(&"show_scene", {"scene": which + 1})
	set_process(true)


## The whole play, from the beginning. Winding again starts it over.
func play() -> void:
	create_tween().tween_property(_crank, ^"rotation:z", _crank.rotation.z - TAU * 2.0, 1.6).set_trans(Tween.TRANS_SINE)
	sound("haunted_attic_wind", _crank.position, -8.0, 1.2)
	_voice.quiet()
	is_playing = true
	set_footlights(true)
	_organ.pitch_scale = 1.0
	_organ.play()
	_begin_scene(0)
	set_curtain(true)
	Captions.say(self, "Seats, please.")
	fact("haunted_attic_show")
	if house() != null:
		house().tell(&"show", {"on": true})


func _begin_scene(which: int) -> void:
	_set_scene(which)
	_rest = 2.2


func _end() -> void:
	is_playing = false
	_voice.quiet()
	set_curtain(false)
	create_tween().tween_property(_organ, ^"pitch_scale", 0.4, 2.5).finished.connect(_organ.stop)
	sound("haunted_attic_applause", Vector3(0, 1.2, 3.4), -8.0)
	if house() != null:
		house().tell(&"show", {"on": false})


func _process(delta: float) -> void:
	_clock += delta
	_own += delta
	if is_playing:
		if _rest > 0.0:
			_rest -= delta
			if _rest <= 0.0:
				_voice.speak("haunted_attic/show_%d" % (scene + 1))
		elif not _voice.is_speaking():
			_rest -= delta
			if _rest < -3.0:
				if scene + 1 < SCENES:
					_begin_scene(scene + 1)
				else:
					_end()
	if _open != curtain:
		_open = move_toward(_open, curtain, delta / 2.2)
		_show_drapes()
	_flash = move_toward(_flash, 0.0, delta * 2.4)
	_foot.light_energy = 1.1 + _flash * 3.0 * float(randf() > 0.4)
	_lay(delta)
	if not is_playing and curtain < 0.5 and _open <= 0.0 and _flash <= 0.0:
		set_process(false)


## Moves the paper toward its places, in the small jerks of clockwork.
func _lay(delta: float) -> void:
	var plan := _plan(scene, floorf(_own * STEPS) / STEPS)
	for id: String in _pieces:
		var goal: Vector3 = plan.get(id, Vector3(_wanted[id].x, HIDDEN, 0))
		_wanted[id] = _wanted[id].lerp(goal, 1.0 - exp(-delta * 5.0)) if delta < 0.9 else goal
		var piece := _pieces[id]
		piece.position = Vector3(_wanted[id].x, FLOOR + _wanted[id].y, piece.position.z)
		piece.rotation.z = _wanted[id].z
		piece.visible = _wanted[id].y > HIDDEN + 0.05
