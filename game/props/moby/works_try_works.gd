class_name MobyWorksTryWorks
extends Prop
## The try-works: two iron pots in a brick furnace, a cooler and a cask.
##
## Lift the hatch, stoke, fill a pot with bible leaves, wait, skim the fritters (they
## feed the fire), ladle the oil into the cooler, run it into the cask, bung it, and
## put the hatch back. Nothing burns, spoils or runs out.
##
## The origin is on the deck in the middle of the brickwork. +X is forward, where the
## furnace mouths and the wide wooden hearth are.

const POTS: Array[Vector3] = [Vector3(-0.05, 0, -0.5), Vector3(-0.05, 0, 0.5)]
const MOUTHS: Array[Vector3] = [Vector3(1.0, 0.4, -0.5), Vector3(1.0, 0.4, 0.5)]
const COOLER := Vector3(-0.6, 0, 1.55)
const CASK := Vector3(0.42, 0, 1.55)
const BIN := Vector3(1.35, 0, 1.55)
const COVERED := Transform3D(Basis.IDENTITY, Vector3(0.04, 1.26, 0))
const HEARTH := Transform3D(Basis.IDENTITY, Vector3(1.71, 0.045, 0))
const LOW := 0.8 # The oil in a pot that has a little, and in a full one.
const HIGH := 1.03
const LOAD := 0.25 # Oil from one armful of leaves. A pot takes two, and so does the cask.
const COOK := 16.0 # Seconds for a pot over a good fire.
const GAZE := 15.0 # Seconds of looking into the fire.
const REACH_OF_FIRE := 5.2

var covered := true
var lit := false
var fuel := 0.0
var heat := 0.0
var open: Array[bool] = [false, false]
var loads: Array[int] = [0, 0]
var done: Array[float] = [0.0, 0.0]
var oil: Array[float] = [0.0, 0.0]
var cooler := 0.0
var cask := 0.0
var bunged := false
var fritters := 0
var casks := 0 ## Filled since the hatch came off.
var gazing := 0.0
var busy := false

var _hatch: Node3D
var _hatch_handle: Interactable
var _doors: Array[Node3D] = []
var _door_handles: Array[Interactable] = []
var _pot_handles: Array[Interactable] = []
var _cooler_handle: Interactable
var _cask_handle: Interactable
var _bin_handle: Interactable
var _tops: Array[MeshInstance3D] = []
var _oils: Array[ShaderMaterial] = []
var _leaves: Array[MultiMeshInstance3D] = []
var _leaf_looks: Array[ShaderMaterial] = []
var _fires: Array[Node3D] = []
var _flames: Array[ShaderMaterial] = []
var _coals: MeshInstance3D
var _smoke: Array[MeshInstance3D] = []
var _cooler_top: MeshInstance3D
var _stream: MeshInstance3D
var _bung: MeshInstance3D
var _pile: MeshInstance3D
var _ladle: MeshInstance3D
var _skimmer: MeshInstance3D
var _glow: OmniLight3D
var _roar: AudioStreamPlayer3D
var _boil: AudioStreamPlayer3D
var _clock := 0.0
var _check := 0.0
var _rest := 0.0 # Until the fire can turn anyone about again.
var _spit := 0.0


func _ready() -> void:
	remember()
	_build_hatch()
	for i: int in 2:
		_build_pot(i)
		_build_mouth(i)
	_coals = part(MobyWorksMold.new().box(Vector3(0.75, 0.05, 1.7), Vector3.ZERO, "#1a1210 r1").mesh(), Vector3(0.2, 0.25, 0))
	_build_side()
	_glow = lamp(Vector3(1.75, 0.8, 0), Color(1.0, 0.5, 0.2), 0.0, REACH_OF_FIRE + 1.0)
	_glow.hide()
	_roar = loop("loop_moby_works_fire", Vector3(0.8, 0.4, 0), -6.0, 16.0)
	_boil = loop("loop_moby_works_boil", Vector3(0, 1.0, 0), -9.0, 9.0)
	for i: int in 2:
		var sheet := QuadMesh.new()
		sheet.size = Vector2(1.7, 4.3)
		sheet.center_offset = Vector3(0, 2.15, 0)
		var look := ShaderMaterial.new()
		look.shader = load("res://game/props/moby/works_smoke.gdshader") as Shader
		look.set_shader_parameter(&"seed", 3.0 + i * 11.0)
		sheet.material = look
		var smoke := part(sheet, Vector3(-0.8, 1.62, POTS[i].z))
		smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		smoke.hide()
		_smoke.append(smoke)
	_place_hatch()
	_refresh()
	_show(0.0)


