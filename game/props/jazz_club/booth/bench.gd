class_name LullBoothBench
extends Prop
## An amplifier that is always being mended. One of its five tubes stays dark, and one wire
## is loose. Swap the tube, hold the iron to the wire, and it sings again until tomorrow.

const FIRST := Vector3(-0.27, 0.891, -0.07)
const GAP := 0.075
const TUBES := 5
const LUG := Vector3(-0.1, 0.862, 0.085)
const WARM := 6.0 # Seconds until the iron melts solder.

enum Tube { GOOD, DEAD, OUT }

var on := false
var tubes: Array[int] = []
var loose := true
var chosen := 2
var heat := 0.0 # Of the iron.
var melted := 0.0

var _bottles: Array[Node3D] = []
var _fires: Array[MeshInstance3D] = []
var _iron: Node3D
var _tip: MeshInstance3D
var _wire: Node3D
var _puff: MeshInstance3D
var _mark: MeshInstance3D
var _cone: Node3D
var _station: PropStation
var _hum: AudioStreamPlayer3D
var _iron_on := false
var _warmth := 0.0 # Of the heaters.
var _done := false


func _ready() -> void:
	remember()
	for i: int in TUBES:
		var at := FIRST + Vector3(i * GAP, 0, 0)
		var bottle := pivot(at)
		var tall := 0.088 if i < 3 else 0.105
		cylinder(0.0165, 0.02, Vector3(0, 0.01, 0), "#17130f r0.24", bottle)
		lathe([Vector2(0.014, 0.02), Vector2(0.0205, 0.034), Vector2(0.0205, tall * 0.72), Vector2(0.014, tall * 0.92), Vector2(0.004, tall)], Vector3.ZERO, "#c9d6d8 r0.05 a0.25", bottle)
		box(Vector3(0.018, 0.034, 0.012), Vector3(0, 0.05, 0), "#4a4d52 r0.5 m0.5", bottle)
		lathe([Vector2(0.013, tall * 0.88), Vector2(0.004, tall * 0.985)], Vector3(0, 0.0006, 0), "#8d9296 r0.2 m0.9", bottle)
		_fires.append(cylinder(0.0035, 0.04, Vector3(0, 0.049, 0.008), "#3a2417 r0.5", bottle))
		_bottles.append(bottle)
		tubes.append(Tube.GOOD)
	tubes[2] = Tube.DEAD
	_mark = part(Shapes.lathe(PackedVector2Array([Vector2(0.023, 0), Vector2(0.026, 0), Vector2(0.026, 0.002), Vector2(0.023, 0.002)]), Blocks.material("#d9694f r0.4 g0.8")), FIRST)
	_mark.visible = false
	# The loose wire and the lug it belongs on.
	box(Vector3(0.012, 0.004, 0.016), LUG, "#b8924e r0.32 m0.9")
	_wire = pivot(LUG + Vector3(0.09, 0.0, 0.0))
	tube([Vector3(0, 0, 0), Vector3(-0.03, 0.026, 0.008), Vector3(-0.065, 0.022, 0.006), Vector3(-0.088, 0.004, 0.0)], 0.0028, "#a8442e r0.6", _wire)
	_puff = ball(0.02, LUG, "#d9d9d9 r1 a0.25")
	_puff.visible = false
	_iron = pivot(Vector3(0.32, 0.845, 0.08))
	cylinder(0.011, 0.1, Vector3(0, 0, 0.09), "#8a5a34 r0.5", _iron).rotation.x = PI / 2.0
	cylinder(0.007, 0.07, Vector3(0, 0, 0.005), "#c9c8c4 r0.3 m1", _iron).rotation.x = PI / 2.0
	_tip = cylinder(0.0035, 0.03, Vector3(0, 0, -0.045), "#7a5238 r0.4 m0.8", _iron)
	_tip.rotation.x = PI / 2.0
	tube([Vector3(0, 0, 0.14), Vector3(0.03, -0.02, 0.17), Vector3(0.12, -0.031, 0.12), Vector3(0.24, -0.031, 0.0)], 0.0035, "#1a1714 r0.8", _iron)
	# The speaker it drives: a bare cone, face up.
	lathe([Vector2(0.03, 0), Vector2(0.034, 0.02), Vector2(0.075, 0.05), Vector2(0.078, 0.056)], Vector3(0.14, 0.811, -0.12), "#3b4348 r0.5 m0.45")
	_cone = pivot(Vector3(0.14, 0.811, -0.12))
	lathe([Vector2(0.014, 0.03), Vector2(0.07, 0.054)], Vector3.ZERO, "#2a2320 r0.95", _cone)
	lathe([Vector2(0.018, 0.03), Vector2(0.012, 0.038), Vector2(0, 0.04)], Vector3.ZERO, "#4a3a2c r0.9", _cone)
	words("MONITOR AMP.", 0.012, Vector3(-0.06, 0.859, 0.0745), Color("241b18"), "typed")
	words("NOT AGAIN", 0.013, Vector3(-0.06, 0.842, 0.0745), Color("a8321f"), "hand")
	_hum = loop("loop_jazz_booth_amp", FIRST, -26.0, 5.0)
	_station = station("Mend the amplifier", "", Vector3(0.66, 0.2, 0.34), Vector3(-0.2, 0.92, -0.02), Vector3(-0.08, 1.34, 0.42), Vector3(-0.1, 0.88, -0.02))
	_station.field_of_view = 52.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_show)
	_station.finished.connect(func() -> void:
		_iron_on = false
		_show())
	_show()


func capture() -> Variant:
	return {"mended": is_mended(), "chosen": chosen}


