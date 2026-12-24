class_name HauntedDrawers
extends HauntedProp
## The cold room's fifteen drawers. Most hold something that is not a body.
## Number 8 sticks: knock back as often as it knocks, three times, and it opens.

const COLUMNS := 5
const ROWS := 3
const WIDE := 0.82
const HIGH := 0.58
const DEEP := 1.0
const FRONT := 0.52
const LOW := 0.22
const OUT := 0.86
const STUCK := 7 # The eighth.
const ROUNDS := 3

const LABELS: Array[String] = ["UMBRELLAS", "ICE, HAT", "LOAF", "DRAWERS", "SNOW", "MOTHS", "LEFT SHOES", "", "DO NOT WAKE", "HEAVEN, SHORT 2 CENTS", "ECHO", "NIGHT", "MR. FITCH", "SPARE LIGHT", "RIVER"]
const REMARKS: Array[String] = [
	"Umbrellas, eleven. One is still wet.", "A block of ice in a top hat. It lifted the brim.", "A loaf of bread, warm. It has been here since 1902.",
	"A drawer of drawers. The smallest one is locked.", "It is snowing in there. Only in there.", "They were asleep. They go back when it is dark.",
	"Six left shoes. Somebody hopped home.", "", "A made bed, very small. A card: Back at eight.", "Letters to Heaven, all short two cents.",
	"Empty. You say hello. It says hello first.", "The night, about a foot of it, neatly folded.", "A goldfish in a monocle. He was a client.",
	"A light bulb, on. Nobody has found the wire.", "Damp, and the smell of a river. A card.",
]

var opened: Array[bool] = []
var freed := false

var _slides: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _knocks := 0 # What the drawer knocked last.
var _yours := 0
var _round := 0
var _wait := 0.0
var _next := 12.0
var _snow: CPUParticles3D
var _fish: Node3D
var _voice: Voice


func _ready() -> void:
	remember()
	for i: int in COLUMNS * ROWS:
		_make(i)
		opened.append(false)
	_voice = Voice.add_to(self, _middle(STUCK))


static func _middle(i: int) -> Vector3:
	return Vector3((i % COLUMNS - (COLUMNS - 1) / 2.0) * WIDE, LOW + (ROWS - 1 - i / COLUMNS) * HIGH + HIGH / 2.0, FRONT)


func _make(i: int) -> void:
	var slide := pivot(_middle(i))
	var steel := "#9aa09c r0.35 m0.7"
	rounded(Vector3(WIDE - 0.05, HIGH - 0.05, 0.035), 0.012, Vector3(0, 0, 0.0), "#c8ccc0 r0.35", slide)
	rounded(Vector3(WIDE - 0.13, HIGH - 0.13, 0.012), 0.005, Vector3(0, 0, 0.02), "#bcc0b4 r0.35", slide)
	tube([Vector3(-0.1, -0.1, 0.02), Vector3(-0.1, -0.1, 0.06), Vector3(0.1, -0.1, 0.06), Vector3(0.1, -0.1, 0.02)] as Array[Vector3], 0.01, "haunted_brass", slide)
	rounded(Vector3(0.24, 0.085, 0.006), 0.002, Vector3(0, 0.1, 0.028), "haunted_brass", slide)
	rounded(Vector3(0.22, 0.067, 0.006), 0.002, Vector3(0, 0.1, 0.03), "#e8dfc4 r0.9", slide)
	words(str(i + 1), 0.036, Vector3(-0.087, 0.1, 0.034), Color("7a2420"), "serif_bold", slide)
	var label := words(LABELS[i], 0.022 if LABELS[i].length() < 12 else 0.0145, Vector3(0.018, 0.1, 0.034), Color("2a1c10"), "typed", slide)
	label.width = 9999.0
	var tray := pivot(Vector3(0, -0.19, -0.44), slide)
	for piece: Array in [[Vector3(WIDE - 0.12, 0.012, 0.86), Vector3.ZERO], [Vector3(0.01, 0.1, 0.86), Vector3(-0.345, 0.05, 0)], [Vector3(0.01, 0.1, 0.86), Vector3(0.345, 0.05, 0)], [Vector3(WIDE - 0.12, 0.1, 0.01), Vector3(0, 0.05, -0.43)]]:
		box(piece[0], piece[1], steel, tray)
	_fill(i, tray)
	tray.visible = false
	slide.set_meta(&"tray", tray)
	var use := handle("", Vector3(WIDE - 0.06, HIGH - 0.06, 0.12), Vector3(0, 0, 0.03), func(_by: Player) -> void: _use(i), slide)
	_slides.append(slide)
	_handles.append(use)
	use.prompt = "Knock back" if i == STUCK else "Open drawer %d" % (i + 1)


