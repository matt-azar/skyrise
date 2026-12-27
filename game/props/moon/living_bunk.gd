extends Prop
## One bunk behind its curtain, with what one person keeps there. The shell is in the data, and its
## origin is at the front of the bunk's floor. The visitor lies with their head at the ladder.

const TOP := 0.42 # Of the mattress
const HALF := 0.95
const DEEP := 0.92
const HIGH := 1.09
const END := 0.988 # The inner faces of the ends.
const BACK := -0.898 # The face of the padding behind.
## The one it belongs to, in MoonLivingKit.CREW, or 7 for the linen.
@export var who := 0
@export var closed := false

var lamp_on := false
var has_plane := true

var _curtain: Node3D
var _curtain_use: Interactable
var _closed_use: Interactable
var _bed: PropStation
var _light: OmniLight3D
var _shade: MeshInstance3D
var _lamp_use: Interactable
var _plane: Node3D
var _plane_use: Interactable
var _dark: ColorRect
var _asleep := false
var _radio: AudioStreamPlayer3D
var _ball: Node3D


func _ready() -> void:
	remember()
	_make_drawers()
	if who == 7:
		_make_linen()
		return
	_make_bed()
	_make_lamp()
	_make_curtain()
	words(MoonLivingKit.CREW[who], 0.036, Vector3(-0.62, 0.2255, 0.0222), Color("23302a"), "sign")
	match who:
		0: _make_brandywine()
		1: _make_calloway()
		2: _make_pokorny()
		3: _make_sorrell()
		4: _make_achterberg()
		5: _make_lamb()
		6: _make_ivy()
	MoonLivingKit.Squash.parts(self)
	_show()


func capture() -> Variant:
	return {"closed": closed, "lamp": lamp_on, "plane": has_plane}


func restore(state: Variant) -> void:
	closed = bool(state.get("closed", closed))
	lamp_on = bool(state.get("lamp", false))
	has_plane = bool(state.get("plane", true))
	_draw(closed, true)
	_show()


func _show() -> void:
	if who == 7:
		return
	_light.visible = lamp_on
	_shade.visible = lamp_on
	_lamp_use.prompt = "Turn off the reading lamp" if lamp_on else "Turn on the reading lamp"
	if _plane != null:
		_plane.visible = has_plane
		MoonLivingKit.allow(_plane_use, has_plane)


# What every bunk has

func _make_bed() -> void:
	var blanket: String = ["#4f6256", "#a84e2a", "#6f7a3a", "#c89a34", "#8fa392", "#3f4a52", "#8a4a2c"][who]
	var neat := who == 0
	var bed := pivot(Vector3(0, TOP, 0))
	part(MoonLivingKit.Pieces.of("moon_bedding", "Bed"), Vector3(0, -0.1, -0.46), bed) # Where it is in its file.
	bed.add_child(MoonLivingKit.dyed("moon_bedding", "Neat" if neat else "Slept", blanket + " r0.95"))
	_bed = station("Lie down", "", Vector3(1.5, 0.06, 0.7), Vector3(-0.05, TOP + 0.045, -0.42), Vector3(-0.62, TOP + 0.24, -0.46), Vector3(0.9, TOP + 0.34, -0.3))
	_bed.field_of_view = 78.0
	_bed.began.connect(func() -> void:
		sound("moon_living_cloth", Vector3(0, TOP, -0.4), -10.0)
		_bed.say_hint("[Space]  Close your eyes   [Q]  Curtain   [E]  Lamp   [Esc]  Get up"))
	_bed.pressed.connect(_on_pressed)
	_bed.finished.connect(func() -> void: sound("moon_living_cloth", Vector3(0, TOP, -0.4), -13.0, 1.15))


func _on_pressed(event: InputEvent) -> void:
	if _asleep:
		return
	if event.is_action_pressed(&"extra"):
		_draw(not closed)
	elif event is InputEventKey and event.is_action_pressed(&"interact"):
		_switch()
	elif event.is_action_pressed(&"fire"):
		_sleep()


func _sleep() -> void:
	_asleep = true
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_dark = ColorRect.new()
	_dark.color = Color(0, 0, 0, 0)
	_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_dark)
	var lids := create_tween()
	lids.tween_property(_dark, "color:a", 0.75, 0.9).set_trans(Tween.TRANS_SINE)
	lids.tween_property(_dark, "color:a", 0.35, 0.5).set_trans(Tween.TRANS_SINE)
	lids.tween_property(_dark, "color:a", 1.0, 1.3).set_trans(Tween.TRANS_SINE)
	lids.tween_interval(1.8)
	await lids.finished
	MoonBase.enter(self, "slept")
	var wake := create_tween()
	wake.tween_property(_dark, "color:a", 0.0, 1.8).set_trans(Tween.TRANS_SINE)
	await wake.finished
	layer.queue_free()
	_asleep = false


