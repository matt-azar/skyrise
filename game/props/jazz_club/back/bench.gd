class_name LullBackBench
extends LullBackProp
## The repair bench. Teddy's trumpet has a stuck second valve: unscrew it, draw it, wipe it,
## oil it, find the slot it sits in and close it up, then play the thing. Beside it are a
## reed to shave and a saxophone key that wants a new pad.

const TOP := 0.86
const BRASS := "#c79a4a r0.22 m0.95"
const SILVER := "#d6d6d2 r0.18 m1"
const HORN := Vector3(-0.08, TOP + 0.115, 0.03)
const REED := Vector3(0.5, TOP + 0.012, 0.1)
const PAD := Vector3(-0.6, TOP + 0.03, 0.08)
const FINGERS: Dictionary[int, String] = {0: "open", 1: "1", 2: "2", 3: "3"}
const SLOT := 2.2 # Where the piston's guide sits, in radians.

enum Step { CAP, LIFT, WIPE, OIL, SEAT, CLOSE, DONE }

const HINTS: Array[String] = [
	"The second valve sticks.      [A] [D]  Unscrew the cap, one hand and then the other      [Space]  Try it anyway",
	"Hold [W]  Draw the piston, straight up",
	"[A] [D]  Wipe it down",
	"[Space]  Oil it. Three drops",
	"[A] [D]  Turn it until the guide finds its slot      [S]  Let it down",
	"[D]  Screw the cap down",
	"[1] [2] [3]  Valves      [Space]  Blow      [W]  Play something",
]

var step := Step.CAP
var turns := 0
var drawn := 0.0
var wiped := 0
var drops := 0
var angle := 0.0
var reeds := 0 # Good ones made.
var thick := 1.0
var pads := 0
var pad_step := 0

var _horn: PropStation
var _valve: Node3D
var _cap: Node3D
var _dirt: MeshInstance3D
var _fingers: Array[Node3D] = []
var _rag: Node3D
var _oiler: Node3D
var _drop: MeshInstance3D
var _last := 0
var _busy := false
var _tag: Label3D
var _reed: PropStation
var _reed_tip: Node3D
var _knife: Node3D
var _curls: Node3D
var _pads: PropStation
var _key: Node3D
var _old_pad: Node3D
var _new_pad: Node3D
var _flame: MeshInstance3D
var _warm := 0.0


func _ready() -> void:
	remember()
	_build_horn()
	await FloorManager.breathe(self)
	_build_reed()
	_build_pad()
	_pose()
	set_process(false)


# --- The trumpet

