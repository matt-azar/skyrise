class_name MobyHoldLifebuoy
extends Prop
## Queequeg's coffin on two line-tubs. He got better, so it can be lain in, and then made
## into a life-buoy: the lid nailed, the seams caulked and pitched, thirty life-lines made
## fast, and the whole thing hung by its snap-spring. The work side is +Z, the head -X.

enum { OPEN, CAULK, PITCH, LINES, READY, HUNG }

const REST := 0.52 ## The coffin's bottom, on the tubs.
const UP := 1.58 ## And when it hangs.
const BEAM := 2.55
const EACH := 3 ## Lumps of oakum for each blow.
const TOTAL := MobyHoldCoffin.SEAMS * MobyHoldCoffin.PIECES
const PROMPTS: Array[String] = ["", "Caulk the seams", "Pay the seams with pitch", "Make fast the life-lines", "", ""]
const HINTS: Array[String] = ["", "[Space]  Strike the iron. Hold to keep time", "[Space]  Hold to pour the pitch", "[Space]  Make fast a line. Hold to go on", "", ""]
const SEAM_NAMES: Array[String] = ["Under the lid, tight.", "Between the planks, tight.", "Along the bottom, tight."]

var stage := OPEN
var oakum := 0
var pitch := 0
var lines := 0
var coffin: MobyHoldCoffin

var _carrier: Node3D
var _station: PropStation
var _berth: MobyHoldBerth
var _goods: Node3D
var _close: Interactable
var _nail: Interactable
var _strip: Interactable
var _hang: Interactable
var _trip: Interactable
var _slings: Node3D
var _lamp: OmniLight3D ## Only while working, which is done on the dark side.
var _iron: Node3D
var _mallet: Node3D
var _ladle: Node3D
var _pour: AudioStreamPlayer3D
var _inside: AudioStreamPlayer3D
var _dark: CanvasLayer
var _shade: ColorRect
var _wait := 0.0
var _poured := 0.0
var _busy := false
var _lid_moves := false ## The lid is being moved by something else than getting up.
var _shut := false


func _ready() -> void:
	remember()
	_carrier = pivot(Vector3(0, REST, 0))
	coffin = MobyHoldCoffin.make(false)
	_carrier.add_child(coffin)
	Blocks.add_shape(self, "Body", Vector3(2.06, 0.62, 0.62), Vector3(0, 0.31, 0))
	_make_goods()
	_berth = MobyHoldBerth.new()
	_berth.name = "Berth"
	_berth.bed = Vector3(0.6, 0.42, 2.0)
	_berth.tilt = 0.75
	_berth.position = Vector3(-0.74, REST + 0.08, 0)
	_berth.rotation.y = PI / 2.0
	add_child(_berth)
	_berth.used.connect(_lie_down)
	_station = station("", "", Vector3(1.9, 0.42, 0.62), Vector3(0, REST + 0.24, 0.06), Vector3(0, 1.35, 1.0), Vector3(0, REST + 0.2, 0.2))
	_station.field_of_view = 52.0
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_close = handle("Close the hatch", Vector3(0.4, 0.3, 0.7), Vector3(-0.3, REST + 0.62, 0), func(_player: Player) -> void: _shut_hatch(not _shut))
	_nail = handle("Nail down the lid", Vector3(1.7, 0.6, 0.12), Vector3(0.1, 0.55, -0.52), func(_player: Player) -> void: _nail_down())
	_strip = handle("Start the lid", Vector3(0.5, 0.12, 0.5), Vector3(-0.72, REST + 0.5, 0), func(_player: Player) -> void: _strip_down())
	_hang = handle("Hang it by the snap-spring", Vector3(1.5, 0.45, 0.66), Vector3(0.25, REST + 0.25, 0.06), func(_player: Player) -> void: _hoist())
	_trip = handle("Trip the snap-spring", Vector3(0.22, 0.6, 0.22), Vector3(1.18, 1.35, 0.3), func(_player: Player) -> void: _drop())
	_make_tools()
	_lamp = lamp(Vector3(0.5, 1.45, 1.1), Color("ffb870"), 0.7, 2.6)
	_lamp.visible = false
	_pour = loop("loop_moby_hold_pitch", Vector3(0, REST, 0.3), -6.0, 6.0)
	_inside = loop("loop_moby_hold_inside", Vector3(-0.7, REST + 0.3, 0), 0.0, 4.0)
	set_process(false)
	var seen := VisibleOnScreenNotifier3D.new()
	seen.aabb = AABB(Vector3(-1.2, 0.8, -0.5), Vector3(2.4, 1.7, 1.0))
	add_child(seen)
	seen.screen_entered.connect(func() -> void: set_process(true))
	_show()