func _fill(i: int, tray: Node3D) -> void:
	match i:
		0:
			for n: int in 8:
				var color: String = ["#1c1a1e r0.8", "#2a3a30 r0.8", "#4a1c22 r0.8", "#20283c r0.8"][n % 4]
				var stick := pivot(Vector3(-0.27 + n * 0.078, 0.04 + 0.018 * (n % 2), 0.02 * (n % 3)), tray)
				stick.rotation.x = PI / 2.0
				lathe([Vector2(0.004, -0.36), Vector2(0.012, -0.3), Vector2(0.026, 0.05), Vector2(0.02, 0.2), Vector2(0, 0.21)], Vector3.ZERO, color, stick)
				tube([Vector3(0, 0.2, 0), Vector3(0, 0.33, 0), Vector3(0.012, 0.36, 0), Vector3(0.036, 0.36, 0), Vector3(0.045, 0.33, 0)] as Array[Vector3], 0.007, "haunted_wood", stick)
		1:
			rounded(Vector3(0.3, 0.2, 0.3), 0.02, Vector3(0, 0.11, 0.1), "#c4e2f0 r0.04 a0.55", tray)
			lathe([Vector2(0, 0.16), Vector2(0.09, 0.155), Vector2(0.086, 0.02), Vector2(0.145, 0.0), Vector2(0.147, 0.006), Vector2(0.098, 0.012), Vector2(0.098, 0.162), Vector2(0, 0.168)], Vector3(0, 0.21, 0.1), "#14100e r0.7", tray)
		2:
			var loaf := part(HauntedShapes.sphere(Vector3(0.3, 0.17, 0.17), Blocks.material("#b8743a r0.8")), Vector3(0, 0.085, 0.15), tray)
			loaf.visibility_range_end = 0.0
			for n: int in 3:
				tube([Vector3(-0.07 + n * 0.07, 0.14, 0.09), Vector3(-0.05 + n * 0.07, 0.172, 0.15), Vector3(-0.07 + n * 0.07 + 0.04, 0.14, 0.21)] as Array[Vector3], 0.008, "#e8c890 r0.9", tray)
			box(Vector3(0.44, 0.006, 0.32), Vector3(0, 0.011, 0.15), "#d8d0c0 r0.95", tray)
			_mist(tray, Vector3(0, 0.2, 0.15), Color(1, 1, 1, 0.12))
		3:
			_small_drawers(tray, Vector3(0, 0.01, 0.1), 0.42)
		4:
			lathe([Vector2(0, 0.05), Vector2(0.18, 0.04), Vector2(0.3, 0.012), Vector2(0.31, 0)], Vector3(0, 0.006, 0.08), "#eef4fa r0.95", tray)
			for n: int in 3:
				lathe([Vector2(0.05 - n * 0.006, 0), Vector2(0.012, 0.09), Vector2(0, 0.13)], Vector3(-0.12 + n * 0.11, 0.04, 0.02 + 0.09 * (n % 2)), "#2c4a38 r0.95", tray)
			_snow = _flakes(tray)
		5:
			for n: int in 9:
				_moth(tray, Vector3(-0.24 + 0.06 * n, 0.02, 0.1 + 0.13 * sin(n * 2.3)), n)
		6:
			for n: int in 6:
				_shoe(tray, Vector3(-0.25 + 0.1 * n, 0.01, 0.12 + 0.03 * (n % 2)), ["#1c1614 r0.4", "#5a3420 r0.5", "#e8e0d0 r0.6", "#5a1c24 r0.5"][n % 4])
		7:
			for n: int in 5: # Prints of a hand, from inside.
				tube([Vector3(-0.04 + n * 0.02, 0.012, 0.2), Vector3(-0.05 + n * 0.025, 0.012, 0.12 + 0.012 * absf(n - 2.0))] as Array[Vector3], 0.006, "#eef0ea r1 a0.35", tray)
		8:
			rounded(Vector3(0.5, 0.06, 0.62), 0.025, Vector3(0, 0.04, 0.05), "#e8e0d0 r0.95", tray)
			rounded(Vector3(0.52, 0.03, 0.42), 0.014, Vector3(0, 0.075, 0.15), "haunted_velvet_plum", tray)
			rounded(Vector3(0.3, 0.05, 0.14), 0.024, Vector3(0, 0.09, -0.16), "#f2ece0 r0.95", tray)
			box(Vector3(0.1, 0.002, 0.06), Vector3(0, 0.117, -0.15), "#f4edd8 r0.9", tray)
			words("Back at 8", 0.016, Vector3(0, 0.1195, -0.15), Color("2a1c10"), "hand", tray).rotation.x = -PI / 2.0
		9:
			for n: int in 3:
				for k: int in 5:
					box(Vector3(0.14, 0.009, 0.09), Vector3(-0.18 + n * 0.18, 0.012 + k * 0.0095, 0.12 + 0.004 * sin(k * 3.0)), "#e6dcc2 r0.9" if k % 2 == 0 else "#d8cba8 r0.9", tray)
				box(Vector3(0.012, 0.002, 0.092), Vector3(-0.18 + n * 0.18, 0.0555, 0.12), "#7a2030 r0.6", tray)
			_card(tray, "letters", Vector3(0.0, 0.01, 0.31))
		11:
			box(Vector3(0.66, 0.09, 0.8), Vector3(0, 0.05, 0), "#05070f r1", tray)
			var dice := RandomNumberGenerator.new()
			dice.seed = 4
			for n: int in 46:
				var at := Vector3(dice.randf_range(-0.31, 0.31), 0.097, dice.randf_range(-0.37, 0.37))
				ball(dice.randf_range(0.0015, 0.004), at, "#fff4d8 g3", tray)
			cylinder(0.045, 0.002, Vector3(0.17, 0.0965, 0.12), "#f4ecd0 g1.4", tray)
			cylinder(0.041, 0.0024, Vector3(0.186, 0.0968, 0.108), "#05070f r1", tray)
		12:
			lathe([Vector2(0.06, 0), Vector2(0.13, 0.05), Vector2(0.14, 0.11), Vector2(0.11, 0.18), Vector2(0.09, 0.2), Vector2(0.1, 0.215)], Vector3(0, 0.01, 0.12), "#c8e0e4 r0.03 a0.22", tray)
			lathe([Vector2(0, 0.004), Vector2(0.06, 0.004), Vector2(0.126, 0.05), Vector2(0.134, 0.11), Vector2(0.11, 0.165), Vector2(0, 0.165)], Vector3(0, 0.01, 0.12), "#8ac0d0 r0.05 a0.25", tray)
			_fish = pivot(Vector3(0, 0.1, 0.12), tray)
			part(HauntedShapes.sphere(Vector3(0.028, 0.045, 0.075), Blocks.material("#e8762a r0.3")), Vector3(0, 0, 0.055), _fish).rotation.y = PI / 2.0
			part(HauntedShapes.prism(PackedVector2Array([Vector2(0, 0), Vector2(-0.035, 0.024), Vector2(-0.028, 0), Vector2(-0.035, -0.024)]), 0.002, Blocks.material("#f09a4a r0.4")), Vector3(-0.032, 0, 0.055), _fish)
			var lens := part(HauntedShapes.tube(PackedVector3Array(range(13).map(func(k: int) -> Vector3: return Vector3(cos(TAU * k / 12.0), sin(TAU * k / 12.0), 0) * 0.009)), 0.0013, Blocks.material("haunted_brass")), Vector3(0.024, 0.006, 0.069), _fish)
			lens.name = "Monocle"
			ball(0.0035, Vector3(0.024, 0.006, 0.068), "#0a0806 r0.1", _fish)
		13:
			lathe([Vector2(0.018, 0), Vector2(0.018, 0.03), Vector2(0.024, 0.045), Vector2(0.042, 0.075), Vector2(0.044, 0.1), Vector2(0.03, 0.128), Vector2(0, 0.138)], Vector3(0, 0.015, 0.12), "#ffd890 g2.6", tray)
			cylinder(0.019, 0.03, Vector3(0, 0.022, 0.12), "haunted_brass", tray)
			box(Vector3(0.3, 0.02, 0.24), Vector3(0, 0.012, 0.12), "haunted_velvet_black", tray)
		14:
			box(Vector3(0.6, 0.004, 0.7), Vector3(0, 0.012, 0), "#1c2a2c r0.04 a0.8", tray)
			_card(tray, "drawer_empty", Vector3(0.0, 0.02, 0.24))