func _build_horn() -> void:
	var made := BowlingAssembly.new()
	var y := 0.03
	made.tube([Vector3(-0.27, y, -0.026), Vector3(0.15, y, -0.026), Vector3(0.18, y - 0.008, -0.026), Vector3(0.19, y - 0.03, -0.026), Vector3(0.18, y - 0.052, -0.026), Vector3(0.15, y - 0.06, -0.026), Vector3(0.03, y - 0.06, -0.018)], 0.0062, BRASS, 10)
	made.tube([Vector3(0.09, y, -0.026), Vector3(0.152, y, -0.026)], 0.0075, SILVER, 10)
	made.tube([Vector3(0.09, y - 0.06, -0.026), Vector3(0.152, y - 0.06, -0.026)], 0.0075, SILVER, 10)
	made.tube([Vector3(-0.03, y - 0.06, 0.016), Vector3(-0.15, y - 0.06, 0.026), Vector3(-0.18, y - 0.052, 0.026), Vector3(-0.19, y - 0.03, 0.026), Vector3(-0.18, y - 0.008, 0.026), Vector3(-0.15, y, 0.026), Vector3(0.13, y, 0.026)], 0.0066, BRASS, 10)
	made.lathe([Vector2(0.0066, 0), Vector2(0.009, 0.06), Vector2(0.014, 0.11), Vector2(0.025, 0.15), Vector2(0.044, 0.175), Vector2(0.06, 0.184), Vector2(0.0615, 0.186), Vector2(0.06, 0.187), Vector2(0.042, 0.178), Vector2(0.022, 0.152), Vector2(0.011, 0.11), Vector2(0, 0.09)], Vector3(0.13, y, 0.026), BRASS, Vector3(0, 0, -90), 28)
	made.lathe([Vector2(0.013, 0), Vector2(0.0135, 0.004), Vector2(0.009, 0.02), Vector2(0.005, 0.03), Vector2(0.0055, 0.07)], Vector3(-0.335, y, -0.026), SILVER, Vector3(0, 0, -90), 18)
	for i: int in 3:
		var x := (i - 1) * 0.029
		made.cylinder(0.0115, 0.115, Vector3(x, 0, 0), BRASS, Vector3.ZERO, 20)
		made.cylinder(0.013, 0.012, Vector3(x, -0.06, 0), SILVER, Vector3.ZERO, 20)
	made.tube([Vector3(0.0, 0.012, 0.01), Vector3(0.0, 0.012, 0.05), Vector3(0.0, -0.008, 0.056), Vector3(0.0, -0.012, 0.01)], 0.005, BRASS, 8)
	made.tube([Vector3(0.03, 0.02, -0.026), Vector3(0.03, 0.036, -0.026), Vector3(0.05, 0.05, -0.026), Vector3(0.068, 0.036, -0.026)], 0.0028, SILVER, 6)
	for x: float in [-0.12, 0.1]: # The cradle it lies in.
		made.prism(PackedVector2Array([Vector2(-0.05, -0.105), Vector2(0.05, -0.105), Vector2(0.05, -0.02), Vector2(0.03, -0.038), Vector2(-0.03, -0.038), Vector2(-0.05, -0.02)]), 0.018, Vector3(x, -0.005, 0), "#6b4629 r0.6", Vector3(0, 90, 0))
	put(made, self, HORN)
	for i: int in 3:
		var finger := pivot(HORN + Vector3((i - 1) * 0.029, 0.058, 0))
		if i != 1:
			_cap_mesh(finger)
		var stem := pivot(Vector3.ZERO, finger)
		stem.name = "Stem"
		cylinder(0.0024, 0.03, Vector3(0, 0.018, 0), SILVER, stem)
		cylinder(0.0085, 0.004, Vector3(0, 0.034, 0), "#efe9da r0.2", stem)
		_fingers.append(stem)
	_valve = _fingers[1].get_parent() as Node3D # The second one comes out whole.
	_cap = pivot(Vector3.ZERO, _valve)
	_cap_mesh(_cap)
	var piston := BowlingAssembly.new()
	piston.cylinder(0.0102, 0.075, Vector3(0, -0.048, 0), SILVER, Vector3.ZERO, 20)
	for spot: Array in [[0.0, -0.03], [2.0, -0.05], [3.6, -0.066]]: # Ports through it, and its brass guide.
		piston.cylinder(0.005, 0.0012, Vector3(sin(float(spot[0])) * 0.0098, float(spot[1]), cos(float(spot[0])) * 0.0098), "#4a3414 r0.5", Vector3(90, rad_to_deg(float(spot[0])), 0), 10)
	piston.box(Vector3(0.004, 0.012, 0.004), Vector3(0, -0.014, 0.0105), "#d9694f r0.4")
	put(piston, _valve)
	_dirt = cylinder(0.0104, 0.055, Vector3(0, -0.045, 0), "#3c4a34 r0.9 a0.75", _valve)
	_dirt.mesh = _dirt.mesh.duplicate()
	(_dirt.mesh as CylinderMesh).material = Blocks.paint("#3c4a34 r0.9 a0.75").duplicate()
	_rag = pivot(Vector3(0.15, TOP + 0.01, 0.22))
	part(LullBackCloth.skirt([Vector2(0.055, 0), Vector2(0.045, 0.012), Vector2(0.02, 0.02), Vector2(0.004, 0.022)], Vector2(1, 0.8), 5, 0.3, Blocks.material("#b9a27e r1")), Vector3.ZERO, _rag)
	_oiler = pivot(Vector3(-0.3, TOP, 0.2))
	var bottle := BowlingAssembly.new()
	bottle.lathe([Vector2(0.014, 0), Vector2(0.015, 0.045), Vector2(0.007, 0.055), Vector2(0.007, 0.062), Vector2(0.002, 0.085), Vector2(0, 0.086)], Vector3.ZERO, "#8a5a24 r0.12", Vector3.ZERO, 16)
	bottle.cylinder(0.0152, 0.022, Vector3(0, 0.024, 0), "#e6dabd r0.8", Vector3.ZERO, 16)
	put(bottle, _oiler)
	_drop = ball(0.0028, Vector3.ZERO, "#c9a24a r0.1 a0.8")
	_drop.hide()
	var tag := box(Vector3(0.07, 0.001, 0.036), Vector3(0.24, TOP + 0.003, 0.17), "#e9dfc4 r0.9")
	tag.rotation.y = 0.2
	_tag = words("Marsh. No. 2 sticks", 0.0105, Vector3(0.24, TOP + 0.0045, 0.17), Color("2a2f4a"), "hand")
	_tag.rotation = Vector3(-PI / 2.0, 0.2, 0)
	_horn = station("Mend the trumpet", "", Vector3(0.62, 0.22, 0.2), HORN + Vector3(0, -0.01, 0), HORN + Vector3(0.0, 0.25, 0.34), HORN + Vector3(0, 0.03, 0))
	_horn.field_of_view = 44.0
	_horn.began.connect(func() -> void:
		_last = 0
		_horn.say_hint(HINTS[step])
		set_process(true))
	_horn.finished.connect(_stop)
	_horn.pressed.connect(_on_horn)