# --- Making it

func _build_hatch() -> void:
	var mold := MobyWorksMold.new()
	for i: int in 7:
		mold.box(Vector3(1.3, 0.035, 0.296), Vector3(0, 0.0, -0.9 + i * 0.3), "moby_board_loose")
	for x: float in [-0.52, 0.0, 0.52]:
		mold.box(Vector3(0.1, 0.035, 2.08), Vector3(x, 0.033, 0), "moby_beam_loose")
	for z: float in [-0.75, 0.75]:
		mold.tube([Vector3(0.18, 0.01, z), Vector3(0.21, 0.07, z), Vector3(0.33, 0.07, z), Vector3(0.36, 0.01, z)], 0.013, MobyWorksThings.HEMP, 6)
	_hatch = pivot(Vector3.ZERO)
	part(mold.mesh(), Vector3.ZERO, _hatch)
	_hatch_handle = handle("", Vector3(1.3, 0.1, 2.05), Vector3.ZERO, _on_hatch)


func _build_pot(i: int) -> void:
	var top := part(Shapes.lathe(PackedVector2Array([Vector2(0.435, 0), Vector2(0, 0.0001)]), null, 28), POTS[i] + Vector3(0, LOW, 0))
	var look := ShaderMaterial.new()
	look.shader = load("res://game/props/moby/works_oil.gdshader") as Shader
	top.material_override = look
	_tops.append(top)
	_oils.append(look)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = MobyWorksThings.leaf_mesh(MobyWorksThings.WAX)
	many.instance_count = 26
	for n: int in many.instance_count:
		var angle := n * 2.4
		var out := 0.29 * sqrt((n + 0.5) / many.instance_count)
		many.set_instance_transform(n, Transform3D(Basis.from_euler(Vector3(0.35 * sin(n * 1.9), n * 1.7, 0.35 * cos(n * 2.7))), Vector3(sin(angle) * out, 0.006 + 0.01 * (n % 3), cos(angle) * out)))
		many.set_instance_custom_data(n, Color(fposmod(n * 0.618, 1.0), 0, 0))
	var leaves := MultiMeshInstance3D.new()
	leaves.multimesh = many
	leaves.visibility_range_end = 14.0
	leaves.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	var leaf_look := ShaderMaterial.new()
	leaf_look.shader = load("res://game/props/moby/works_leaves.gdshader") as Shader
	leaves.material_override = leaf_look
	add_child(leaves)
	_leaves.append(leaves)
	_leaf_looks.append(leaf_look)
	_pot_handles.append(handle("", Vector3(0.9, 0.2, 0.9), POTS[i] + Vector3(0, 1.1, 0), _on_pot.bind(i)))


