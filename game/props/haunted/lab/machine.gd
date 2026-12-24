class_name HauntedLifeMachine
extends HauntedProp
## Dr. Merrow's life machine. Pour in the electrolyte, crank until eight jars
## are lit, set three dials, and throw the switch in the thunder it makes. Then
## a small brass heart beats, and Ambrose can rest.
##
## Nothing can be broken. A switch thrown too soon stays down until the thunder.

const JARS := 8
const FILL_SECONDS := 9.0 # Of cranking.
const LADDERS: Array[float] = [-1.5, 1.5]
const LADDER := Vector3(0, 1.12, -1.55)
const LADDER_TOP := 2.75
const CLIMB := 4.2 # Seconds for an arc to reach the top, where it thunders.
const BANK := 2.1 # How far out the jars stand.
const HEART := Vector3(0, 1.2, 0)
const PANEL := Vector3(0, 1.45, -3.88)
const DIALS: Array[float] = [-0.62, 0.0, 0.62] # From the left, as you face them.
const DIAL_NAMES: Array[String] = ["Spark", "Patience", "Hope"]
const SWITCH := Vector3(-1.32, 1.42, -3.86)
const FUNNEL := Vector3(BANK, 1.36, 0.36)
const CRANK := Vector3(3.0, 1.22, 1.9)
const GLOBES := [Vector3(2.35, 1.42, -3.75), Vector3(-2.35, 1.42, -3.75)]

signal worked

var poured := false
var charge := 0.0
var dials: Array[int] = [1, 1, 1]
var thrown := false
var done := false

var ghost: HauntedGhost

var _lit := 0
var _jars: Array[MeshInstance3D] = []
var _rods: Array[HauntedArc] = []
var _bolts: Array[HauntedArc] = []
var _climb := 0.0
var _since_thunder := 99.0
var _hands: Array[Node3D] = []
var _dial := 0
var _knife: Node3D
var _lever: Interactable
var _sheet: Node3D
var _heap: Node3D
var _peek: Interactable
var _heart: Node3D
var _gears: Array[Node3D] = []
var _window: MeshInstance3D
var _wheels: Array[Node3D] = []
var _wheel_crank: Node3D
var _spin := 0.0
var _gauge: Node3D
var _crank: PropStation
var _board: PropStation
var _funnel: Interactable
var _cold: OmniLight3D
var _warm: OmniLight3D
var _dark: OmniLight3D
var _hum: AudioStreamPlayer3D
var _arcing: AudioStreamPlayer3D
var _cranking: AudioStreamPlayer3D
var _voice: Voice
var _beat := 0.0
var _alive := false
var _show := 0.0
var _globes: Array[ShaderMaterial] = []


func _enter_tree() -> void:
	add_to_group(&"haunted_life_machine")


func _ready() -> void:
	remember()
	_make_jars()
	_make_board()
	_make_crank()
	_make_heart()
	_make_globes()
	for side: float in LADDERS:
		_rods.append(HauntedArc.add_to(self, Vector3.ZERO, Vector3.UP, 0.014))
	for i: int in 5:
		var angle := TAU * i / 5.0
		_bolts.append(HauntedArc.add_to(self, Vector3(sin(angle) * 0.5, 2.12, cos(angle) * 0.5), HEART + Vector3(0, 0.3, 0), 0.01))
	_cold = lamp(Vector3(0, 2.2, -1.5), Color(0.55, 0.72, 1.0), 0.0, 8.0)
	_warm = lamp(HEART + Vector3(0, 0.15, 0.1), Color(1.0, 0.6, 0.35), 0.0, 4.0)
	_dark = lamp(Vector3(0, 2.0, 0), Color.WHITE, 0.0, 11.0) # Takes light away when the machine draws it all.
	_dark.light_negative = true
	_dark.omni_attenuation = 0.25 # Even, so it leaves no black hole in the middle.
	_dark.visible = false
	_hum = loop("loop_haunted_lab_hum", Vector3(0, 1, -1), -16.0)
	_arcing = loop("loop_haunted_lab_arc", LADDER + Vector3.UP, -13.0, 18.0)
	_cranking = loop("loop_haunted_lab_crank", CRANK, -10.0)
	_voice = Voice.add_to(self, Vector3(-1.4, 1.6, 1.3))
	ghost = HauntedGhost.add_to(self, "ambrose", Vector3(-1.55, 0, 1.5), 0.4)
	ghost.watches = true
	_refresh()