func _cap_mesh(on: Node3D) -> void:
	part(BarMesh.shared("lull back valve cap", func() -> Mesh:
		var made := BowlingAssembly.new()
		made.lathe([Vector2(0.0132, 0), Vector2(0.0138, 0.003), Vector2(0.0138, 0.009), Vector2(0.011, 0.013), Vector2(0.004, 0.014)], Vector3(0, -0.006, 0), SILVER, Vector3.ZERO, 20)
		for i: int in 14:
			var a := TAU * i / 14.0
			made.box(Vector3(0.0016, 0.007, 0.0016), Vector3(sin(a) * 0.0138, 0, cos(a) * 0.0138), "#a8a8a4 r0.3 m1")
		return made.build()), Vector3.ZERO, on)


func _stop() -> void:
	set_process(false)
	_pose()


func _go(to: Step) -> void:
	step = to
	_last = 0
	if _horn.in_use():
		_horn.say_hint(HINTS[step])
	_pose()


## Puts everything where the step so far says it is.
func _pose() -> void:
	_cap.rotation.y = turns * 1.1
	var up := 0.0
	match step:
		Step.CAP:
			up = turns * 0.0012
		Step.LIFT:
			up = 0.0075 + drawn * 0.115
		Step.WIPE, Step.OIL:
			up = 0.1225
		Step.SEAT:
			up = 0.09
		Step.CLOSE:
			up = 0.006 - turns * 0.0012
	_valve.position = HORN + Vector3(0, 0.058 + up, 0.0)
	_valve.rotation.y = angle if step == Step.SEAT else (0.0 if step in [Step.CAP, Step.CLOSE, Step.DONE] else 0.5)
	((_dirt.mesh as CylinderMesh).material as StandardMaterial3D).albedo_color.a = clampf(0.75 - wiped * 0.19, 0.0, 0.75)
	_dirt.visible = wiped < 4 and step != Step.DONE
	_tag.text = "Marsh. No. 2 sticks" if step != Step.DONE else "Marsh. FIXED. Be on time"
	_horn.prompt = "Mend the trumpet" if step != Step.DONE else "Play the trumpet"