func _build_mouth(i: int) -> void:
	var out := -1.0 if i == 0 else 1.0
	var hinge := pivot(Vector3(1.03, MOUTHS[i].y, MOUTHS[i].z + 0.235 * out))
	var mold := MobyWorksMold.new()
	mold.box(Vector3(0.028, 0.39, 0.455), Vector3(0, 0, -0.2275 * out), MobyWorksThings.IRON)
	mold.box(Vector3(0.012, 0.31, 0.36), Vector3(0.018, 0, -0.2275 * out), "#1d1d1e r0.7 m0.4")
	for y: float in [-0.13, 0.13]:
		mold.box(Vector3(0.016, 0.04, 0.3), Vector3(0.026, y, -0.15 * out), MobyWorksThings.IRON)
		mold.rod(0.02, 0.07, Vector3(0.01, y, 0), MobyWorksThings.IRON, Vector3.ZERO, 8)
	for y: float in [-0.13, 0.13]:
		for z: float in [0.06, 0.24]:
			mold.ball(Vector3(0.012, 0.022, 0.022), Vector3(0.035, y, -z * out), "#3a3b3c r0.4 m0.7", Vector3.ZERO, 6)
	mold.tube([Vector3(0.025, 0.05, -0.38 * out), Vector3(0.065, 0.04, -0.38 * out), Vector3(0.065, -0.04, -0.38 * out), Vector3(0.025, -0.05, -0.38 * out)], 0.008, "#4b4c4d r0.35 m0.8", 6)
	part(mold.mesh(), Vector3.ZERO, hinge)
	_doors.append(hinge)
	_door_handles.append(handle("", Vector3(0.14, 0.46, 0.5), MOUTHS[i] + Vector3(0.06, 0, 0), _on_door.bind(i)))
	var fire := pivot(Vector3(0.45, 0.26, MOUTHS[i].z))
	fire.rotation.y = PI / 2.0
	_flames.append_array(HotelFlames.lay(fire, Vector3.ZERO, Vector2(0.62, 0.5)))
	_fires.append(fire)


func _build_side() -> void:
	# The cooler's oil, its stream into the cask, and the bung.
	_cooler_top = part(Blocks.box_mesh(Vector3(0.86, 0.004, 0.44), "#5f3310 r0.12"), COOLER + Vector3(0, 0.7, 0))
	var still := ShaderMaterial.new()
	still.shader = load("res://game/props/moby/works_oil.gdshader") as Shader
	_cooler_top.material_override = still
	_stream = cylinder(0.011, 0.13, CASK + Vector3(-0.1, 0.73, 0), "#7a4413 r0.1")
	_stream.hide()
	_bung = part(MobyWorksMold.new().rod(0.035, 0.07, Vector3.ZERO, "#8b7550 r0.8", Vector3.ZERO, 10).mesh(), Vector3.ZERO)
	_pile = part(MobyWorksThings.fritters_mesh(), BIN + Vector3(0.0, 0.42, 0.1))
	var ladle := MobyWorksMold.new()
	ladle.lathe([Vector2(0, 0), Vector2(0.05, 0.004), Vector2(0.085, 0.04), Vector2(0.095, 0.085), Vector2(0.09, 0.085), Vector2(0.08, 0.042), Vector2(0.046, 0.01), Vector2(0, 0.007)], Vector3.ZERO, "#8a4a2c r0.35 m0.85", Vector3.ZERO, 14)
	ladle.tube([Vector3(0.09, 0.075, 0), Vector3(0.16, 0.14, 0), Vector3(0.3, 0.2, 0), Vector3(0.95, 0.36, 0)], 0.012, MobyWorksThings.IRON, 6)
	_ladle = part(ladle.mesh(), Vector3.ZERO)
	var skimmer := MobyWorksMold.new()
	skimmer.lathe([Vector2(0, 0), Vector2(0.09, 0.004), Vector2(0.115, 0.025), Vector2(0.108, 0.026), Vector2(0.086, 0.01), Vector2(0, 0.006)], Vector3.ZERO, "#8a4a2c r0.4 m0.8", Vector3.ZERO, 14)
	for n: int in 12:
		skimmer.rod(0.007, 0.012, Vector3(0.062 * sin(n * 2.4) * (0.4 + 0.6 * (n % 2)), 0.006, 0.062 * cos(n * 2.4) * (0.4 + 0.6 * (n % 2))), "#120d0a r1", Vector3.ZERO, 6)
	skimmer.tube([Vector3(0.1, 0.02, 0), Vector3(0.2, 0.09, 0), Vector3(0.95, 0.28, 0)], 0.011, MobyWorksThings.IRON, 6)
	_skimmer = part(skimmer.mesh(), Vector3.ZERO)
	_rest_tools()
	_cooler_handle = handle("", Vector3(0.9, 0.35, 0.5), COOLER + Vector3(0, 1.0, 0), _on_cooler)
	_cask_handle = handle("", Vector3(0.62, 0.75, 0.62), CASK + Vector3(0, 0.36, 0.02), _on_cask)
	_bin_handle = handle("", Vector3(0.7, 0.5, 0.6), BIN + Vector3(0, 0.36, 0), _on_bin)