func _card(tray: Node3D, text: String, at: Vector3) -> void:
	var page := Document.new()
	page.name = "Card"
	page.text = "haunted_lab/" + text
	page.position = at
	tray.add_child(page)


func _small_drawers(tray: Node3D, at: Vector3, wide: float) -> void:
	var chest := pivot(at, tray)
	rounded(Vector3(wide, wide * 0.42, wide * 0.6), 0.008, Vector3(0, wide * 0.21, 0), "haunted_wood", chest)
	for i: int in 6:
		var front := Vector3((i % 3 - 1) * wide * 0.32, wide * (0.115 + 0.19 * (i / 3)), wide * 0.302)
		rounded(Vector3(wide * 0.29, wide * 0.165, 0.008), 0.003, front, "haunted_wood", chest)
		ball(wide * 0.018, front + Vector3(0, 0, 0.01), "haunted_brass", chest)
	if wide > 0.06: # One of them is open, and has drawers in it.
		_small_drawers(chest, Vector3(0, wide * 0.425, 0), wide * 0.45)


static func _shoe_line(long: float) -> PackedVector2Array:
	var line := PackedVector2Array([Vector2(-0.5, 0), Vector2(0.5, 0), Vector2(0.52, 0.12), Vector2(0.36, 0.26), Vector2(0.08, 0.34), Vector2(-0.06, 0.62), Vector2(-0.46, 0.66), Vector2(-0.5, 0.3)])
	for i: int in line.size():
		line[i] *= long
	return line