func _on_horn(event: InputEvent) -> void:
	if _busy or event.is_echo():
		return
	var way := 1 if event.is_action_pressed(&"right") else -1 if event.is_action_pressed(&"left") else 0
	var press := event.is_action_pressed(&"fire")
	match step:
		Step.CAP:
			if way != 0 and way != _last:
				_last = way
				turns += 1
				sound("jazz_back_thread", HORN, -12.0, 1.0 + turns * 0.02)
				_pose()
				if turns >= 6:
					turns = 0
					drawn = 0.0
					_go(Step.LIFT)
			elif press:
				_blow("stuck")
		Step.WIPE:
			if way != 0 and way != _last:
				_last = way
				wiped += 1
				sound("hotel_wipe", HORN, -16.0, 1.2)
				_wave(way)
				if wiped >= 4:
					drops = 0
					_go(Step.OIL)
		Step.OIL:
			if press:
				_oil()
		Step.SEAT:
			if event.is_action_pressed(&"back"):
				if absf(wrapf(angle - SLOT, -PI, PI)) < 0.24:
					angle = SLOT
					sound("jazz_back_valve", HORN, -4.0)
					turns = 0
					_go(Step.CLOSE)
				else:
					sound("click", HORN, -14.0, 0.7)
					say("It won’t go. The guide isn’t over the slot yet.")
		Step.CLOSE:
			if way == 1:
				turns += 1
				sound("jazz_back_thread", HORN, -12.0, 1.1 - turns * 0.02)
				_pose()
				if turns >= 4:
					turns = 0
					_go(Step.DONE)
					say("There. All three move like they were poured.")
		Step.DONE:
			var valve := Captions.picked(event)
			if valve >= 0 and valve < 3:
				_finger(valve)
				sound("jazz_back_valve", HORN, -12.0, 1.3)
			elif press:
				_blow(FINGERS[_held()])
			elif event.is_action_pressed(&"forward"):
				_busy = true
				sound("jazz_back_horn_phrase", HORN, -1.0)
				for one: int in [0, 1, 2, 0, 1, 2]:
					_finger(one)
					await after(0.42)
				_busy = false


## Which valve is down on the keyboard, 1 to 3, or 0.
func _held() -> int:
	for i: int in 3:
		if Input.is_physical_key_pressed(KEY_1 + i):
			return i + 1
	return 0


func _finger(which: int) -> void:
	var tween := create_tween()
	tween.tween_property(_fingers[which], "position:y", -0.016, 0.05)
	tween.tween_property(_fingers[which], "position:y", 0.0, 0.16)


func _blow(which: String) -> void:
	sound("jazz_back_horn_" + which, HORN, -2.0)
	if which == "stuck":
		_finger(0)
		say("Two notes at once, and neither of them wants to be there.")


func _wave(way: int) -> void:
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	var at := _valve.position + Vector3(0, -0.05, 0.012)
	tween.tween_property(_rag, "position", at + Vector3(way * 0.02, 0.012, 0), 0.12)
	tween.tween_property(_rag, "position", at - Vector3(way * 0.02, 0.012, 0), 0.12)
	tween.tween_property(_rag, "position", Vector3(0.15, TOP + 0.01, 0.22), 0.25)
	_pose()


