class_name MobyMastheadNest
extends Prop
## Captain Sleet's crow's-nest, "something like a large tierce or pipe", with everything the
## book puts in it. Climb in through the trap-hatch, look at a thing and use it.

const FLOOR := 1.0 # The barrel's floor, above the loft's.
const EYE := FLOOR + 1.62
const R := 0.6
const REACH := 0.3 # How far from the middle of the view, in radians, a thing still counts.
const HINT := "[Mouse]  Look round      [Space]  Use what you look at      [Esc]  Climb down"
const ZOOM := 9.0
const THINGS: Dictionary[StringName, String] = {
	&"trumpet": "Speaking trumpet", &"pipe": "Pipe", &"telescope": "Telescope", &"rifle": "An empty bracket", &"compass": "Small compass",
	&"bottle": "Case-bottle", &"locker": "Locker, under the seat", &"screen": "Side-screen", &"umbrella": "Umbrella",
}

var nips := 0
var umbrella_up := false
var locker_open := false
var screen_yaw := PI

var perch: MobyMastheadPerch
var looking: StringName = &""
var glass := false

var _mount: Node3D
var _screen: Node3D
var _lid: Node3D
var _umbrella: Node3D
var _folded: Node3D
var _needle: Node3D
var _bottle: Node3D
var _smoke: MeshInstance3D
var _bowl: MeshInstance3D
var _ring: CanvasLayer
var _voice: Voice
var _places: Dictionary[StringName, Vector3] = {}
var _smoking := 0.0
var _swinging := 0.0
var _glow := 0.0
var _screen_goal := 0.0


func _ready() -> void:
	remember()
	_build()
	_mount = pivot(Vector3(0, EYE, 0))
	perch = MobyMastheadPerch.make(self, "Climb in through the trap-hatch", HINT, Vector3(1.4, 2.0, 1.4), Vector3(0, 1.0, 0), _mount)
	perch.turn_limit = Vector2(175, 82)
	perch.began.connect(_begin)
	perch.finished.connect(_finish)
	perch.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and perch.is_held():
			use_thing(looking if not glass else &"telescope"))
	_voice = Voice.add_to(self, Vector3(0, EYE, -0.6), 0.0)
	_show()
	set_process(false)


func capture() -> Variant:
	return {"nips": nips, "umbrella": umbrella_up, "locker": locker_open, "screen": screen_yaw}


func restore(state: Variant) -> void:
	var kept := state as Dictionary
	nips = int(kept.get("nips", 0))
	umbrella_up = bool(kept.get("umbrella", false))
	locker_open = bool(kept.get("locker", false))
	screen_yaw = float(kept.get("screen", 0.0))
	_show()


func _show() -> void:
	_screen_goal = screen_yaw
	_screen.rotation.y = screen_yaw
	_lid.rotation.x = -1.25 if locker_open else 0.0
	_umbrella.visible = umbrella_up
	_folded.visible = not umbrella_up