func _make_lamp() -> void:
	var at := Vector3(-END, TOP + 0.44, -0.78)
	part(MoonLivingKit.piece("parts_bunks", "bunk_lamp"), at)
	_shade = ball(0.024, at + Vector3(0.1, -0.044, 0.02), "#ffe0b0 g3")
	_light = lamp(at + Vector3(0.14, -0.12, 0.08), Color("ffd29a"), 0.55, 1.7)
	_light.distance_fade_begin = 4.5
	_light.distance_fade_length = 1.5
	_lamp_use = handle("", Vector3(0.14, 0.16, 0.14), at + Vector3(0.08, -0.03, 0.02), func(_player: Player) -> void: _switch())


func _switch() -> void:
	lamp_on = not lamp_on
	sound("click", _light.position, -10.0)
	_show()


func _make_curtain() -> void:
	var cloth: String = ["#4f6256", "#a84e2a", "#6f7a3a", "#c89a34", "#b8a878", "#8a4a2c", "#8fa392"][who]
	tube([Vector3(-HALF, HIGH - 0.03, -0.045), Vector3(HALF, HIGH - 0.03, -0.045)], 0.006, "#b4b9bb r0.3 m0.8")
	_curtain = pivot(Vector3(END - 0.004, HIGH - 0.035, -0.045))
	var hang := MeshInstance3D.new()
	hang.mesh = MoonLivingKit.curtain(-END * 2.0 + 0.012, HIGH - 0.035 - 0.432, 13.0, 0.014, MoonLivingKit.drape(cloth))
	hang.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_curtain.add_child(hang)
	_curtain_use = handle("Draw the curtain", Vector3(0.3, 0.6, 0.06), Vector3(HALF - 0.16, 0.68, 0.0), func(_player: Player) -> void: _draw(true))
	_closed_use = handle("Open the curtain", Vector3(HALF * 2.0, 0.66, 0.05), Vector3(0, 0.68, 0.0), func(_player: Player) -> void: _draw(false))
	_draw(closed, true)


func _draw(shut: bool, at_once := false) -> void:
	if who == 7:
		return
	closed = shut
	var to := 1.0 if shut else 0.12
	if at_once:
		_curtain.scale.x = to
	else:
		sound("curtain", Vector3(0, 1.0, 0), -8.0, 1.15)
		create_tween().tween_property(_curtain, "scale:x", to, 0.8).set_trans(Tween.TRANS_SINE)
	MoonLivingKit.allow(_curtain_use, not shut)
	MoonLivingKit.allow(_closed_use, shut)


## A picture on the wall at the foot, or on the long wall behind.
func _pin(picture: String, width: float, at: Vector3, foot := false, tilt := 0.0) -> void:
	var shown := Vector2(width, width * MoonLivingKit.shape_of(picture))
	var sheet := QuadMesh.new()
	sheet.size = shown
	sheet.material = MoonLivingKit.picture(picture)
	var hung := pivot(at)
	hung.rotation = Vector3(0, -PI / 2.0 if foot else 0.0, 0)
	hung = pivot(Vector3.ZERO, hung)
	hung.rotation.z = tilt
	part(sheet, Vector3(0, 0, 0.004), hung)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.035, 0.016, 0.001), Vector3(side * (shown.x / 2.0 - 0.01), shown.y / 2.0 - 0.002, 0.0055), "#dcd3ac r0.6", hung).rotation.z = side * 0.7


func _paper(text: String, at: Vector3, turn: float, counts := false) -> void:
	var paper := Document.new()
	paper.name = "Paper_" + text
	paper.text = "moon_living/" + text
	paper.position = at
	paper.rotation.y = turn
	add_child(paper)
	if counts:
		paper.began.connect(func() -> void: MoonBase.enter(self, "letter"))


func _shelf(from: float, to: float, y := TOP + 0.34) -> void:
	var made := part(MoonLivingKit.piece("parts_bunk_things", "shelf"), Vector3((from + to) / 2.0, y + 0.007, BACK - 0.004))
	made.scale.x = (to - from) / 0.9


## Two rows of books from `from`. Says where they end.
func _books(from: float, first: int, y := TOP + 0.347) -> float:
	part(MoonLivingKit.piece("parts_bunk_things", "books_%d" % first), Vector3(from, y, BACK - 0.004))
	part(MoonLivingKit.piece("parts_bunk_things", "books_%d" % ((first + 1) % 3)), Vector3(from + 0.22, y, BACK - 0.004))
	return from + 0.43


# What each keeps