func _oil() -> void:
	_busy = true
	var over := _valve.position + Vector3(0.005, 0.045, 0.012)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_oiler, "transform", Transform3D(Basis(Vector3.BACK, 2.7), over + Vector3(0.03, 0.05, 0)), 0.25)
	await tween.finished
	_drop.position = over
	_drop.show()
	sound("pier_story_oil", over, -14.0)
	var fall := create_tween()
	fall.tween_property(_drop, "position:y", _valve.position.y - 0.02, 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	fall.tween_callback(_drop.hide)
	fall.tween_property(_oiler, "transform", Transform3D(Basis.IDENTITY, Vector3(-0.3, TOP, 0.2)), 0.25)
	await fall.finished
	drops += 1
	_busy = false
	if drops >= 3:
		angle = 0.0
		_go(Step.SEAT)


func _process(delta: float) -> void:
	if _horn.in_use():
		var stick := _horn.stick()
		if step == Step.LIFT:
			drawn = clampf(drawn + (delta * 0.8 if stick.y < -0.3 else -delta * 0.5), 0.0, 1.0)
			_pose()
			if drawn >= 1.0:
				sound("jazz_back_valve", HORN, -9.0, 1.2)
				wiped = 0
				_go(Step.WIPE)
		elif step == Step.SEAT and stick.x != 0.0:
			var before := absf(wrapf(angle - SLOT, -PI, PI)) < 0.24
			angle = wrapf(angle + stick.x * delta * 1.9, -PI, PI)
			_pose()
			if not before and absf(wrapf(angle - SLOT, -PI, PI)) < 0.24: # It can be felt.
				sound("click", HORN, -13.0, 1.6)
	elif _pads.in_use() and pad_step == 1:
		var held := _pads.is_held()
		_warm = clampf(_warm + delta * (0.6 if held else -0.4), 0.0, 1.0)
		_new_pad.position = PAD + (Vector3(0.12, 0.085, 0.0) if held else Vector3(0.1, 0.03, 0.06))
		if _warm >= 1.0:
			_warm = 0.0
			pad_step = 2
			_pad_hint()
	elif not _reed.in_use() and not _pads.in_use():
		set_process(false)


# --- The reed

func _build_reed() -> void:
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.05, 0.01, 0.12), 0.004, REED + Vector3(0, -0.006, 0), "#3a2a1e r0.4")
	made.box(Vector3(0.0145, 0.0035, 0.045), REED + Vector3(0, 0.0015, 0.022), "#d8b56a r0.6")
	for i: int in 3:
		made.box(Vector3(0.016, 0.004, 0.072), REED + Vector3(0.09 + i * 0.022, -0.009, 0.01), "#cfa85c r0.6", Vector3(0, i * 9 - 8, 0))
	put(made)
	_reed_tip = pivot(REED)
	var tip := BowlingAssembly.new()
	tip.prism(PackedVector2Array([Vector2(-0.00725, 0), Vector2(0.00725, 0), Vector2(0.00725, 0.026), Vector2(0.004, 0.0315), Vector2(-0.004, 0.0315), Vector2(-0.00725, 0.026)]), 0.003, Vector3(0, 0.0015, 0), "#e6c988 r0.6", Vector3(-90, 0, 0))
	put(tip, _reed_tip)
	_knife = pivot(REED + Vector3(-0.07, 0.0, 0.03))
	var knife := BowlingAssembly.new()
	knife.box(Vector3(0.012, 0.001, 0.07), Vector3(0, 0, -0.035), "#d6d6d2 r0.15 m1")
	knife.rounded(Vector3(0.016, 0.012, 0.09), 0.005, Vector3(0, 0, 0.045), "#5a2f1c r0.4")
	put(knife, _knife)
	_curls = pivot(REED)
	_reed = station("Trim a reed", "", Vector3(0.24, 0.1, 0.18), REED + Vector3(0.03, 0.03, 0.01), REED + Vector3(0, 0.27, 0.17), REED)
	_reed.field_of_view = 42.0
	_reed.began.connect(_reed_hint)
	_reed.finished.connect(_pose)
	_reed.pressed.connect(func(event: InputEvent) -> void:
		if _busy or event.is_echo():
			return
		if event.is_action_pressed(&"fire"):
			_shave()
		elif event.is_action_pressed(&"forward"):
			_try_reed())


func _reed_hint() -> void:
	_reed.say_hint("[Space]  Shave a little off the tip      [W]  Try it on the mouthpiece      [Esc]  Leave it")