func _build() -> void:
	var art := BowlingAssembly.new()
	var oak := "#5a4230 r0.8"
	var dark := "#3b2a1c r0.85"
	var iron := "#26282a r0.6 m0.6"
	var brass := "#9a7a3e r0.4 m0.85"
	# A stub of a mast to stand on, stepped in a cross of timbers, and a ladder beside it.
	art.lathe([Vector2(0, 0), Vector2(0.13, 0), Vector2(0.115, FLOOR), Vector2(0, FLOOR)], Vector3(0, 0, 0.32), oak, Vector3.ZERO, 14)
	for a: float in [0.0, 90.0]:
		art.box(Vector3(1.3, 0.11, 0.13), Vector3(0, 0.055 + (0.004 if a > 0.0 else 0.0), 0.32), dark, Vector3(0, a, 0))
	for side: float in [-1.0, 1.0]:
		art.tube([Vector3(side * 0.42, 0.05, 0.32), Vector3(side * 0.1, 0.8, 0.32)], 0.025, iron, 6)
		art.tube([Vector3(side * 0.16, 0.0, -0.42), Vector3(side * 0.16, FLOOR - 0.02, -0.2)], 0.02, oak, 6)
	for i: int in 3:
		art.tube([Vector3(-0.16, 0.25 + i * 0.25, -0.365 + i * 0.055), Vector3(0.16, 0.25 + i * 0.25, -0.365 + i * 0.055)], 0.014, oak, 6)
	# Staves, each its own board, swelling at the bilge.
	for i: int in 26:
		var a := TAU * i / 26.0
		var stave := func(u: float, v: float) -> Vector3:
			var b := a + (u - 0.5) * TAU / 26.0 * 0.985
			var r := R - 0.055 + 0.075 * sin(PI * (0.12 + 0.76 * v)) + 0.0025 * (i * 7 % 3)
			return Vector3(sin(b) * r, FLOOR + v * 1.26, cos(b) * r)
		art.add(MobyMastheadKit.cloth(1, 7, stave, null), Vector3.ZERO, ["#6a4e38 r0.8", "#5f4531 r0.8", "#72563e r0.8"][i * 5 % 3])
	for hoop: Array in [[0.08, 0.596], [0.3, 0.618], [0.95, 0.621], [1.17, 0.593]]:
		art.lathe([Vector2(float(hoop[1]), 0), Vector2(float(hoop[1]) + 0.005, 0.002), Vector2(float(hoop[1]) + 0.005, 0.045), Vector2(float(hoop[1]), 0.047)], Vector3(0, FLOOR + float(hoop[0]), 0), iron, Vector3.ZERO, 32)
	art.lathe([Vector2(0.545, 0), Vector2(0.545, 0.03), Vector2(0.605, 0.03), Vector2(0.605, 0), Vector2(0.545, 0)], Vector3(0, FLOOR + 1.245, 0), dark, Vector3.ZERO, 32)
	art.cylinder(0.545, 0.04, Vector3(0, FLOOR + 0.02, 0), dark, Vector3.ZERO, 26)
	art.box(Vector3(0.44, 0.012, 0.4), Vector3(0, FLOOR + 0.045, -0.12), oak) # The hatch, shut again after you.
	art.tube([Vector3(-0.05, FLOOR + 0.055, -0.27), Vector3(-0.05, FLOOR + 0.08, -0.27), Vector3(0.05, FLOOR + 0.08, -0.27), Vector3(0.05, FLOOR + 0.055, -0.27)], 0.006, iron, 5)
	# The seat aft, over its locker.
	art.box(Vector3(0.72, 0.36, 0.02), Vector3(0, FLOOR + 0.22, 0.2), oak)
	for x: float in [-0.2, 0.2]:
		art.box(Vector3(0.05, 0.28, 0.008), Vector3(x, FLOOR + 0.22, 0.187), dark)
	# In front, the leather rack.
	art.rounded(Vector3(0.62, 0.16, 0.014), 0.005, Vector3(0, FLOOR + 1.05, -0.5), "#4b2f1c r0.75")
	for i: int in 5:
		art.ball(Vector3(0.014, 0.014, 0.01), Vector3(-0.28 + i * 0.14, FLOOR + 1.115, -0.49), brass)
	for x: float in [-0.21, -0.07, 0.07, 0.21]:
		art.tube([Vector3(x - 0.035, FLOOR + 1.06, -0.492), Vector3(x - 0.03, FLOOR + 1.055, -0.455), Vector3(x + 0.03, FLOOR + 1.055, -0.455), Vector3(x + 0.035, FLOOR + 1.06, -0.492)], 0.007, "#3a2415 r0.7", 6)
	# Speaking trumpet, mouth up.
	art.lathe([Vector2(0.018, 0), Vector2(0.014, 0.02), Vector2(0.018, 0.14), Vector2(0.032, 0.21), Vector2(0.07, 0.265), Vector2(0.067, 0.265), Vector2(0.028, 0.205), Vector2(0.012, 0.13), Vector2(0.01, 0.02)], Vector3(-0.21, FLOOR + 0.95, -0.468), brass, Vector3.ZERO, 18)
	# Clay pipe.
	art.tube([Vector3(-0.07, FLOOR + 0.98, -0.47), Vector3(-0.068, FLOOR + 1.1, -0.468), Vector3(-0.06, FLOOR + 1.17, -0.455)], 0.0045, "#cbbf9f r0.6", 6)
	art.lathe([Vector2(0, 0), Vector2(0.011, 0.003), Vector2(0.014, 0.022), Vector2(0.012, 0.036), Vector2(0.009, 0.036), Vector2(0.009, 0.028), Vector2(0, 0.028)], Vector3(-0.058, FLOOR + 1.16, -0.45), "#a08a66 r0.6", Vector3(-15, 0, 0), 12)
	# Telescope, shut.
	art.lathe([Vector2(0, 0), Vector2(0.02, 0), Vector2(0.02, 0.04), Vector2(0.026, 0.045), Vector2(0.026, 0.2), Vector2(0.03, 0.205), Vector2(0.03, 0.235), Vector2(0, 0.235)], Vector3(0.07, FLOOR + 0.94, -0.468), "#3a2417 r0.6", Vector3.ZERO, 16)
	for y: float in [0.0, 0.2]:
		art.lathe([Vector2(0.0205, 0), Vector2(0.031, 0), Vector2(0.031, 0.036), Vector2(0.0, 0.037)], Vector3(0.07, FLOOR + 0.94 + y, -0.468), brass, Vector3.ZERO, 16)
	# A label where the rifle was.
	art.box(Vector3(0.1, 0.05, 0.002), Vector3(0.21, FLOOR + 1.0, -0.488), "#d8caa6 r0.9", Vector3(0, 0, 4))
	art.text("OUT", 0.028, Vector3(0.21, FLOOR + 1.0, -0.486), "#2a2018 r0.9", "serif_bold", Vector3(0, 0, 4))
	# The compass on its bracket to starboard.
	art.box(Vector3(0.12, 0.012, 0.13), Vector3(0.47, FLOOR + 1.0, 0.0), oak)
	art.lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.053, 0.03), Vector2(0.049, 0.03), Vector2(0.047, 0.012), Vector2(0, 0.012)], Vector3(0.455, FLOOR + 1.006, 0.0), brass, Vector3.ZERO, 22)
	art.cylinder(0.046, 0.001, Vector3(0.455, FLOOR + 1.019, 0.0), "#ddd2b8 r0.7")
	for i: int in 8:
		var a := TAU * i / 8.0
		art.box(Vector3(0.002, 0.001, 0.014 if i % 2 == 0 else 0.008), Vector3(0.455 + sin(a) * 0.036, FLOOR + 1.02, cos(a) * 0.036), "#15130f r0.7", Vector3(0, rad_to_deg(a), 0))
	# Within easy reach of his hand, tucked in on one side.
	art.box(Vector3(0.1, 0.08, 0.11), Vector3(-0.475, FLOOR + 0.9, 0.05), "#4b2f1c r0.75")
	part(art.build(), Vector3.ZERO)
	_bottle = pivot(Vector3(-0.46, FLOOR + 0.9, 0.05))
	var glass_ := BowlingAssembly.new()
	glass_.rounded(Vector3(0.062, 0.15, 0.062), 0.01, Vector3(0, 0.055, 0), "#24382a r0.12 m0.1")
	glass_.lathe([Vector2(0.022, 0), Vector2(0.012, 0.012), Vector2(0.012, 0.035), Vector2(0.015, 0.037), Vector2(0.015, 0.044), Vector2(0, 0.044)], Vector3(0, 0.128, 0), "#24382a r0.12 m0.1", Vector3.ZERO, 12)
	glass_.cylinder(0.01, 0.022, Vector3(0, 0.18, 0), "#a07c50 r0.9")
	glass_.box(Vector3(0.05, 0.05, 0.001), Vector3(0.0315, 0.07, 0), "#d8caa6 r0.9", Vector3(0, 90, 0))
	glass_.text("Ink", 0.026, Vector3(0.0325, 0.07, 0), "#25356b r0.9", "serif_bold", Vector3(0, 90, 0))
	part(glass_.build(), Vector3.ZERO, _bottle)
	_needle = pivot(Vector3(0.455, FLOOR + 1.026, 0.0))
	box(Vector3(0.004, 0.0015, 0.07), Vector3.ZERO, "#2f4660 r0.3 m0.7", _needle)
	box(Vector3(0.007, 0.002, 0.012), Vector3(0, 0, -0.036), "#8c2f22 r0.5", _needle)
	_lid = pivot(Vector3(0, FLOOR + 0.42, 0.5))
	var seat := BowlingAssembly.new()
	seat.prism(PackedVector2Array([Vector2(-0.47, 0.31), Vector2(-0.52, 0.14), Vector2(-0.38, -0.03), Vector2(-0.15, -0.045), Vector2(0.15, -0.045), Vector2(0.38, -0.03), Vector2(0.52, 0.14), Vector2(0.47, 0.31)]), 0.026, Vector3(0, 0, 0), oak, Vector3(-90, 0, 0))
	part(seat.build(), Vector3.ZERO, _lid)
	_folded = pivot(Vector3(0, FLOOR + 0.3, 0.33))
	var gear := BowlingAssembly.new()
	gear.lathe([Vector2(0, 0), Vector2(0.012, 0.01), Vector2(0.03, 0.08), Vector2(0.026, 0.4), Vector2(0.006, 0.46), Vector2(0.006, 0.55), Vector2(0, 0.55)], Vector3(-0.27, 0.02, 0), "#23262c r0.9", Vector3(0, 0, -90), 10)
	gear.rounded(Vector3(0.26, 0.09, 0.15), 0.04, Vector3(-0.17, -0.05, 0.03), "#6e2a22 r0.95")
	gear.rounded(Vector3(0.24, 0.1, 0.15), 0.045, Vector3(0.14, -0.05, 0.03), "#4c5a4c r0.95")
	part(gear.build(), Vector3.ZERO, _folded)
	_umbrella = pivot(Vector3(0.34, FLOOR + 1.0, 0.34))
	_umbrella.rotation = Vector3(0.22, 0, 0.24)
	var brolly := BowlingAssembly.new()
	var dome := func(u: float, v: float) -> Vector3:
		var a := u * TAU
		var dip := absf(sin(a * 4.0))
		var r := v * 0.56 * (1.0 - 0.07 * (1.0 - dip) * v)
		return Vector3(sin(a) * r, 1.12 - 0.24 * v * v + 0.02 * (1.0 - dip) * v, cos(a) * r)
	brolly.add(MobyMastheadKit.cloth(48, 6, dome, null), Vector3.ZERO, "#23262c r0.9")
	brolly.tube([Vector3(0, -0.35, 0), Vector3(0, 1.17, 0)], 0.007, oak, 6)
	brolly.tube([Vector3(0, -0.35, 0), Vector3(0, -0.41, 0.01), Vector3(0, -0.42, 0.05), Vector3(0, -0.38, 0.065)], 0.01, "#ddd2b8 r0.5", 7)
	for i: int in 8:
		var a := TAU * i / 8.0 + PI / 8.0
		brolly.tube([Vector3(0, 0.86, 0), Vector3(sin(a) * 0.3, 1.03, cos(a) * 0.3)], 0.0025, iron, 4)
	part(brolly.build(), Vector3.ZERO, _umbrella)
	# A curved screen on a ring, to keep to windward of your head in a hard gale.
	_screen = pivot(Vector3(0, FLOOR + 1.28, 0))
	var weather := BowlingAssembly.new()
	var hide := func(u: float, v: float) -> Vector3:
		var a := lerpf(-0.75, 0.75, u) + PI * 0.75
		return Vector3(sin(a) * 0.575, 0.02 + v * 0.55, cos(a) * 0.575)
	weather.add(MobyMastheadKit.cloth(14, 2, hide, null), Vector3.ZERO, "#5b4a33 r0.85")
	for a: float in [-0.75, 0.0, 0.75]:
		var b := a + PI * 0.75
		weather.tube([Vector3(sin(b) * 0.585, -0.03, cos(b) * 0.585), Vector3(sin(b) * 0.585, 0.58, cos(b) * 0.585)], 0.011, iron, 6)
	part(weather.build(), Vector3.ZERO, _screen)
	_smoke = part(null, Vector3(-0.06, FLOOR + 1.2, -0.45))
	var plume := QuadMesh.new()
	plume.size = Vector2(0.16, 0.7)
	plume.center_offset = Vector3(0, 0.35, 0)
	_smoke.mesh = plume
	var mist := MobyMastheadKit.mist(Rect2(0.5, 0, 0.25, 1))
	mist.set_shader_parameter(&"tint", Color(0.62, 0.6, 0.57, 0.45))
	_smoke.material_override = mist
	_smoke.hide()
	_bowl = ball(0.007, Vector3(-0.058, FLOOR + 1.192, -0.458), "#ff7a30 g2.5")
	_bowl.hide()
	Blocks.add_shape(self, "Barrel", Vector3(1.1, 1.3, 1.1), Vector3(0, FLOOR + 0.65, 0))
	Blocks.add_shape(self, "Foot", Vector3(0.5, FLOOR, 0.5), Vector3(0, FLOOR / 2.0, 0.32))
	_places = {
		&"trumpet": Vector3(-0.21, FLOOR + 1.14, -0.46), &"pipe": Vector3(-0.065, FLOOR + 1.13, -0.46), &"telescope": Vector3(0.07, FLOOR + 1.13, -0.46), &"rifle": Vector3(0.21, FLOOR + 1.04, -0.48),
		&"compass": Vector3(0.455, FLOOR + 1.02, 0), &"bottle": Vector3(-0.46, FLOOR + 0.98, 0.05), &"locker": Vector3(0, FLOOR + 0.42, 0.32), &"screen": Vector3.ZERO, &"umbrella": Vector3(0.27, FLOOR + 1.35, 0.4),
	}