# --- What it is made of


func _make_jars() -> void:
	for i: int in JARS:
		var at := _jar_at(i)
		_jars.append(cylinder(0.118, 0.27, at + Vector3(0, 0.15, 0), "#1c3050 r0.1 a0.6"))
	_funnel = handle("", Vector3(0.3, 0.45, 0.3), FUNNEL, _pour)


static func _jar_at(i: int) -> Vector3:
	var side := 1.0 if i < 4 else -1.0
	return Vector3(side * BANK + (0.17 if i % 2 == 0 else -0.17), 0.5, -0.12 - 0.34 * float((i % 4) / 2) + 0.12)


func _make_board() -> void:
	for i: int in 3:
		var hand := pivot(PANEL + Vector3(DIALS[i], 0, -0.008))
		rounded(Vector3(0.018, 0.15, 0.008), 0.003, Vector3(0, 0.055, 0), "#8a1c1c r0.4", hand)
		var knob := lathe([Vector2(0, 0), Vector2(0.036, 0), Vector2(0.034, 0.012), Vector2(0.02, 0.02), Vector2(0, 0.024)], Vector3.ZERO, "haunted_brass", hand)
		knob.rotation.x = PI / 2.0
		_hands.append(hand)
		for n: int in 10:
			var angle := _dial_angle(n)
			words(str(n), 0.05, PANEL + Vector3(DIALS[i] - sin(angle) * 0.16, cos(angle) * 0.16, -0.02), Color("1c1610"), "serif_bold")
		words(DIAL_NAMES[i].to_upper(), 0.05, PANEL + Vector3(DIALS[i], -0.29, -0.038), Color("e8d8a8"), "deco")
	_knife = pivot(SWITCH + Vector3(0, -0.12, 0.06))
	for side: float in [-0.05, 0.05]:
		box(Vector3(0.012, 0.3, 0.028), Vector3(side, 0.15, 0), "#b06a3a r0.25 m1", _knife)
	box(Vector3(0.14, 0.026, 0.026), Vector3(0, 0.29, 0), "#1a1512 r0.4", _knife)
	lathe([Vector2(0, 0), Vector2(0.018, 0), Vector2(0.022, 0.05), Vector2(0.016, 0.1), Vector2(0.022, 0.12), Vector2(0, 0.135)], Vector3(0, 0.3, 0), "#1a1512 r0.3", _knife)
	words("LIFE", 0.05, SWITCH + Vector3(0, -0.2, -0.042), Color("e8d8a8"), "deco")
	_lever = handle("", Vector3(0.3, 0.6, 0.3), SWITCH + Vector3(0, 0.05, 0.1), func(_by: Player) -> void: throw())
	_board = station("Set the dials", "[A] [D]  Choose a dial      [W] [S]  Turn it", Vector3(1.7, 0.6, 0.2), PANEL + Vector3(0, 0, 0.08),
			PANEL + Vector3(0, 0.12, 1.15), PANEL + Vector3(0, -0.02, 0))
	_board.name = "Dials"
	_board.pressed.connect(_on_board)
	_gauge = pivot(PANEL + Vector3(0, 0.44, -0.015)) # How full the jars are.
	box(Vector3(0.008, 0.15, 0.006), Vector3(0, 0.07, 0), "#8a1c1c r0.4", _gauge)