func _shave() -> void:
	_busy = true
	thick = maxf(thick - 0.13, 0.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_knife, "transform", Transform3D(Basis(Vector3.UP, 1.35), REED + Vector3(0.035, 0.006, 0.0)), 0.12)
	tween.tween_callback(sound.bind("jazz_back_shave", REED, -10.0, randf_range(0.95, 1.1)))
	tween.tween_property(_knife, "position", REED + Vector3(0.035, 0.004, -0.03), 0.2)
	tween.tween_property(_knife, "transform", Transform3D(Basis.IDENTITY, REED + Vector3(-0.07, 0.0, 0.03)), 0.2)
	await tween.finished
	var curl := tube([Vector3(0, 0, 0), Vector3(0.004, 0.004, 0), Vector3(0.008, 0.001, 0.002), Vector3(0.005, -0.001, 0.004)], 0.0008, "#e6c988 r0.8", _curls)
	curl.position = Vector3(randf_range(-0.05, 0.05), -0.009, randf_range(-0.07, -0.04))
	_reed_tip.scale.y = maxf(thick, 0.15)
	_busy = false


func _try_reed() -> void:
	_busy = true
	if thick > 0.55:
		sound("jazz_back_reed_hard", REED, -4.0)
		say("Mostly breath. It’s still a plank.")
	elif thick > 0.22:
		sound("jazz_back_reed_good", REED, -3.0)
		reeds += 1
		say("That one speaks. You put it in the box marked GOOD ONES." if reeds == 1 else "Good ones: %d." % reeds)
		await after(1.6)
		_new_reed()
	else:
		sound("jazz_back_reed_thin", REED, -6.0)
		say("Too thin, and it’s telling everyone. It goes in the box for practice.")
		await after(1.0)
		_new_reed()
	await after(0.5)
	_busy = false


func _new_reed() -> void:
	thick = 1.0
	_reed_tip.scale.y = 1.0


# --- The pad

func _build_pad() -> void:
	_key = pivot(PAD)
	var key := BowlingAssembly.new() # A key cup on its arm, held in a clamp, open side up.
	key.lathe([Vector2(0, 0), Vector2(0.024, 0.0), Vector2(0.0265, 0.003), Vector2(0.0265, 0.011), Vector2(0.0245, 0.011), Vector2(0.024, 0.004), Vector2(0, 0.004)], Vector3.ZERO, BRASS, Vector3.ZERO, 24)
	key.tube([Vector3(-0.025, 0.004, 0), Vector3(-0.07, 0.006, 0), Vector3(-0.1, 0.003, 0.01)], 0.0035, BRASS, 8)
	key.tube([Vector3(-0.1, 0.003, -0.05), Vector3(-0.1, 0.003, 0.05)], 0.004, BRASS, 8)
	key.rounded(Vector3(0.03, 0.03, 0.05), 0.004, Vector3(-0.1, -0.014, 0), "#6b4629 r0.6")
	put(key, _key)
	_old_pad = pivot(PAD + Vector3(0, 0.006, 0))
	_pad_mesh(_old_pad, "#6a5a42 r0.9")
	_new_pad = pivot(PAD + Vector3(0.1, -0.026, 0.06))
	_pad_mesh(_new_pad, "#ead9b8 r0.6")
	var lamp_ := BowlingAssembly.new() # A spirit lamp.
	lamp_.lathe([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.03, 0.014), Vector2(0.02, 0.03), Vector2(0.008, 0.034), Vector2(0.008, 0.042), Vector2(0, 0.042)], PAD + Vector3(0.12, -0.03, 0), "#8fb0b8 r0.08", Vector3.ZERO, 18)
	put(lamp_)
	_flame = part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.004, 0.005), Vector2(0.0045, 0.012), Vector2(0.002, 0.024), Vector2(0, 0.032)]), Blocks.material("#7fb4ff g2.2 a0.7"), 10), PAD + Vector3(0.12, 0.012, 0))
	_flame.hide()
	_pads = station("Seat a new pad", "", Vector3(0.3, 0.12, 0.2), PAD + Vector3(0.03, 0.03, 0.02), PAD + Vector3(0.03, 0.29, 0.25), PAD + Vector3(0.03, 0.01, 0))
	_pads.field_of_view = 44.0
	_pads.began.connect(func() -> void:
		if pad_step >= 4:
			pad_step = 0
			_pad_pose()
		_pad_hint())
	_pads.finished.connect(func() -> void: _flame.hide())
	_pads.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and not event.is_echo() and not _busy:
			_do_pad())