func _make_goods() -> void:
	_goods = pivot(Vector3.ZERO, _carrier)
	var kit := MobyHoldKit.new()
	kit.box(Vector3(0.24, 0.09, 0.34), Vector3(-0.83, 0.075, 0), "canvas", 0.04) # Sail-cloth for a pillow
	for side: float in [-1.0, 1.0]:
		for i: int in 5:
			var x := -0.35 + i * 0.24
			MobyHoldBelongings.put(kit, "biscuit", Vector3(x, 0.1, side * (MobyHoldCoffin._out(x) - 0.045)))
			kit.from(Transform3D.IDENTITY)
	MobyHoldBelongings.put(kit, "flask", Vector3(-0.92, 0.12, 0.0), PI / 2.0)
	MobyHoldBelongings.put(kit, "bag", Vector3(0.86, 0.03, 0.0), 0.4, "#6d5f43")
	kit.ball(Vector3(0.09, 0.03, 0.08), Vector3(0.79, 0.17, 0.03), "earth", 8)
	kit.rod([Vector3(-0.4, 0.05, 0.14), Vector3(0.55, 0.05, 0.1)], 0.017, "pine", 7) # One of the paddles of his boat
	kit.box(Vector3(0.42, 0.014, 0.12), Vector3(0.7, 0.05, 0.08), "pine", 0.006, Vector3(0, 2, 0))
	kit.rod([Vector3(-0.35, 0.045, -0.16), Vector3(0.6, 0.045, -0.11)], 0.008, "iron", 6) # And the iron of his harpoon
	kit.plate([Vector2(0, 0), Vector2(0.11, 0.045), Vector2(0.09, 0), Vector2(0.11, -0.045)], 0.01, Vector3(-0.46, 0.045, -0.165), "steel", Vector3(-90, -3, 0))
	_goods.add_child(kit.node(9.0))