func _shoe(tray: Node3D, at: Vector3, color: String) -> void:
	var shoe := part(HauntedShapes.prism(_shoe_line(0.2), 0.062, Blocks.material(color)), at + Vector3(0, 0.008, 0), tray)
	shoe.rotation.y = -PI / 2.0
	shoe.visibility_range_end = 8.0
	box(Vector3(0.066, 0.01, 0.21), at + Vector3(0, 0.005, 0), "#100c0a r0.8", tray)


func _moth(tray: Node3D, at: Vector3, n: int) -> void:
	var moth := pivot(at, tray)
	moth.rotation.y = n * 1.9
	for side: float in [-1.0, 1.0]:
		var wing := part(HauntedShapes.prism(PackedVector2Array([Vector2(0, 0.01), Vector2(0.032, 0.018), Vector2(0.04, 0.004), Vector2(0.02, -0.02), Vector2(0, -0.012)]), 0.001, Blocks.material("#c8b690 r0.95" if n % 2 == 0 else "#8a7a94 r0.95")), Vector3.ZERO, moth)
		wing.scale.x = side
		wing.rotation.x = -PI / 2.0 + 0.1
	moth.set_meta(&"home", at)
	moth.add_to_group(&"haunted_lab_drawer_moths")


func _flakes(tray: Node3D) -> CPUParticles3D:
	var snow := CPUParticles3D.new()
	var dot := QuadMesh.new()
	dot.size = Vector2.ONE * 0.012
	dot.material = HauntedLab.soft()
	snow.mesh = dot
	snow.amount = 60
	snow.lifetime = 3.0
	snow.preprocess = 3.0
	snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	snow.emission_box_extents = Vector3(0.3, 0.01, 0.3)
	snow.position = Vector3(0, 0.34, 0.05)
	snow.direction = Vector3.DOWN
	snow.spread = 20.0
	snow.gravity = Vector3.ZERO
	snow.initial_velocity_min = 0.08
	snow.initial_velocity_max = 0.12
	snow.emitting = false
	tray.add_child(snow)
	return snow


func _mist(tray: Node3D, at: Vector3, color: Color) -> void:
	var steam := HauntedLab.puff(tray, at, color, 8, 0.12, 0.12, -0.03, 2.5, 0.06)
	steam.finished.disconnect(steam.queue_free)
	steam.one_shot = false
	steam.explosiveness = 0.0


# --- Using it


func _use(i: int) -> void:
	if i == STUCK and not freed:
		_knock_back()
	else:
		slide_to(i, not opened[i])