## Both hang on the brickwork's flank, over the cooler.
func _rest_tools() -> void:
	_ladle.transform = Transform3D(Basis.from_euler(Vector3(PI / 2.0, 0, 0.0)), Vector3(-0.55, 0.98, 1.17))
	_skimmer.transform = Transform3D(Basis.from_euler(Vector3(PI / 2.0, 0, 0.0)), Vector3(-0.55, 0.8, 1.16))


# --- Using it

func _on_hatch(player: Player) -> void:
	if busy:
		return
	if covered:
		covered = false
		casks = 0
		if bunged: # That one has been struck down into the hold.
			bunged = false
			cask = 0.0
		Captions.say(self, "“All ready there? Off hatch, then, and start her.”")
		sound("moby_works_hatch", Vector3(1, 1, 0))
		_move_hatch(HEARTH)
	elif not is_empty():
		Captions.say(self, "There is oil to ladle and cask first.")
	else:
		covered = true
		if lit:
			_put_out()
		for i: int in 2:
			open[i] = false
		_swing_doors()
		sound("moby_works_hatch", Vector3(0, 1, 0))
		_move_hatch(COVERED)
		if casks > 0:
			Pequod.enter(self, "try_works")
			Captions.say(self, "Tried out, stowed down and cleared up. “...the decks never look so white as just after what they call an affair of oil.”")
	_refresh()
	if player != null:
		fact("moby_try_works")


## True if nothing is in the pots or on its way to the cask.
func is_empty() -> bool:
	return loads[0] + loads[1] == 0 and oil[0] + oil[1] <= 0.0 and cooler < LOAD * 0.5 and (cask <= 0.0 or bunged)


func _on_bin(player: Player) -> void:
	var hands := Hands.of(player)
	if hands.item != null and hands.item.id == &"try_fuel":
		if hands.item.title == "Fritters":
			fritters += 1
		hands.discard()
	elif not lit:
		hands.take(MobyWorksThings.make("shavings"))
	elif fritters > 0:
		fritters -= 1
		hands.take(MobyWorksThings.make("fritters"))
	else:
		hands.take(MobyWorksThings.make("cordwood"))
	sound("moby_works_take", BIN, -6.0, 0.8)
	_refresh()


func _on_door(player: Player, i: int) -> void:
	var hands := Hands.of(player)
	if hands.item != null and hands.item.id == &"try_fuel":
		if covered:
			Captions.say(self, "The hatch is still on. “Off hatch, then, and start her.”")
			return
		var title := hands.item.title
		var worth := float(hands.item.data.get("worth", 0.4))
		hands.discard()
		open[i] = true
		_swing_doors()
		stoke(worth)
		if title == "Fritters":
			Captions.say(self, "“...once ignited, the whale supplies his own fuel and burns by his own body.”")
	else:
		open[i] = not open[i]
		_swing_doors()
		sound("moby_works_door", MOUTHS[i], -3.0, 1.0 if open[i] else 0.92)
		if open[i] and not lit and not covered:
			Captions.say(self, "Laid and cold. It wants shavings and a stick or two from the bin.")
	_refresh()


func stoke(worth: float) -> void:
	fuel = minf(fuel + worth, 1.0)
	if lit:
		sound("moby_works_stoke", MOUTHS[0])
	else:
		lit = true
		heat = maxf(heat, 0.08)
		sound("moby_works_light", MOUTHS[0])
		Captions.say(self, "The carpenter's shavings catch at once.")
		_tell()
	_refresh()