func _make_tools() -> void:
	_iron = pivot(Vector3.ZERO)
	var iron := MobyHoldKit.new() # Its edge is at the origin and it stands toward +Z.
	iron.plate([Vector2(-0.03, 0), Vector2(0.03, 0), Vector2(0.012, 0.07), Vector2(0.01, 0.14), Vector2(-0.01, 0.14), Vector2(-0.012, 0.07)], 0.009, Vector3.ZERO, "iron", Vector3(90, 0, 0))
	iron.turned([Vector2(0.01, 0), Vector2(0.018, 0.015), Vector2(0.018, 0.022), Vector2(0, 0.022)], Vector3(0, 0, 0.14), "steel", Vector3.BACK, 10)
	_iron.add_child(iron.node())
	_mallet = pivot(Vector3.ZERO)
	var mallet := MobyHoldKit.new() # Its face is at the origin, the head along Z and the handle to the right.
	mallet.turned([Vector2(0, 0), Vector2(0.026, 0), Vector2(0.028, 0.05), Vector2(0.024, 0.16), Vector2(0.028, 0.27), Vector2(0.026, 0.32), Vector2(0, 0.32)], Vector3.ZERO, "oak", Vector3.BACK, 12)
	for z: float in [0.012, 0.29]:
		mallet.turned([Vector2(0.0275, 0), Vector2(0.0285, 0), Vector2(0.0285, 0.018), Vector2(0.0275, 0.018)], Vector3(0, 0, z), "iron", Vector3.BACK, 12)
	mallet.rod([Vector3(0, 0, 0.16), Vector3(0.38, -0.05, 0.17)], 0.012, "pine", 7)
	_mallet.add_child(mallet.node())
	_ladle = pivot(Vector3.ZERO)
	var ladle := MobyHoldKit.new()
	ladle.turned([Vector2(0, -0.03), Vector2(0.03, -0.024), Vector2(0.045, 0), Vector2(0.041, 0), Vector2(0, -0.01)], Vector3(0, 0.05, 0.05), "iron", Vector3(0, 1, -0.7), 14)
	ladle.turned([Vector2(0.038, 0), Vector2(0, 0.001)], Vector3(0, 0.046, 0.05), "pitch", Vector3(0, 1, -0.7), 12)
	ladle.rod([Vector3(0.02, 0.06, 0.08), Vector3(0.16, 0.16, 0.24), Vector3(0.3, 0.2, 0.42)], 0.008, "iron", 6)
	ladle.rod([Vector3(0, 0.03, 0.02), Vector3(0, 0.005, 0.004)], 0.006, "pitch", 6)
	_ladle.add_child(ladle.node())
	for one: Node3D in [_iron, _mallet, _ladle]:
		one.visible = false
	_slings = pivot(Vector3.ZERO)
	var ropes := MobyHoldKit.new()
	for x: float in [-0.9, 1.1]:
		for side: float in [-1.0, 1.0]:
			ropes.rod([Vector3(x, BEAM - 0.02, 0), Vector3(x * 0.92, UP + 0.45, side * 0.24), Vector3(x * 0.92, UP + 0.1, side * 0.3), Vector3(x * 0.92, UP - 0.012, side * 0.2), Vector3(x * 0.92, UP - 0.014, 0)], 0.011, "rope", 6)
		ropes.ball(Vector3(0.07, 0.07, 0.07), Vector3(x, BEAM - 0.04, 0), "rope", 8)
	ropes.rod([Vector3(1.1, BEAM - 0.06, 0), Vector3(1.16, 2.1, 0.2), Vector3(1.18, 1.2, 0.3)], 0.007, "tarred", 6)
	ropes.turned([Vector2(0, 0), Vector2(0.02, 0.01), Vector2(0.022, 0.05), Vector2(0, 0.07)], Vector3(1.18, 1.14, 0.3), "bone", Vector3.UP, 9)
	ropes.rod([Vector3(1.06, BEAM - 0.02, 0.05), Vector3(1.0, BEAM - 0.12, 0.05), Vector3(1.12, BEAM - 0.16, 0.05), Vector3(1.14, BEAM - 0.06, 0.05)], 0.008, "iron", 6)
	_slings.add_child(ropes.node())


func _lid_away() -> Transform3D:
	# On its long edge against the far side, with the carving outward.
	return Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-104)), Vector3(0.02, -0.17, -0.47))


func _lid_on() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0, MobyHoldCoffin.HIGH, 0))


func _show() -> void:
	coffin.show_work(oakum, pitch, lines)
	if not _busy:
		coffin.lid.transform = _lid_away() if stage == OPEN else _lid_on()
		coffin.flap.rotation.z = 0.0
		_carrier.position.y = UP if stage == HUNG else REST
		_carrier.rotation = Vector3.ZERO
	_goods.visible = stage == OPEN
	_slings.visible = stage == HUNG
	_berth.enabled = stage == OPEN
	_berth.collision_layer = Seat.SEAT_LAYER if stage == OPEN else 0
	var working := stage in [CAULK, PITCH, LINES] and not _busy
	MobyHoldKit.allow(_station, working)
	_station.prompt = PROMPTS[stage]
	_station.hint = HINTS[stage]
	MobyHoldKit.allow(_close, _berth.sitter != null)
	MobyHoldKit.allow(_nail, stage == OPEN and not _busy and _berth.sitter == null)
	MobyHoldKit.allow(_strip, stage > OPEN and stage < HUNG and not _busy)
	MobyHoldKit.allow(_hang, stage == READY and not _busy)
	MobyHoldKit.allow(_trip, stage == HUNG and not _busy)