static func _dial_angle(number: int) -> float:
	return deg_to_rad(135.0 - number * 30.0)


func _make_crank() -> void:
	for i: int in 2: # Two glass wheels that turn against each other.
		var wheel := pivot(CRANK + Vector3((i - 0.5) * 0.05, 0.1, 0))
		var glass := cylinder(0.46, 0.008, Vector3.ZERO, "#8fb0a8 r0.05 a0.28", wheel)
		glass.rotation.z = PI / 2.0
		for n: int in 14:
			var angle := TAU * n / 14.0
			var foil := box(Vector3(0.004, 0.13, 0.035), Vector3((i - 0.5) * 0.014, cos(angle) * 0.36, sin(angle) * 0.36), "#c8b070 r0.3 m1", wheel)
			foil.rotation.x = angle
			foil.visibility_range_end = 0.0
		_wheels.append(wheel)
	_wheel_crank = pivot(CRANK + Vector3(-0.2, -0.34, 0))
	box(Vector3(0.018, 0.2, 0.03), Vector3(0, -0.085, 0), "haunted_iron", _wheel_crank)
	var grip := lathe([Vector2(0, 0), Vector2(0.014, 0), Vector2(0.02, 0.03), Vector2(0.018, 0.09), Vector2(0, 0.1)], Vector3(-0.005, -0.17, 0), "haunted_wood", _wheel_crank)
	grip.rotation.z = PI / 2.0
	_crank = station("Turn the crank", "Hold [E] or [Space] to crank", Vector3(0.7, 1.1, 1.0), CRANK + Vector3(-0.05, 0, 0),
			CRANK + Vector3(-1.25, 0.42, 0.35), CRANK + Vector3(0.1, -0.05, -0.35))
	_crank.name = "Crank"


func _make_heart() -> void:
	_heart = pivot(HEART)
	var red := "#8a2420 r0.28 m0.55"
	var brass := "haunted_brass"
	for side: float in [-1.0, 1.0]:
		var lobe := part(HauntedShapes.sphere(Vector3(0.105, 0.16, 0.115), Blocks.material(red)), Vector3(side * 0.026, 0, 0), _heart)
		lobe.rotation.z = side * 0.28
	lathe([Vector2(0.076, -0.006), Vector2(0.08, 0), Vector2(0.076, 0.006)], Vector3(0, 0.012, 0), brass, _heart)
	tube([Vector3(0.0, 0.06, 0), Vector3(0.0, 0.11, 0), Vector3(0.02, 0.135, 0), Vector3(0.055, 0.13, 0), Vector3(0.068, 0.1, 0)] as Array[Vector3], 0.014, brass, _heart)
	tube([Vector3(-0.03, 0.06, 0.01), Vector3(-0.036, 0.12, 0.01)] as Array[Vector3], 0.012, "#b06a3a r0.25 m1", _heart)
	tube([Vector3(0.045, 0.04, 0.01), Vector3(0.07, 0.03, 0.02), Vector3(0.085, 0.0, 0.02), Vector3(0.07, -0.05, 0.02), Vector3(0.02, -0.07, 0.02)] as Array[Vector3], 0.005, "#b06a3a r0.25 m1", _heart)
	_window = ball(0.017, Vector3(0.004, 0.012, 0.054), "#3a1a10 r0.1", _heart)
	for spec: Array in [[Vector3(-0.036, -0.022, 0.056), 0.02, 9], [Vector3(-0.012, -0.043, 0.056), 0.014, 7], [Vector3(0.036, 0.036, 0.052), 0.013, 7]]:
		var gear := pivot(spec[0], _heart)
		var disc := cylinder(spec[1], 0.004, Vector3.ZERO, brass, gear)
		disc.rotation.x = PI / 2.0
		for n: int in int(spec[2]):
			var tooth := box(Vector3(0.005, 0.006, 0.004), Vector3(0, float(spec[1]) + 0.002, 0).rotated(Vector3.BACK, TAU * n / int(spec[2])), brass, gear)
			tooth.rotation.z = TAU * n / int(spec[2])
		_gears.append(gear)
	tube([HEART + Vector3(0, -0.21, -0.02), HEART + Vector3(0.012, -0.15, -0.03), HEART + Vector3(0, -0.07, -0.01)] as Array[Vector3], 0.008, brass)
	# The jar over it, and its plate.
	lathe([Vector2(0.17, 0), Vector2(0.17, 0.3), Vector2(0.158, 0.37), Vector2(0.12, 0.42), Vector2(0.06, 0.45), Vector2(0, 0.457)], HEART - Vector3(0, 0.22, 0), "#cfe0e4 r0.04 a0.13")
	words("FOR P.", 0.024, HEART + Vector3(0, -0.249, 0.217), Color("f4e4b8"), "serif_bold")
	_sheet = pivot(Vector3(0, 0.94, 0))
	part(_drape(), Vector3.ZERO, _sheet)
	_heap = pivot(Vector3(-0.98, 0, 0.62))
	part(_crumple(), Vector3.ZERO, _heap)
	_peek = handle("Look under the sheet", Vector3(0.7, 0.55, 0.7), HEART + Vector3(0, 0.02, 0), _look)