func _make_brandywine() -> void:
	_pin("adler", 0.4, Vector3(END - 0.002, TOP + 0.37, -0.47), true)
	_shelf(-0.3, 0.7)
	_books(-0.27, 0)
	_paper("brandywine", Vector3(0.3, TOP + 0.032, -0.42), 0.2, true)
	# A travel clock that folds.
	var clock := pivot(Vector3(0.45, TOP + 0.347, BACK + 0.045))
	part(MoonLivingKit.piece("parts_bunk_things", "travel_clock"), Vector3.ZERO, clock)
	var face := pivot(Vector3(0, 0.052, 0.0172), clock)
	face.rotation.x = -deg_to_rad(8.0)
	for hand: Array in [[6.13 / 12.0, 0.02, 0.003], [8.0 / 60.0, 0.03, 0.002]]: # Eight minutes past six.
		var arm := pivot(Vector3(0, 0, 0.0004), face)
		arm.rotation.z = -float(hand[0]) * TAU
		box(Vector3(float(hand[2]), float(hand[1]), 0.001), Vector3(0, float(hand[1]) / 2.0, 0), "#22262a r0.5", arm)
	handle("Wind the clock", Vector3(0.13, 0.13, 0.08), clock.position + Vector3(0, 0.06, 0.01), func(_player: Player) -> void:
		sound("moon_living_wind", clock.position, -8.0))


func _make_calloway() -> void:
	_pin("chart", 0.72, Vector3(0.36, TOP + 0.4, BACK))
	_pin("card_luna", 0.2, Vector3(END - 0.002, TOP + 0.44, -0.56), true, 0.04)
	_pin("ranger", 0.22, Vector3(END - 0.002, TOP + 0.42, -0.28), true, -0.05)
	_paper("calloway", Vector3(0.38, TOP + 0.064, -0.4), -0.25, true)
	# Rocks, along the foot of the bed.
	var rocks := pivot(Vector3(0.84, TOP + 0.03, -0.5))
	rocks.rotation.y = PI / 2.0
	rocks.scale = Vector3(1.5, 1.2, 1.2)
	part(MoonLivingKit.Pieces.of("moon_locker_things", "Rocks"), Vector3.ZERO, rocks)


func _make_pokorny() -> void:
	_pin("still_shell", 0.34, Vector3(0.0, TOP + 0.42, BACK), false, 0.02)
	_pin("still_cannon", 0.34, Vector3(0.38, TOP + 0.41, BACK), false, -0.03)
	_pin("still_mushrooms", 0.34, Vector3(END - 0.002, TOP + 0.4, -0.46), true)


func _make_sorrell() -> void:
	_pin("troublesome_moon", 0.36, Vector3(END - 0.002, TOP + 0.35, -0.47), true)
	_pin("card_moonrise", 0.2, Vector3(0.0, TOP + 0.5, BACK), false, 0.05)
	_pin("card_windsor", 0.2, Vector3(0.24, TOP + 0.47, BACK), false, -0.06)
	_shelf(-0.35, 0.5, TOP + 0.24)
	_books(-0.32, 1, TOP + 0.247)
	# A transistor radio.
	var at := Vector3(0.24, TOP + 0.302, BACK + 0.07)
	part(MoonLivingKit.piece("parts_bunk_things", "radio"), at - Vector3(0, 0.055, 0))
	_radio = AudioStreamPlayer3D.new()
	Sounds.set_up()
	_radio.bus = Sounds.ROOM_BUS
	_radio.volume_db = -17.0
	_radio.unit_size = 1.6
	_radio.max_distance = 6.0
	_radio.pitch_scale = 1.03
	_radio.position = at
	add_child(_radio)
	var knob := handle("Turn on the radio", Vector3(0.18, 0.14, 0.09), at, func(_player: Player) -> void: pass)
	knob.used.connect(func(_player: Player) -> void:
		sound("click", at, -8.0, 1.3)
		if _radio.playing:
			_radio.stop()
		else:
			_radio.stream = Sounds.stream("moon_living_record_winks")
			_radio.play(9.0)
		knob.prompt = "Turn off the radio" if _radio.playing else "Turn on the radio")


func _make_achterberg() -> void:
	_pin("zion", 0.38, Vector3(END - 0.002, TOP + 0.36, -0.47), true)
	_shelf(-0.3, 0.75)
	var end := _books(-0.27, 2)
	for i: int in 3:
		var at := Vector3(end + 0.05 + i * 0.1, TOP + 0.347, BACK + 0.07)
		part(MoonLivingKit.piece("parts_galley", "cup"), at).scale = Vector3(0.8, 0.65, 0.8)
		var sprout := MeshInstance3D.new()
		sprout.mesh = MoonLivingKit.lettuce()
		sprout.material_override = MoonLivingKit.leaf("#93b84a")
		sprout.scale = Vector3.ONE * (0.3 + 0.08 * i)
		sprout.rotation.y = i * 2.0
		pivot(at + Vector3(0, 0.048, 0)).add_child(sprout)
	var hook := Vector3(-0.42, TOP + 0.52, BACK)
	part(MoonLivingKit.piece("parts_bunk_things", "stethoscope"), hook)
	handle("Listen with the stethoscope", Vector3(0.16, 0.36, 0.06), hook + Vector3(0, -0.16, 0.02), func(_player: Player) -> void:
		for i: int in 4:
			sound("moon_living_heart", hook, 0.0)
			await get_tree().create_timer(0.86).timeout)