# Lying in it

func _lie_down(_player: Player) -> void:
	_busy = true
	_show()
	sound("moby_hold_lid", Vector3(0, REST, 0), -4.0)
	coffin.flap.rotation.z = -2.95
	var over := create_tween()
	over.tween_property(coffin.lid, "transform", Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-50)), Vector3(0, 0.75, -0.4)), 0.6).set_trans(Tween.TRANS_SINE)
	over.tween_property(coffin.lid, "transform", _lid_on(), 0.5).set_trans(Tween.TRANS_SINE)
	set_process(true)
	Captions.say(self, "Biscuit down both sides, water at the head, earth at the foot. He thought of everything.", 4.5)


func _shut_hatch(now: bool) -> void:
	_shut = now
	_close.prompt = "Open the hatch" if now else "Close the hatch"
	sound("moby_hold_lid", Vector3(-0.7, REST + 0.4, 0), -2.0, 1.15)
	create_tween().tween_property(coffin.flap, "rotation:z", 0.0 if now else -2.95, 0.7).set_trans(Tween.TRANS_SINE)
	if _dark == null:
		_dark = CanvasLayer.new()
		_dark.layer = 0 # Under the captions.
		_shade = ColorRect.new()
		_shade.color = Color(0.004, 0.003, 0.002, 0)
		_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
		_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_dark.add_child(_shade)
		add_child(_dark)
	create_tween().tween_property(_shade, "color:a", 0.93 if now else 0.0, 0.7)
	if now:
		_inside.play()
		Captions.say(self, "“Rarmai” (it will do; it is easy)", 5.0)
	else:
		_inside.stop()


func _get_up() -> void:
	if _shut:
		_shut_hatch(false)
		_shade.color.a = 0.0
	_inside.stop()
	sound("moby_hold_lid", Vector3(0, REST, 0), -6.0, 1.1)
	var off := create_tween()
	off.tween_property(coffin.lid, "transform", _lid_away(), 0.7).set_trans(Tween.TRANS_SINE)
	off.parallel().tween_property(coffin.flap, "rotation:z", 0.0, 0.7)
	await off.finished
	_busy = false
	_show()


## Runs while someone lies in it, works on it, or can see it hang.
func _process(delta: float) -> void:
	if stage == OPEN and _busy and _berth.sitter == null and coffin.lid.transform.is_equal_approx(_lid_on()) and not _lid_moves:
		_lid_moves = true
		await _get_up()
		_lid_moves = false
	if _berth.sitter != null and not _close.enabled:
		MobyHoldKit.allow(_close, true)
	if stage == HUNG and not _busy:
		var lean := MobyHoldLamp.roll(1.3)
		_carrier.rotation = Vector3(lean * 0.5, 0, 0)
		_slings.rotation = Vector3.ZERO
	elif _station.in_use():
		_work(delta)
	elif _berth.sitter == null and not _busy:
		set_process(false)


# The work

func _nail_down() -> void:
	_busy = true
	_lid_moves = true
	_show()
	sound("moby_hold_lid", Vector3(0, REST, 0), -4.0)
	var on := create_tween()
	on.tween_property(coffin.lid, "transform", Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-50)), Vector3(0, 0.75, -0.4)), 0.6).set_trans(Tween.TRANS_SINE)
	on.tween_property(coffin.lid, "transform", _lid_on(), 0.5).set_trans(Tween.TRANS_SINE)
	await on.finished
	_goods.visible = false
	for i: int in 6:
		sound("moby_hold_nail", Vector3(-0.9 + i * 0.36, REST + 0.42, 0.25), -4.0, 0.95 + 0.03 * i)
		await get_tree().create_timer(0.24).timeout
	stage = CAULK
	_busy = false
	_lid_moves = false
	Captions.say(self, "The lid is down. Now the seams, with oakum and an iron.", 3.0)
	_show()