func _put_out() -> void:
	lit = false
	fuel = 0.0
	sound("moby_works_water", MOUTHS[0])
	_tell()


func _tell() -> void:
	var ship := Pequod.of(self)
	if ship != null:
		ship.tell(&"fires", {"lit": lit})


func _on_pot(player: Player, i: int) -> void:
	if busy:
		return
	var hands := Hands.of(player)
	if hands.item != null and hands.item.id == &"bible_leaves":
		if loads[i] >= 2 or oil[i] > 0.0:
			Captions.say(self, "This pot has all it will hold.")
			return
		hands.discard()
		done[i] = done[i] * loads[i] / (loads[i] + 1.0)
		loads[i] += 1
		sound("moby_works_drop" if heat > 0.3 else "moby_works_dip", POTS[i] + Vector3.UP)
		if not lit:
			Captions.say(self, "In they go. Now a fire under them.")
	elif loads[i] > 0 and done[i] >= 1.0:
		_use_tool(_skimmer, POTS[i], Vector3(BIN.x, 0.62, BIN.z), "moby_works_skim", func() -> void:
			fritters += loads[i] * 2
			oil[i] = loads[i] * LOAD
			loads[i] = 0
			done[i] = 0.0)
	elif loads[i] > 0:
		Captions.say(self, "They have to try out first. The fire is %s." % ("out" if not lit else "low" if heat < 0.45 else "good"))
	elif oil[i] > 0.0:
		if cooler > LOAD * 3.0:
			Captions.say(self, "The cooler is full. Run some into the cask.")
			return
		_use_tool(_ladle, POTS[i], COOLER + Vector3(0, 1.22, 0), "moby_works_ladle", func() -> void:
			oil[i] = maxf(0.0, oil[i] - LOAD)
			cooler += LOAD)
	else:
		Captions.say(self, "Clean enough to nap in, and men have. It wants bible leaves from the mincer's tub.")
	_refresh()


## Swings a tool over a pot, down into it, across to somewhere and back to its hook.
func _use_tool(tool: Node3D, pot: Vector3, to: Vector3, noise: String, finish: Callable) -> void:
	busy = true
	var home := tool.transform
	var level := Basis.IDENTITY
	var over := Transform3D(level, pot + Vector3(0.05, 1.3, 0))
	var swing := create_tween()
	swing.tween_property(tool, "transform", over, 0.35).set_trans(Tween.TRANS_SINE)
	swing.tween_callback(sound.bind(noise, pot + Vector3.UP, 0.0, 1.0))
	swing.tween_property(tool, "transform", Transform3D(level, pot + Vector3(0.05, HIGH - 0.09, 0)), 0.3).set_trans(Tween.TRANS_SINE)
	swing.tween_property(tool, "transform", over, 0.3).set_trans(Tween.TRANS_SINE)
	swing.tween_property(tool, "transform", Transform3D(level, to), 0.35).set_trans(Tween.TRANS_SINE)
	swing.tween_property(tool, "transform", Transform3D(Basis.from_euler(Vector3(-1.2, 0, 0)), to), 0.3).set_trans(Tween.TRANS_SINE)
	swing.tween_callback(func() -> void:
		finish.call()
		busy = false
		_refresh())
	swing.tween_property(tool, "transform", home, 0.4).set_trans(Tween.TRANS_SINE)


func _on_cooler(_player: Player) -> void:
	if cooler <= 0.0:
		Captions.say(self, "Copper, and empty. The oil stands here until it can be casked.")
	else:
		sound("moby_works_dip", COOLER + Vector3.UP, -6.0)
		Captions.say(self, "A finger in it. “It is sweet as early grass butter in April.”")


func _on_cask(_player: Player) -> void:
	if busy:
		return
	if bunged:
		Captions.say(self, "Full, and bunged. It goes down the hatch when nobody is looking." if not covered else "Full, and bunged. “...every sailor is a cooper.”")
	elif cask >= LOAD * 2.0:
		bunged = true
		casks += 1
		sound("moby_works_hoops", CASK + Vector3.UP * 0.5)
		Captions.say(self, "Rap, rap, rap, all round the hoops. One cask. The hatch can go back on.")
	elif cooler + cask >= LOAD * 2.0:
		_fill()
	else:
		Captions.say(self, "Room for two armfuls of leaves, tried out. It would rather wait than go half full.")
	_refresh()