func _make_lamb() -> void:
	_pin("spacewalk", 0.4, Vector3(END - 0.002, TOP + 0.4, -0.47), true)
	_pin("lassen", 0.3, Vector3(0.36, TOP + 0.38, BACK), false, 0.02)
	_pin("agena", 0.28, Vector3(-0.02, TOP + 0.44, BACK), false, -0.04)
	part(MoonLivingKit.piece("parts_bunk_things", "cap"), Vector3(0.62, TOP + 0.05, -0.66)).rotation.y = 0.5
	_ball = pivot(Vector3(-0.2, TOP + 0.075, -0.1))
	part(MoonLivingKit.piece("parts_bunk_things", "baseball"), Vector3.ZERO, _ball)
	var toss := handle("Toss the baseball", Vector3(0.12, 0.12, 0.14), _ball.position, func(_player: Player) -> void:
		var low := _ball.position
		if low.y > TOP + 0.08:
			return
		sound("moon_living_whoosh", low, -20.0, 1.5)
		var up := create_tween()
		up.tween_property(_ball, "position:y", HIGH - 0.06, 0.78).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		up.parallel().tween_property(_ball, "rotation:x", 4.0, 1.56).from(0.0)
		up.tween_property(_ball, "position:y", low.y, 0.78).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		up.tween_callback(func() -> void: sound("moon_living_cloth", low, -9.0, 1.5)))
	toss.name = "Toss"
	_plane = pivot(Vector3(0.3, TOP + 0.075, -0.17))
	_plane.rotation.y = -0.9
	var paper := MeshInstance3D.new()
	paper.mesh = MoonLivingKit.plane()
	paper.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_plane.add_child(paper)
	_plane_use = handle("Take the paper plane", Vector3(0.3, 0.16, 0.34), _plane.position + Vector3(0, 0.03, 0), func(player: Player) -> void:
		has_plane = false
		sound("page", _plane.position, -8.0, 1.2)
		Hands.of(player).take(MoonLivingPlane.new())
		_show())


func _make_ivy() -> void:
	_pin("canyon", 0.36, Vector3(END - 0.002, TOP + 0.36, -0.47), true)
	_pin("yellowstone", 0.28, Vector3(-0.45, TOP + 0.4, BACK), false, 0.02)
	_shelf(-0.2, 0.6)
	var end := _books(-0.17, 0)
	part(MoonLivingKit.Pieces.of("moon_supper", "Mug"), Vector3.ZERO, pivot(Vector3(end + 0.12, TOP + 0.348, BACK + 0.07)))


## Two drawers under the mattress.
func _make_drawers() -> void:
	for side: float in [-1.0, 1.0]:
		var home := Vector3(side * 0.47, 0.1105, 0.0165)
		var drawer := pivot(home)
		part(MoonLivingKit.piece("parts_bunks", "bunk_drawer"), Vector3.ZERO, drawer)
		var pull := handle("Open the drawer", Vector3(0.84, 0.13, 0.06), Vector3(0, 0, 0.01), func(_player: Player) -> void: pass, drawer)
		pull.used.connect(func(_player: Player) -> void:
			var out := is_equal_approx(drawer.position.z, home.z)
			sound("drawer_open" if out else "drawer_close", home, -10.0)
			pull.prompt = "Close the drawer" if out else "Open the drawer"
			create_tween().tween_property(drawer, "position:z", home.z + (0.34 if out else 0.0), 0.4).set_trans(Tween.TRANS_SINE))


func _make_linen() -> void:
	for level: int in 2:
		var y := 0.34 + level * 0.36
		rounded(Vector3(1.94, 0.016, 0.76), 0.005, Vector3(0, y, -0.52), "#5c3d28 r0.55")
		for i: int in 5:
			var pile: String = ["sheets_cream", "sheets_warm", "sheets_sage"][(i * 2 + level) % 3]
			part(MoonLivingKit.piece("parts_bunk_things", pile), Vector3(-0.76 + i * 0.38, y + 0.009, -0.36)).rotation.y = 0.03 * (i % 3 - 1)
	words("LINEN", 0.036, Vector3(-0.62, 0.2255, 0.0222), Color("23302a"), "sign")
	MoonLivingKit.Squash.parts(self)