func _strip_down() -> void:
	_busy = true
	_lid_moves = true
	stage = OPEN
	oakum = 0
	pitch = 0
	lines = 0
	_show()
	_goods.visible = true
	sound("moby_hold_lid", Vector3(0, REST, 0), -2.0, 0.9)
	var off := create_tween()
	off.tween_property(coffin.lid, "transform", _lid_away(), 0.8).set_trans(Tween.TRANS_SINE)
	await off.finished
	_busy = false
	_lid_moves = false
	Captions.say(self, "A coffin again. He keeps his things in it.", 3.0)
	_show()


func _begin() -> void:
	_wait = 0.25
	_place_tools(0.0)
	_lamp.visible = true
	set_process(true)


func _finish() -> void:
	_lamp.visible = false
	_pour.stop()
	for one: Node3D in [_iron, _mallet, _ladle]:
		one.visible = false


func _work(delta: float) -> void:
	_wait -= delta
	var held := _station.is_held()
	match stage:
		CAULK:
			if held and _wait <= 0.0:
				strike()
				_wait = 0.27
		PITCH:
			if held:
				if not _pour.playing:
					_pour.play()
				_poured += delta * 12.0
				if _poured >= 1.0:
					_poured -= 1.0
					pour()
			elif _pour.playing:
				_pour.stop()
		LINES:
			if held and _wait <= 0.0:
				make_fast()
				_wait = 0.3
	_place_tools(delta)


## One blow of the mallet on the caulking iron.
func strike() -> void:
	if stage != CAULK:
		return
	var before := oakum / MobyHoldCoffin.PIECES
	var along := float(oakum % MobyHoldCoffin.PIECES) / MobyHoldCoffin.PIECES
	sound("moby_hold_caulk", _seam_at(oakum), -3.0, [0.8, 0.9, 1.0][mini(before, 2)] * (1.0 + 0.42 * along))
	var blow := create_tween()
	blow.tween_property(_mallet.get_child(0), "position:z", 0.0, 0.05)
	blow.tween_property(_mallet.get_child(0), "position:z", 0.13, 0.16).set_trans(Tween.TRANS_SINE)
	if oakum == 0:
		Captions.say(self, "“This wooden mallet is the cork, and I’m the professor of musical glasses—tap, tap!”", 4.5)
	oakum = mini(oakum + EACH, TOTAL)
	coffin.show_work(oakum, pitch, lines)
	if oakum / MobyHoldCoffin.PIECES > before and oakum < TOTAL:
		Captions.say(self, SEAM_NAMES[before], 2.0)
	if oakum >= TOTAL:
		_next(PITCH, "Tight as a drum. Now the pitch, while it is hot.")


func pour() -> void:
	if stage != PITCH:
		return
	pitch = mini(pitch + 1, TOTAL)
	coffin.show_work(oakum, pitch, lines)
	if pitch >= TOTAL:
		_pour.stop()
		_next(LINES, "Black, and shining. Now thirty life-lines, with a Turk's head on each.")


func make_fast() -> void:
	if stage != LINES:
		return
	lines = mini(lines + 1, MobyHoldCoffin.LINES)
	coffin.show_work(oakum, pitch, lines)
	sound("moby_hold_line", Vector3(-0.9 + 1.8 * (lines % 13) / 13.0, REST + 0.3, 0.3), -5.0, randf_range(0.92, 1.1))
	if lines % 10 == 0 and lines < MobyHoldCoffin.LINES:
		Captions.say(self, "%d." % lines if lines != 10 else "Ten. The mates are safe.", 1.8)
	if lines >= MobyHoldCoffin.LINES:
		_next(READY, "Thirty lines, for thirty men. Ivy says not to worry about hers.")