func _fill() -> void:
	busy = true
	_stream.show()
	sound("moby_works_cask_fill", CASK + Vector3.UP * 0.6)
	var amount := LOAD * 2.0 - cask
	var from_cooler := cooler
	var run := create_tween()
	run.tween_method(func(share: float) -> void:
		cask = LOAD * 2.0 - amount * (1.0 - share)
		cooler = from_cooler - amount * share, 0.0, 1.0, 3.0)
	run.tween_callback(func() -> void:
		cask = LOAD * 2.0
		cooler = 0.0 if from_cooler - amount < 0.01 else from_cooler - amount
		_stream.hide()
		busy = false
		_refresh())


# --- Showing it

func _move_hatch(to: Transform3D) -> void:
	busy = true
	_hatch_handle.enabled = false
	var middle := Transform3D(Basis.from_euler(Vector3(0, 0, -0.9)), Vector3(1.35, 1.45, 0))
	var move := create_tween()
	move.tween_property(_hatch, "transform", middle, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	move.tween_property(_hatch, "transform", to, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	move.tween_callback(func() -> void:
		busy = false
		_place_hatch()
		_refresh())


func _place_hatch() -> void:
	_hatch.transform = COVERED if covered else HEARTH
	_hatch_handle.transform = _hatch.transform
	_hatch_handle.enabled = true


func _swing_doors() -> void:
	for i: int in 2:
		var angle := (2.0 if open[i] else 0.0) * (-1.0 if i == 0 else 1.0)
		create_tween().tween_property(_doors[i], "rotation:y", angle, 0.35).set_trans(Tween.TRANS_SINE)
		_door_handles[i].position = MOUTHS[i] + Vector3(0.06, 0, 0)


func _refresh() -> void:
	_hatch_handle.prompt = "Lift off the hatch" if covered else "Put the hatch back"
	var carrying := Hands.carried(self) if is_inside_tree() else null
	var fuel_in_hand := carrying != null and carrying.id == &"try_fuel"
	var leaves_in_hand := carrying != null and carrying.id == &"bible_leaves"
	for i: int in 2:
		_door_handles[i].prompt = "Feed the fire" if fuel_in_hand else "Shut the furnace door" if open[i] else "Open the furnace door"
		_pot_handles[i].enabled = not covered
		if leaves_in_hand and loads[i] < 2 and oil[i] <= 0.0:
			_pot_handles[i].prompt = "Drop in the bible leaves"
		elif loads[i] > 0:
			_pot_handles[i].prompt = "Skim off the fritters" if done[i] >= 1.0 else "Look into the pot"
		else:
			_pot_handles[i].prompt = "Ladle the oil into the cooler" if oil[i] > 0.0 else "Look into the pot"
	_bin_handle.prompt = "Put it back" if fuel_in_hand else "Take shavings and kindling" if not lit else "Take an armful of fritters" if fritters > 0 else "Take cordwood"
	_cooler_handle.prompt = "Look into the cooler" if cooler <= 0.0 else "Try the oil"
	_cask_handle.prompt = "Look at the cask" if bunged or cooler + cask < LOAD * 2.0 else "Drive the bung" if cask >= LOAD * 2.0 else "Run the oil into the cask"


func _show(_delta: float) -> void:
	var flicker := 0.84 + 0.09 * sin(_clock * 11.0) + 0.06 * sin(_clock * 17.3 + 1.0) + 0.07 * sin(_clock * 4.1)
	for i: int in 2:
		var full := loads[i] * LOAD * maxf(done[i], 0.15) if loads[i] > 0 else oil[i]
		var y := lerpf(LOW, HIGH, clampf(full / (LOAD * 2.0), 0.0, 1.0))
		_tops[i].visible = not covered and full > 0.0
		_tops[i].position.y = y
		_oils[i].set_shader_parameter(&"heat", smoothstep(0.35, 0.9, heat))
		_oils[i].set_shader_parameter(&"clear_", 1.0 if loads[i] == 0 else done[i] * 0.8)
		_leaves[i].visible = not covered and loads[i] > 0
		_leaves[i].multimesh.visible_instance_count = loads[i] * 13
		_leaves[i].position = POTS[i] + Vector3(0, y, 0)
		_leaf_looks[i].set_shader_parameter(&"done", done[i])
		_leaf_looks[i].set_shader_parameter(&"heat", smoothstep(0.35, 0.9, heat))
		_fires[i].visible = heat > 0.03
		_fires[i].scale = Vector3(1, clampf(heat * 1.25, 0.1, 1.15), 1)
		_smoke[i].visible = heat > 0.12
		if _smoke[i].visible:
			(_smoke[i].mesh as QuadMesh).material.set(&"shader_parameter/strength", smoothstep(0.1, 0.9, heat))
	_coals.material_override = _ember() if heat > 0.05 else null
	var doors := 0.3 + 0.35 * int(open[0]) + 0.35 * int(open[1])
	_glow.visible = heat > 0.03
	_glow.light_energy = 3.2 * heat * flicker * doors
	_cooler_top.visible = cooler > 0.0
	_cooler_top.position.y = lerpf(0.72, 1.08, clampf(cooler, 0.0, 1.0))
	_bung.position = CASK + (Vector3(0, 0.66, 0) if bunged else Vector3(0.12, 0.69, 0.05))
	_bung.rotation.x = 0.0 if bunged else PI / 2.0
	_pile.visible = fritters > 0
	_pile.scale = Vector3.ONE * (0.75 + 0.1 * mini(fritters, 6))


var _hot: ShaderMaterial


func _ember() -> ShaderMaterial:
	if _hot == null:
		_hot = ShaderMaterial.new()
		_hot.shader = load("res://game/props/hotel/ember.gdshader") as Shader
	return _hot


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var near := player != null and player.global_position.distance_squared_to(global_position) < 500.0
	step(delta)
	if not near:
		if _roar.playing:
			_roar.stop()
			_boil.stop()
		return
	_check -= delta
	if _check <= 0.0:
		_check = 0.2
		_refresh()
	_sing()
	_show(delta)
	_watch(player, delta)


## Moves the fire and the pots on by some seconds.
func step(delta: float) -> void:
	_clock += delta
	var draught := int(open[0]) + int(open[1])
	if lit:
		fuel = maxf(0.0, fuel - delta / (95.0 - 20.0 * draught))
	var aim := (0.32 + 0.6 * smoothstep(0.0, 0.7, fuel) + 0.06 * draught) if lit else 0.0
	heat = move_toward(heat, aim, delta * (0.09 if aim > heat else 0.16 if not lit else 0.03))
	for i: int in 2:
		if loads[i] > 0 and done[i] < 1.0 and heat > 0.28:
			done[i] = minf(1.0, done[i] + delta * heat / COOK)
			if done[i] >= 1.0:
				_ready_to_skim(i)
	_spit -= delta
	if heat > 0.9 and draught == 2 and loads[0] + loads[1] > 0 and _spit < 0.0:
		_spit = 25.0
		sound("moby_works_drop", Vector3(0, 1, 0), 2.0)
		if _someone_near():
			Captions.say(self, "It is boiling up. Shut a door on it.")


func _ready_to_skim(i: int) -> void:
	if _someone_near():
		sound("moby_works_skim", POTS[i] + Vector3.UP, -8.0)
		Captions.say(self, "The leaves have shriveled to fritters. Skim them off.")


func _someone_near() -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	return player != null and player.global_position.distance_to(global_position) < 7.0


func _sing() -> void:
	if heat > 0.05 and not _roar.playing:
		_roar.play()
	elif heat <= 0.05 and _roar.playing:
		_roar.stop()
	_roar.volume_db = linear_to_db(clampf(heat, 0.05, 1.0)) - 4.0
	var boiling := heat > 0.45 and (loads[0] + loads[1] > 0 or oil[0] + oil[1] > 0.0)
	if boiling and not _boil.playing:
		_boil.play()
	elif not boiling and _boil.playing:
		_boil.stop()


# --- Chapter 96: "Look not too long in the face of the fire, O man!"

func _watch(player: Player, delta: float) -> void:
	_rest = maxf(0.0, _rest - delta)
	if is_gazed_at(player) and _rest <= 0.0:
		gazing += delta
		if gazing > GAZE:
			gazing = 0.0
			_rest = 200.0
			turn_about(player)
	else:
		gazing = maxf(0.0, gazing - delta * 4.0)


func is_gazed_at(player: Player) -> bool:
	if heat < 0.4 or player.station != null or player.frozen:
		return false
	var from := to_local(player.camera.global_position)
	if from.x < 1.1 or from.length() > REACH_OF_FIRE + 1.0:
		return false
	var way := (to_global(Vector3(1.0, 0.45, 0)) - player.camera.global_position).normalized()
	return -player.camera.global_basis.z.dot(way) > 0.9


## Two eyelids, and behind them the player goes about.
func turn_about(player: Player) -> void:
	var lids := CanvasLayer.new()
	lids.name = "Eyelids"
	lids.layer = 5
	add_child(lids)
	var halves: Array[ColorRect] = []
	for i: int in 2:
		var lid := ColorRect.new()
		lid.color = Color(0.02, 0.008, 0.004)
		lid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lid.anchor_right = 1.0
		lids.add_child(lid)
		halves.append(lid)
	var close := func(share: float) -> void:
		halves[0].anchor_bottom = share * 0.5
		halves[1].anchor_top = 1.0 - share * 0.5
		halves[1].anchor_bottom = 1.0
	close.call(0.0)
	sound("moby_works_luff", Vector3(1.5, 2.0, 0), -3.0)
	var sleep := create_tween()
	sleep.tween_method(close, 0.0, 0.55, 0.7).set_trans(Tween.TRANS_SINE)
	sleep.tween_method(close, 0.55, 0.3, 0.35)
	sleep.tween_method(close, 0.3, 1.0, 0.6).set_trans(Tween.TRANS_SINE)
	sleep.tween_callback(func() -> void:
		player.yaw = wrapf(player.yaw + PI, -PI, PI)
		player.pitch = 0.0)
	sleep.tween_interval(0.7)
	sleep.tween_method(close, 1.0, 0.0, 0.8).set_trans(Tween.TRANS_SINE)
	sleep.tween_callback(func() -> void:
		Captions.say(self, "“Lo! in my brief sleep I had turned myself about...”")
		lids.queue_free())


# --- Keeping it

func capture() -> Dictionary:
	return {"covered": covered, "lit": lit, "fuel": fuel, "open": open.duplicate(), "loads": loads.duplicate(), "done": done.duplicate(),
		"oil": oil.duplicate(), "cooler": cooler, "cask": cask, "bunged": bunged, "fritters": fritters, "casks": casks}


func restore(state: Dictionary) -> void:
	covered = bool(state.get("covered", covered))
	lit = bool(state.get("lit", lit))
	fuel = float(state.get("fuel", fuel))
	heat = 0.6 if lit else 0.0
	for i: int in 2:
		open[i] = bool((state.get("open", open) as Array)[i])
		loads[i] = int((state.get("loads", loads) as Array)[i])
		done[i] = float((state.get("done", done) as Array)[i])
		oil[i] = float((state.get("oil", oil) as Array)[i])
	cooler = float(state.get("cooler", cooler))
	cask = float(state.get("cask", cask))
	bunged = bool(state.get("bunged", bunged))
	fritters = int(state.get("fritters", fritters))
	casks = int(state.get("casks", casks))
	_place_hatch()
	_swing_doors()
	_refresh()
	_show(0.0)
	if lit:
		_tell.call_deferred()