## A sheet that hangs over the jar and lies in folds on the table.
static func _drape() -> ArrayMesh:
	const WIDE := 40
	const DEEP := 24
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material("dust_sheet"))
	tool.set_smooth_group(0)
	var spots: Array[Vector3] = []
	for i: int in WIDE + 1:
		for j: int in DEEP + 1:
			var x := (float(i) / WIDE - 0.5) * 1.5
			var z := (float(j) / DEEP - 0.5) * 0.82
			var far := Vector2(x, z).length()
			var angle := atan2(z, x)
			var hill := 0.52 * (1.0 - smoothstep(0.13, 0.42 + 0.05 * sin(angle * 3.0), far))
			var folds := 0.022 * sin(angle * 11.0) * smoothstep(0.12, 0.3, far) * (1.0 - smoothstep(0.4, 0.8, far) * 0.6)
			spots.append(Vector3(x + 0.02 * sin(z * 9.0), hill + 0.024 + folds, z + 0.02 * sin(x * 7.0)))
	for i: int in WIDE:
		for j: int in DEEP:
			var a := i * (DEEP + 1) + j
			for k: int in [a, a + DEEP + 1, a + 1, a + 1, a + DEEP + 1, a + DEEP + 2]:
				tool.add_vertex(spots[k])
	tool.index()
	tool.generate_normals()
	return tool.commit()


func _make_globes() -> void:
	for i: int in GLOBES.size():
		var at: Vector3 = GLOBES[i]
		var threads := ShaderMaterial.new()
		threads.shader = preload("res://game/props/haunted/lab/globe.gdshader")
		_globes.append(threads)
		var glass := part(HauntedShapes.sphere(Vector3.ONE * 0.4, null), at)
		glass.material_override = threads
		glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ball(0.03, at, "#d8c8ff g2.5")
		handle("Touch the globe", Vector3.ONE * 0.42, at, _touch.bind(i, at))


# --- Using it


func _pour(player: Player) -> void:
	var held := Hands.carried(self)
	if held == null or held.id != HauntedLab.FLASK:
		if poured:
			Captions.say(self, "The jars are full. It hums back.")
		else:
			Captions.say(self, "A copper funnel, bone dry. A label: ELECTROLYTE ONLY. NOT SOUP.")
		return
	if poured:
		Captions.say(self, "The jars are full already.")
		return
	sound("haunted_lab_glug", FUNNEL, -8.0)
	var right: bool = held.data.get("right", false)
	Hands.of(player).discard()
	if not right:
		HauntedLab.puff(self, FUNNEL + Vector3(0, 0.2, 0), Color(held.data.get("color", Color.GRAY), 0.5), 16, 0.12, 0.5, 0.0, 1.8)
		Captions.say(self, "The jars taste it, and politely give it back. The recipe is in the notebook.")
		return
	poured = true
	_refresh()
	_say("poured", 1.6)
	ghost.appear(3.0)
	fact("haunted_lab_poured")