func _next(to: int, words_now: String) -> void:
	stage = to
	_poured = 0.0
	Captions.say(self, words_now, 4.0)
	if to == READY:
		_station.leave()
		_show()
	else:
		_station.prompt = PROMPTS[stage]
		_station.say_hint(HINTS[stage])
		_wait = 0.7


func _seam_at(done: int) -> Vector3:
	var n := clampi(done, 0, TOTAL - 1)
	return MobyHoldCoffin.seam_point(n / MobyHoldCoffin.PIECES, float(n % MobyHoldCoffin.PIECES) / MobyHoldCoffin.PIECES) + Vector3(0, REST, 0)


func _place_tools(delta: float) -> void:
	var at := _seam_at(oakum if stage == CAULK else pitch)
	_iron.visible = stage == CAULK
	_mallet.visible = stage == CAULK
	_ladle.visible = stage == PITCH
	_iron.position = at
	_mallet.position = at + Vector3(0, 0, 0.165)
	if (_mallet.get_child(0) as Node3D).position.z == 0.0 and not _station.is_held():
		(_mallet.get_child(0) as Node3D).position.z = 0.13
	_ladle.position = at + Vector3(0, 0.02, 0.004)
	if stage == LINES:
		at = Vector3(lerpf(-0.5, 0.5, 0.5 + 0.5 * sin(lines * 0.21 - 1.5)), REST + 0.2, 0.3)
	var eye := Vector3(at.x * 0.8, 1.32, 1.02) if stage != LINES else Vector3(at.x, 1.5, 1.35)
	var goal := Transform3D(Basis.looking_at(at - eye), eye)
	var now := global_transform.affine_inverse() * _station.view.global_transform
	_station.aim(global_transform * (goal if delta <= 0.0 else now.interpolate_with(goal, 1.0 - exp(-4.0 * delta))))


# The life-buoy

func _hoist() -> void:
	_busy = true
	_show()
	sound("moby_hold_buoy_up", Vector3(0, 1.5, 0), -2.0)
	var up := create_tween()
	for i: int in 4:
		up.tween_property(_carrier, "position:y", lerpf(REST, UP, (i + 1) / 4.0) + 0.02, 0.42).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		up.tween_interval(0.2)
	up.tween_property(_carrier, "position:y", UP, 0.2)
	await up.finished
	stage = HUNG
	_busy = false
	_show()
	set_process(true)
	Captions.say(self, "It hangs, and turns a little. It would hold up thirty. It has held up one already.", 4.5)
	Pequod.enter(self, "coffin")


func _drop() -> void:
	_busy = true
	stage = READY
	_show()
	sound("moby_hold_buoy_down", Vector3(0, 1.0, 0), 0.0)
	var down := create_tween()
	down.tween_interval(0.08)
	down.tween_property(_carrier, "position:y", REST, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	down.parallel().tween_property(_carrier, "rotation", Vector3(0, 0, 0), 0.3)
	down.tween_property(_carrier, "position:y", REST + 0.05, 0.1)
	down.tween_property(_carrier, "position:y", REST, 0.1)
	await down.finished
	_busy = false
	_show()
	Captions.say(self, "The spring works. The tubs did not enjoy it.", 3.0)


func capture() -> Dictionary:
	return {"stage": stage, "oakum": oakum, "pitch": pitch, "lines": lines}


func restore(state: Dictionary) -> void:
	stage = clampi(int(state.get("stage", OPEN)), OPEN, HUNG)
	oakum = clampi(int(state.get("oakum", 0)), 0, TOTAL)
	pitch = clampi(int(state.get("pitch", 0)), 0, TOTAL)
	lines = clampi(int(state.get("lines", 0)), 0, MobyHoldCoffin.LINES)
	_busy = false
	_show()
	set_process(stage == HUNG)