func _pad_mesh(on: Node3D, paint: String) -> void:
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0, 0), Vector2(0.0235, 0), Vector2(0.024, 0.002), Vector2(0.0225, 0.005), Vector2(0, 0.0055)], Vector3.ZERO, paint, Vector3.ZERO, 22)
	made.cylinder(0.005, 0.0012, Vector3(0, 0.0058, 0), SILVER, Vector3.ZERO, 12)
	put(made, on)


func _pad_hint() -> void:
	_flame.visible = pad_step == 1
	_pads.say_hint(["[Space]  Pry out the old pad", "Hold [Space]  Warm the shellac on the new one", "[Space]  Press it into the cup", "[Space]  Close the key and blow", "[Esc]  Step away"][pad_step])
	set_process(true)


func _do_pad() -> void:
	match pad_step:
		0:
			_busy = true
			sound("jazz_back_shave", PAD, -10.0, 0.7)
			var tween := create_tween().set_trans(Tween.TRANS_SINE)
			tween.tween_property(_old_pad, "position", PAD + Vector3(-0.02, 0.05, 0.05), 0.25)
			tween.tween_property(_old_pad, "position", PAD + Vector3(-0.03, -0.028, 0.12), 0.25)
			await tween.finished
			say("Hard as a biscuit. It’s been leaking since the war.")
			pad_step = 1
			_warm = 0.0
			_busy = false
		2:
			_busy = true
			var tween := create_tween().set_trans(Tween.TRANS_SINE)
			tween.tween_property(_new_pad, "position", PAD + Vector3(0, 0.03, 0), 0.2)
			tween.tween_property(_new_pad, "position", PAD + Vector3(0, 0.006, 0), 0.15)
			await tween.finished
			sound("jazz_back_valve", PAD, -8.0, 0.8)
			pad_step = 3
			_busy = false
		3:
			pad_step = 4
			pads += 1
			sound("jazz_back_sax_good", PAD, -3.0)
			say("Low, round, and no draft. Smoke will think he’s improved." if pads == 1 else "Another one that holds its breath.")
	_pad_hint()


func _pad_pose() -> void:
	_old_pad.position = PAD + (Vector3(0, 0.006, 0) if pad_step == 0 else Vector3(-0.03, -0.028, 0.12))
	_new_pad.position = PAD + (Vector3(0, 0.006, 0) if pad_step >= 3 else Vector3(0.1, -0.026, 0.06))


func capture() -> Dictionary:
	return {"step": step, "turns": turns, "wiped": wiped, "drops": drops, "angle": angle, "reeds": reeds, "thick": thick, "pads": pads, "pad_step": pad_step}


func restore(state: Dictionary) -> void:
	step = int(state.get("step", 0)) as Step
	turns = int(state.get("turns", 0))
	wiped = int(state.get("wiped", 0))
	drops = int(state.get("drops", 0))
	angle = float(state.get("angle", 0.0))
	reeds = int(state.get("reeds", 0))
	thick = float(state.get("thick", 1.0))
	pads = int(state.get("pads", 0))
	pad_step = int(state.get("pad_step", 0))
	drawn = 0.0
	_reed_tip.scale.y = maxf(thick, 0.15)
	_pad_pose()
	_pose()