func _begin() -> void:
	sound("moby_masthead_hatch", Vector3(0, FLOOR, 0), -4.0)
	_mount.rotation = Vector3.ZERO
	looking = &""
	set_process(true)


func _finish() -> void:
	_put_glass(false)
	perch.field_of_view = 0.0
	_smoking = 0.0
	_glow = 0.0
	_smoke.hide()
	_bowl.hide()
	set_process(false)


func _process(delta: float) -> void:
	if glass:
		perch.field_of_view = lerpf(perch.field_of_view if perch.field_of_view > 0.0 else Settings.field_of_view, ZOOM, 1.0 - exp(-9.0 * delta))
	else: # The bottle widens the prospect.
		_glow = move_toward(_glow, 0.0, delta / 14.0)
		perch.field_of_view = 0.0 if _glow <= 0.0 else Settings.field_of_view + 5.0 * _glow * sin(_glow * 20.0)
	_mount.rotation.z = 0.03 * _glow * sin(Time.get_ticks_msec() * 0.0011)
	_screen.rotation.y = rotate_toward(_screen.rotation.y, _screen_goal, delta * 1.9)
	_places[&"screen"] = Vector3(0, FLOOR + 1.62, 0) + Basis(Vector3.UP, _screen.rotation.y) * Vector3(sin(PI * 0.75), 0, cos(PI * 0.75)) * 0.57
	_lid.rotation.x = move_toward(_lid.rotation.x, -1.25 if locker_open else 0.0, delta * 4.0)
	_swinging = move_toward(_swinging, 0.0, delta / 6.0)
	_needle.rotation.y = sin(Time.get_ticks_msec() * 0.0006) * 0.5 + _swinging * 5.0 * sin(_swinging * 21.0) + 1.1
	if _smoking > 0.0:
		_smoking -= delta
		(_smoke.material_override as ShaderMaterial).set_shader_parameter(&"gone", 0.35 + 0.25 * sin(_smoking * 1.7))
		if _smoking <= 0.0:
			_smoke.hide()
			_bowl.hide()
	var found: StringName = &""
	if not glass:
		var eye := to_local(perch.view.global_position)
		var ahead := -(global_basis.inverse() * perch.view.global_basis).z
		var best := REACH
		for id: StringName in _places:
			if id == &"umbrella" and not umbrella_up:
				continue
			var off := ahead.angle_to(_places[id] - eye)
			if off < best * (1.0 if id not in [&"trumpet", &"pipe", &"telescope", &"rifle"] else 0.6):
				best = off
				found = id
	if found != looking and not glass:
		looking = found
		perch.say_hint(HINT if found.is_empty() else THINGS[found] + "      [Space]  Use")