## It dies again overnight, in another place.
func restore(state: Variant) -> void:
	tubes.assign([Tube.GOOD, Tube.GOOD, Tube.GOOD, Tube.GOOD, Tube.GOOD])
	tubes[(int((state as Dictionary).get("chosen", 0)) + 2) % TUBES] = Tube.DEAD
	loose = true
	_show()


func is_mended() -> bool:
	return not loose and tubes.all(func(tube_: int) -> bool: return tube_ == Tube.GOOD)


func switch_on(now: bool) -> void:
	on = now
	sound("jazz_booth_switch", FIRST, -10.0)
	if on:
		_hum.play()
	else:
		_hum.stop()
	_show()


## Pulls the chosen tube, or puts a new one where there is none.
func swap() -> void:
	match tubes[chosen]:
		Tube.OUT:
			tubes[chosen] = Tube.GOOD
			_bottles[chosen].visible = true
			_bottles[chosen].position.y = FIRST.y + 0.07
			create_tween().tween_property(_bottles[chosen], "position:y", FIRST.y, 0.3).set_trans(Tween.TRANS_SINE)
			sound("jazz_booth_tube", FIRST, -8.0)
		_:
			var was := tubes[chosen]
			tubes[chosen] = Tube.OUT
			sound("jazz_booth_tube", FIRST, -8.0, 1.25)
			var bottle := _bottles[chosen]
			var tween := create_tween()
			tween.tween_property(bottle, "position:y", FIRST.y + 0.09, 0.25).set_trans(Tween.TRANS_SINE)
			tween.tween_callback(func() -> void: bottle.visible = tubes[_bottles.find(bottle)] != Tube.OUT)
			if on and _warmth > 0.4 and was == Tube.GOOD:
				Captions.say(self, "Hot. And that one was working.")
			elif was == Tube.DEAD:
				Captions.say(self, "Shake it: it rattles. That was the one.")
	_show()


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"right"):
		chosen = posmod(chosen + 1, TUBES + 1)
	elif event.is_action_pressed(&"left"):
		chosen = posmod(chosen - 1, TUBES + 1)
	elif event.is_action_pressed(&"extra"):
		switch_on(not on)
	elif event.is_action_pressed(&"fire") and chosen < TUBES:
		swap()
	else:
		return
	sound("click", FIRST, -26.0, 1.4)
	_show()


func _show() -> void:
	_mark.visible = _station.in_use() and chosen < TUBES
	_mark.position = FIRST + Vector3(mini(chosen, TUBES - 1) * GAP, -0.004, 0)
	_wire.rotation.y = 0.55 if loose else 0.0
	_wire.position.y = LUG.y + (0.012 if loose else 0.0)
	_iron_on = _station.in_use() and chosen == TUBES
	if not _iron_on:
		_iron.position = Vector3(0.32, 0.845, 0.08)
		_iron.rotation = Vector3.ZERO
	for i: int in TUBES:
		if tubes[i] != Tube.OUT:
			_bottles[i].visible = true
	if _station.in_use():
		var line := "[A] [D]  Choose   "
		if chosen == TUBES:
			line += ("[Space]  Hold the iron to the loose wire   " if loose else "That joint is good.   ")
		else:
			line += "[Space]  %s   " % ("Put in a new tube" if tubes[chosen] == Tube.OUT else "Pull this tube")
		_station.say_hint(line + "[Q]  Switch %s" % ("off" if on else "on"))


func _process(delta: float) -> void:
	var goal := 1.0 if on else 0.0
	if not is_equal_approx(_warmth, goal):
		_warmth = move_toward(_warmth, goal, delta * 0.4)
		_burn()
	elif on and Engine.get_process_frames() % 30 == 0:
		_burn()
	heat = move_toward(heat, 1.0 if _station.in_use() else 0.0, delta / WARM)
	if _iron_on:
		_solder(delta)
	var good := on and is_mended() and _warmth >= 1.0
	if good:
		var band := LullBand.of(self)
		_cone.position.y = 0.811 + (sin(Time.get_ticks_msec() * 0.05) * 0.0012 if band != null and band.playing else 0.0)
	if good != _done:
		_done = good
		_hum.pitch_scale = 1.0 if good else 0.94
		if good:
			var band := LullBand.of(self)
			Captions.say(self, "It works. The stage comes out of it, the size of a saucer." if band != null and band.playing else "It works. A clean, warm hum. It will be dead again by tomorrow.")
			fact("jazz_booth_mended")


func _burn() -> void:
	for i: int in TUBES:
		var lit := _warmth if tubes[i] == Tube.GOOD else 0.0
		_fires[i].set_surface_override_material(0, Blocks.material("#ff7a2a r0.5 g3" if lit > 0.75 else ("#d8551a r0.5 g1.2" if lit > 0.35 else "#3a2417 r0.5")))


func _solder(delta: float) -> void:
	var held := _station.is_held()
	var goal := LUG + Vector3(0.0, 0.012, 0.052) if held else LUG + Vector3(0.05, 0.05, 0.09)
	_iron.position = _iron.position.lerp(goal, 1.0 - exp(-9.0 * delta))
	_iron.rotation = _iron.rotation.lerp(Vector3(-0.25, 0.1, 0), 1.0 - exp(-9.0 * delta))
	if not held or not loose:
		_puff.visible = false
		return
	if heat < 0.95:
		Captions.say(self, "The iron isn’t hot yet.", 0.5)
		return
	if melted == 0.0:
		sound("jazz_booth_solder", LUG, -8.0)
	melted += delta
	_puff.visible = true
	_puff.scale = Vector3.ONE * (0.4 + fposmod(melted * 1.5, 1.0))
	_puff.position = LUG + Vector3(0, 0.02 + 0.07 * fposmod(melted * 1.5, 1.0), 0)
	if melted > 1.8:
		melted = 0.0
		loose = false
		_puff.visible = false
		sound("click", LUG, -14.0)
		_show()