func _on_board(event: InputEvent) -> void:
	if event.is_action_pressed(&"left"):
		_choose(_dial - 1)
	elif event.is_action_pressed(&"right"):
		_choose(_dial + 1)
	elif event.is_action_pressed(&"forward") or event.is_action_pressed(&"fire"):
		turn_dial(_dial, 1)
	elif event.is_action_pressed(&"back"):
		turn_dial(_dial, -1)


func _choose(which: int) -> void:
	_dial = posmod(which, 3)
	_board.say_hint("%s is at %d      [A] [D]  Another dial      [W] [S]  Turn it" % [DIAL_NAMES[_dial], dials[_dial]])


func turn_dial(which: int, step: int) -> void:
	_dial = which
	dials[which] = clampi(dials[which] + step, 0, 9)
	sound("haunted_lab_dial", PANEL + Vector3(DIALS[which], 0, 0.1), -10.0, 0.9 + dials[which] * 0.03)
	create_tween().tween_property(_hands[which], ^"rotation:z", _dial_angle(dials[which]), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_choose(which)
	if dials_right() and not done:
		_say("set", 0.5)


func dials_right() -> bool:
	var wanted: Array = HauntedLab.data().dials
	return dials[0] == int(wanted[0]) and dials[1] == int(wanted[1]) and dials[2] == int(wanted[2])


## Cranks for some seconds. The jars keep what they have.
func wind(seconds: float) -> void:
	if not poured or charge >= 1.0:
		return
	charge = minf(charge + seconds / FILL_SECONDS, 1.0)
	var now := floori(charge * JARS + 0.001)
	if now > _lit:
		sound("haunted_lab_jar_full", _jar_at(now - 1) + Vector3.UP * 0.4, -10.0, 0.8 + now * 0.07)
		sound("haunted_lab_spark", _jar_at(now - 1) + Vector3.UP * 0.6, -12.0)
		_refresh()
		if now == JARS:
			_say("charged", 0.8)
			ghost.appear(1.5, 0.9)


## True once everything but the switch is as the notebook says.
func is_ready_to_run() -> bool:
	return poured and charge >= 1.0 and dials_right()


## The machine makes thunder every few seconds. Throwing the switch in it, or
## before it, starts the heart.
func throw() -> void:
	if done:
		_set_knife(not thrown)
		if thrown:
			_show = maxf(_show, 5.0)
			sound("haunted_lab_thunder", LADDER + Vector3.UP * 1.5, -6.0)
			get_tree().create_timer(4.0).timeout.connect(func() -> void: _set_knife(false))
		return
	if thrown:
		Captions.say(self, "It is down. Now, the thunder.")
		return
	_set_knife(true)
	if not is_ready_to_run():
		sound("haunted_lab_spark", SWITCH, -6.0)
		Captions.say(self, _what_is_missing())
		get_tree().create_timer(0.8).timeout.connect(func() -> void: _set_knife(false))
		return
	if _since_thunder < 1.6:
		_work()
	else:
		_say("early")


func _what_is_missing() -> String:
	if not poured:
		return "One tired spark. The jars are dry. The funnel wants electrolyte."
	if charge < 1.0:
		return "A small spark. %s of eight jars lit. It wants cranking." % ["None", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight"][_lit]
	var wanted: Array = HauntedLab.data().dials
	for i: int in 3:
		if dials[i] != int(wanted[i]):
			return "It coughs. %s is set too %s, according to the notebook." % [DIAL_NAMES[i], "low" if dials[i] < int(wanted[i]) else "high"]
	return ""


func _set_knife(down: bool) -> void:
	if down == thrown:
		return
	thrown = down
	sound("haunted_lab_switch", SWITCH, -4.0)
	create_tween().tween_property(_knife, ^"rotation:x", 0.0 if down else 0.95, 0.12)
	_refresh()


func _thunder() -> void:
	_since_thunder = 0.0
	sound("haunted_lab_thunder", LADDER + Vector3.UP * 1.5, -5.0 if poured else -12.0)
	for bolt: HauntedArc in _bolts.slice(0, 2):
		bolt.on = true
	if thrown and not done and is_ready_to_run():
		_work()


## All of it at once: arcs, the cellar's flames going low, and the sheet sliding off.
func _work() -> void:
	done = true
	_show = 11.0
	var house := HauntedHouse.of(self)
	if house != null:
		house.gutter(global_position, 34.0, 9.0)
		house.tell(&"lights_dip", {"at": global_position, "seconds": 9.0})
	sound("haunted_lab_thunder", HEART, 0.0)
	_dark.visible = true
	_dark.light_energy = 0.0
	var dim := create_tween()
	dim.tween_property(_dark, ^"light_energy", 0.45, 0.5)
	dim.tween_interval(8.0)
	dim.tween_property(_dark, ^"light_energy", 0.0, 3.0)
	dim.tween_callback(func() -> void: _dark.visible = false)
	ghost.appear(0.8, 1.0)
	ghost.glide(Vector3(-0.75, 0, 0.95), 5.0)
	var slip := create_tween()
	slip.tween_interval(2.0)
	slip.tween_callback(func() -> void: sound("haunted_lab_sheet", HEART, -2.0))
	slip.tween_property(_sheet, ^"position", Vector3(-0.75, 0.75, 0.35), 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	slip.parallel().tween_property(_sheet, ^"scale", Vector3(0.45, 0.4, 0.8), 1.3)
	slip.tween_callback(_refresh)
	slip.tween_interval(3.4)
	slip.tween_callback(_first_beat)


func _first_beat() -> void:
	_beat = 0.0
	_alive = true
	worked.emit()
	_say("beats", 2.6)
	var house := HauntedHouse.of(self)
	if house != null:
		house.tell(&"heartbeat", {"at": to_global(HEART)})
	await get_tree().create_timer(6.0).timeout
	if house != null:
		house.rest("ambrose")
	_say("after", 1.5)
	await get_tree().create_timer(8.0).timeout
	ghost.fade(5.0)


func _look(_by: Player) -> void:
	if done:
		Captions.say(self, "A brass heart, the size of a child's fist. It keeps good time.")
		return
	sound("haunted_lab_sheet", HEART, -16.0, 1.3)
	var lift := create_tween()
	lift.tween_property(_sheet, ^"rotation:x", -0.09, 0.4)
	lift.tween_interval(1.2)
	lift.tween_property(_sheet, ^"rotation:x", 0.0, 0.5)
	Captions.say(self, "Not a person. A glass jar, and something small and brass, not moving. A plate says FOR P.")


func _touch(player: Player, which: int, at: Vector3) -> void:
	var view := player.camera.global_transform
	var way := view.basis.inverse() * (view.origin + -view.basis.z * view.origin.distance_to(to_global(at)) - to_global(at))
	way.z = 0.0
	_globes[which].set_shader_parameter(&"touch", way.normalized() if way.length() > 0.02 else Vector3(0.3, -1.0, 0))
	sound("haunted_lab_spark", at, -18.0, 1.4)
	sound("haunted_lab_glow", at, -18.0, 1.2)
	get_tree().create_timer(2.2).timeout.connect(func() -> void: _globes[which].set_shader_parameter(&"touch", Vector3.ZERO))


# --- Every moment


func _process(delta: float) -> void:
	if not HauntedLab.is_near(self, 16.0):
		_quiet()
		return
	_turn_wheels(delta)
	_climb_ladders(delta)
	_show = maxf(_show - delta, 0.0)
	var wild := _show > 0.0
	_cold.light_energy = (randf_range(1.0, 2.6) if wild else 0.5 * randf_range(0.7, 1.2)) if (_rods[0].on or wild) else 0.0
	for i: int in _bolts.size():
		_bolts[i].on = _show > 2.0 or (i < 2 and _since_thunder < 0.35)
	for globe: ShaderMaterial in _globes:
		globe.set_shader_parameter(&"power", 1.4 if wild else 0.25 + 0.6 * charge)
	if _alive:
		_beat_heart(delta)


## The two arcs climb in turn. When one gets to the top it thunders, but only
## once there is charge in the jars.
func _climb_ladders(delta: float) -> void:
	_since_thunder += delta
	var live := _lit > 0 or _show > 0.0
	if not live:
		_quiet()
		return
	if not _arcing.playing:
		_arcing.play()
		_hum.play()
	_climb += delta / CLIMB
	if _climb >= 1.25:
		_climb = 0.0
	for i: int in 2:
		var t := clampf(_climb - 0.06 * i, 0.0, 1.0)
		var y := lerpf(LADDER.y, LADDER_TOP, t * t * 0.6 + t * 0.4)
		var gap := lerpf(0.03, 0.17, t)
		_rods[i].on = _climb < 1.03 and (not done or _show > 0.0)
		_rods[i].from = Vector3(LADDERS[i] - gap, y, LADDER.z)
		_rods[i].to = Vector3(LADDERS[i] + gap, y + randf_range(0.0, 0.05), LADDER.z)
	_arcing.volume_db = -13.0 if _rods[0].on else -60.0
	if _climb >= 1.0 and _climb - delta / CLIMB < 1.0 and _lit == JARS and not done:
		_thunder()


func _quiet() -> void:
	if _arcing.playing:
		_arcing.stop()
		_hum.stop()
	for rod: HauntedArc in _rods:
		rod.on = false


func _turn_wheels(delta: float) -> void:
	var turning := _crank.is_held()
	_spin = move_toward(_spin, 1.0 if turning else 0.0, delta * (2.0 if turning else 0.8))
	if _spin <= 0.0:
		if _cranking.playing:
			_cranking.stop()
		return
	if not _cranking.playing:
		_cranking.play()
	_cranking.pitch_scale = 0.4 + 0.7 * _spin
	_wheels[0].rotate_x(delta * 7.0 * _spin)
	_wheels[1].rotate_x(-delta * 7.0 * _spin)
	_wheel_crank.rotate_x(delta * 5.0 * _spin)
	if turning:
		wind(delta * _spin)
		if not poured:
			_crank.say_hint("Sparks, and nothing to keep them. The jars are dry.")
			if randf() < delta * 3.0:
				sound("haunted_lab_spark", CRANK, -14.0, randf_range(0.9, 1.3))
		else:
			_crank.say_hint("All eight jars are lit" if charge >= 1.0 else "Hold [E] to crank      %d of 8 jars" % _lit)
	_point_gauge()


func _beat_heart(delta: float) -> void:
	_beat += delta
	var t := fmod(_beat, 1.05)
	var squeeze := exp(-t * 9.0) + 0.7 * exp(-maxf(t - 0.24, 0.0) * 9.0) * (1.0 if t > 0.24 else 0.0)
	_heart.scale = Vector3(1.0 + 0.1 * squeeze, 1.0 - 0.05 * squeeze, 1.0 + 0.1 * squeeze)
	_window.scale = Vector3.ONE * (1.0 + 0.1 * squeeze)
	for i: int in _gears.size():
		_gears[i].rotation.z += delta * (3.0 if i % 2 == 0 else -4.2) * minf(squeeze * 2.0, 1.0)
	_warm.light_energy = 0.55 + 0.7 * minf(squeeze, 1.0)
	if fmod(_beat - delta, 1.05) > t or _beat - delta <= 0.0:
		sound("haunted_lab_heart", HEART, -9.0)


# --- Keeping it


func _say(line: String, after := 0.0) -> void:
	if after > 0.0:
		await get_tree().create_timer(after).timeout
	_voice.speak("haunted_lab/" + line)


## Puts every part where the numbers say it is.
func _refresh() -> void:
	_lit = floori(charge * JARS + 0.001)
	for i: int in JARS:
		_jars[i].visible = poured
		_jars[i].material_override = Blocks.paint("#3f8ff0 r0.2 g0.9" if i < _lit else "#24487e r0.1 a0.75")
	for i: int in 3:
		_hands[i].rotation.z = _dial_angle(dials[i])
	_knife.rotation.x = 0.0 if thrown else 0.95
	_funnel.prompt = "Look at the funnel" if poured else "Pour into the funnel"
	_lever.prompt = "Lift the switch" if thrown else "Throw the switch"
	_sheet.visible = not done or _sheet.position.x > -0.7 and _show > 0.0
	_heap.visible = not _sheet.visible
	_peek.prompt = "Look at the heart" if done else "Look under the sheet"
	_window.material_override = Blocks.paint("#ff9a50 g1.1" if done else "#3a1a10 r0.1")
	_point_gauge()


func _point_gauge() -> void:
	_gauge.rotation.z = lerpf(0.9, -0.9, charge)


func capture() -> Variant:
	return {"poured": poured, "charge": charge, "dials": dials.duplicate(), "done": done}


func restore(state: Variant) -> void:
	var kept := state as Dictionary
	poured = kept.get("poured", false)
	charge = kept.get("charge", 0.0)
	done = kept.get("done", false)
	var numbers: Array = kept.get("dials", [1, 1, 1])
	for i: int in 3:
		dials[i] = int(numbers[i])
	_refresh()
	if done:
		_sheet.visible = false
		_heap.visible = true
		_alive = true
		FloorManager.when_complete(_finish_rest)


## Saved between the first beat and the goodbye: he rests all the same.
func _finish_rest() -> void:
	var house := HauntedHouse.of(self)
	if house != null and house.is_restored:
		house.rest("ambrose")
	elif house != null:
		house.restored.connect(func() -> void: house.rest("ambrose"), CONNECT_ONE_SHOT)


## The sheet where it landed: folds running out from a low middle.
func _crumple() -> Mesh:
	const ROUND := 72
	const RINGS := 9
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	for ring: int in RINGS + 1:
		var out := float(ring) / RINGS
		for i: int in ROUND:
			var angle := TAU * i / ROUND
			var edge := 0.4 + 0.06 * sin(angle * 3.0 + 1.0) + 0.035 * sin(angle * 7.0)
			var fold := sin(angle * 11.0 + out * 4.0 + 1.5 * sin(angle * 2.0)) * 0.5 + sin(angle * 5.0 - out * 6.0) * 0.5
			var high := 0.15 * pow(1.0 - out, 1.4) + 0.035 * (0.6 + fold) * sin(PI * minf(out * 1.05 + 0.05, 1.0))
			tool.set_uv(Vector2(cos(angle), sin(angle)) * out)
			tool.add_vertex(Vector3(cos(angle) * edge * out * 1.15, maxf(high, 0.004), sin(angle) * edge * out))
	for ring: int in RINGS:
		for i: int in ROUND:
			var a := ring * ROUND + i
			var b := ring * ROUND + (i + 1) % ROUND
			for corner: int in [a, a + ROUND, b, b, a + ROUND, b + ROUND] as Array[int]:
				tool.add_index(corner)
	tool.generate_normals()
	var made := tool.commit()
	var cloth := Blocks.material("dust_sheet").duplicate() as StandardMaterial3D
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	made.surface_set_material(0, cloth)
	return made