## Uses one of the THINGS.
func use_thing(id: StringName) -> void:
	match id:
		&"telescope":
			_put_glass(not glass)
		&"trumpet":
			_voice.speak("moby_masthead/trumpet_%d" % (randi() % 3 + 1))
		&"pipe":
			sound("moby_masthead_match", _places[id], -8.0)
			_smoking = 24.0
			_smoke.show()
			_bowl.show()
		&"rifle":
			Captions.say(self, "The rifle is out. So are the unicorns.", 3.5)
		&"compass":
			_swinging = 1.0
			sound("moby_masthead_vane", _places[id], -20.0, 1.7)
			Captions.say(self, "“Local attraction.” It is attracted to everything.", 3.5)
		&"bottle":
			nips += 1
			_glow = 1.0
			sound("moby_masthead_bottle", _places[id], -5.0)
			var tween := create_tween().set_trans(Tween.TRANS_SINE)
			tween.tween_property(_bottle, ^"position", Vector3(-0.2, EYE - 0.17, -0.12), 0.5)
			tween.tween_property(_bottle, ^"rotation:z", -1.5, 0.35)
			tween.tween_interval(0.9)
			tween.tween_property(_bottle, ^"rotation:z", 0.0, 0.3)
			tween.tween_property(_bottle, ^"position", Vector3(-0.46, FLOOR + 0.9, 0.05), 0.45)
			Captions.say(self, ["It is not ink.", "Well replenished. It is still not ink.", "The mathematics improve.", "Four perches from the pole, and quite warm."][mini(nips - 1, 3)], 4.0)
			fact("moby_case_bottle")
		&"locker":
			locker_open = not locker_open
			sound("moby_masthead_lid", _places[id], -6.0)
			if locker_open and not umbrella_up:
				Captions.say(self, "Comforters, coats and an umbrella.", 3.0)
				umbrella_up = true
				_umbrella.show()
				_folded.hide()
				sound("moby_masthead_brolly", _places[&"umbrella"], -5.0)
		&"umbrella":
			umbrella_up = false
			_umbrella.hide()
			_folded.show()
			sound("moby_masthead_brolly", _places[id], -8.0, 1.2)
		&"screen":
			screen_yaw = fposmod(screen_yaw + PI / 2.0, TAU)
			_screen_goal = wrapf(screen_yaw, -PI, PI)
			sound("moby_masthead_screen", _places[id], -6.0)


func _put_glass(now: bool) -> void:
	if glass == now:
		return
	glass = now
	var whales := MobyMastheadWhales.of(self)
	if now:
		sound("moby_masthead_spyglass", Vector3(0, EYE, -0.3), -8.0)
		_ring = MobyMastheadKit.eyepiece(self)
		perch.say_hint("[Mouse]  Look      [Space]  Shut the telescope")
		if whales != null:
			whales.watch(self, true)
	else:
		if _ring != null:
			_ring.queue_free()
			_ring = null
		if whales != null:
			whales.unwatch(self)
		looking = &""