func slide_to(i: int, out: bool, silent := false) -> void:
	opened[i] = out
	_handles[i].prompt = ("Close" if out else "Open") + " drawer %d" % (i + 1)
	var tray: Node3D = _slides[i].get_meta(&"tray")
	var there := _middle(i) + Vector3(0, 0, OUT if out else 0.0)
	if i == 4:
		_snow.emitting = out
	if silent:
		_slides[i].position = there
		tray.visible = out
		return
	if out:
		for other: int in opened.size(): # One at a time in a column, so there is room to look.
			if other != i and opened[other] and (other % COLUMNS == i % COLUMNS):
				slide_to(other, false)
	tray.visible = true
	sound("haunted_lab_drawer_out" if out else "haunted_lab_drawer_in", _slides[i].position, -9.0, randf_range(0.95, 1.05))
	var roll := create_tween()
	roll.tween_property(_slides[i], ^"position", there, 1.2 if out else 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT if out else Tween.EASE_IN)
	roll.tween_callback(func() -> void: tray.visible = opened[i])
	if out and not REMARKS[i].is_empty():
		Captions.say(self, REMARKS[i])
	if out and i == 5:
		FloorManager.when_complete(_let_out)
	if out and i == 10:
		sound("haunted_lab_breath", _slides[i].position, -12.0, 1.2)
	fact("haunted_lab_drawer")


## The moths go up in a cloud, and come home.
func _let_out() -> void:
	for moth: Node in get_tree().get_nodes_in_group(&"haunted_lab_drawer_moths"):
		var one := moth as Node3D
		var home: Vector3 = one.get_meta(&"home")
		var path := create_tween()
		path.tween_interval(0.5 + randf() * 0.5)
		for i: int in 5:
			path.tween_property(one, ^"position", home + Vector3(randf_range(-0.6, 0.6), randf_range(0.3, 1.1), randf_range(-0.1, 0.8)), 0.6).set_trans(Tween.TRANS_SINE)
		path.tween_property(one, ^"position", home, 1.4).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	if not HauntedLab.is_near(self, 7.5):
		return
	if opened[12]:
		_fish.rotation.y += delta * 0.5
	if opened[5]:
		for moth: Node in get_tree().get_nodes_in_group(&"haunted_lab_drawer_moths"):
			(moth as Node3D).rotation.z = 0.5 * sin(Time.get_ticks_msec() / 45.0 + moth.get_index())
	if freed:
		return
	_wait -= delta
	if _yours > 0 and _wait <= 0.0:
		_judge()
	_next -= delta
	if _next <= 0.0 and _yours == 0:
		knock(maxi(_round, 0) + 2)


## Number 8 knocks some times from inside.
func knock(times: int) -> void:
	_knocks = times
	_next = 9.0 + times
	for i: int in times:
		get_tree().create_timer(i * 0.42).timeout.connect(func() -> void:
			sound("haunted_lab_knock", _middle(STUCK), -6.0, randf_range(0.96, 1.03))
			var shake := create_tween()
			shake.tween_property(_slides[STUCK], ^"position:z", FRONT + 0.012, 0.03)
			shake.tween_property(_slides[STUCK], ^"position:z", FRONT, 0.1))
	var house := HauntedHouse.of(self)
	if house != null:
		house.tell(&"knock", {"at": to_global(_middle(STUCK))})


func _knock_back() -> void:
	_yours += 1
	_wait = 1.3
	_next = maxf(_next, 3.0)
	sound("haunted_lab_knock", _middle(STUCK) + Vector3(0, 0, 0.1), -4.0, 1.15)


## Counts what the player knocked once they stop.
func _judge() -> void:
	var count := _yours
	_yours = 0
	if _knocks == 0:
		_next = 0.8
		Captions.say(self, "A pause. Somebody inside is listening.")
		return
	if count != _knocks:
		Captions.say(self, "It waits. It knocked %d times." % _knocks)
		_next = 2.0
		return
	_round += 1
	if _round < ROUNDS:
		Captions.say(self, "Something inside is pleased.")
		_next = 1.4
		return
	freed = true
	slide_to(STUCK, true)
	_voice.speak("haunted_lab/drawer")
	var house := HauntedHouse.of(self)
	if house != null:
		house.gutter(to_global(_middle(STUCK)), 6.0)
	fact("haunted_lab_drawer_freed")


func capture() -> Variant:
	return {"open": Array(opened), "freed": freed}


func restore(state: Variant) -> void:
	freed = (state as Dictionary).get("freed", false)
	var kept: Array = (state as Dictionary).get("open", [])
	for i: int in mini(kept.size(), opened.size()):
		if kept[i] or i == STUCK and freed:
			slide_to(i, kept[i], true)
