extends Prop
## One bunk behind its curtain, with what one person keeps there. The shell is in the data, and its
## origin is at the front of the bunk's floor. The visitor lies with their head to the west.

const TOP := 0.42 # Of the mattress
const HALF := 0.95
const DEEP := 0.92
const HIGH := 1.09
const DREAMS: Array[String] = [
	"You dreamed about weather. All of it at once.",
	"You dreamed you put a cup down and it stayed down.",
	"You dreamed of a dog, running, on grass.",
	"You dreamed of the elevator. It was asking for you by name.",
	"You dreamed somebody drew the curtain, and was very quiet about it.",
	"You dreamed of a street at noon and every door was open.",
]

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
	if who == 7:
		_make_linen()
		return
	_make_bed()
	_make_lamp()
	_make_curtain()
	words(MoonLivingKit.CREW[who], 0.036, Vector3(-0.62, 0.225, 0.0225), Color("23302a"), "sign")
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
	return {"closed": closed, "lamp": lamp_on}


func restore(state: Variant) -> void:
	closed = bool(state.get("closed", closed))
	lamp_on = bool(state.get("lamp", false))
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
	var blanket: String = ["#4f6256", "#a84e2a", "#6f7a3a", "#c89a34", "#8fa392", "#3f4a52", "#dfe2dc"][who]
	var neat := who == 6 or who == 0
	rounded(Vector3(1.86, 0.1, 0.82), 0.035, Vector3(0, TOP - 0.05, -0.46), "#e9ebe5 r0.9")
	rounded(Vector3(0.36, 0.1, 0.56), 0.045, Vector3(-0.72, TOP + 0.045, -0.46), "#f0efe8 r0.9").rotation.y = 0.0 if neat else 0.12
	rounded(Vector3(1.34, 0.03, 0.845), 0.012, Vector3(0.265, TOP + 0.012, -0.458), blanket + " r0.95")
	rounded(Vector3(0.2, 0.034, 0.848), 0.012, Vector3(-0.38, TOP + 0.0125, -0.458), "#f0efe8 r0.9")
	if not neat:
		rounded(Vector3(0.5, 0.05, 0.62), 0.024, Vector3(0.1, TOP + 0.035, -0.5), blanket + " r0.95").rotation.y = 0.3
	for x: float in [-0.2, 0.62]: # Straps, or the blankets would drift off with the sleeper.
		box(Vector3(0.05, 0.004, 0.852), Vector3(x, TOP + (0.03 if neat else 0.029), -0.458), "#2a2d2e r0.8")
		rounded(Vector3(0.06, 0.012, 0.045), 0.004, Vector3(x, TOP + 0.034, -0.16), "#b4b9bb r0.3 m0.8")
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
	Captions.say(self, DREAMS.pick_random(), 5.0)
	if who == 6:
		has_plane = true # It is back on the pillow.
		_show()
	var wake := create_tween()
	wake.tween_property(_dark, "color:a", 0.0, 1.8).set_trans(Tween.TRANS_SINE)
	await wake.finished
	layer.queue_free()
	_asleep = false


func _make_lamp() -> void:
	var at := Vector3(-HALF + 0.05, TOP + 0.44, -0.78)
	cylinder(0.022, 0.02, at + Vector3(-0.03, 0, 0), "#e9ebe5 r0.4").rotation.z = PI / 2.0
	tube([at + Vector3(-0.03, 0, 0), at + Vector3(0.03, 0.02, 0), at + Vector3(0.06, 0.0, 0.01)], 0.005, "#b4b9bb r0.3 m0.8")
	var cone := lathe([Vector2(0.045, 0), Vector2(0.046, 0.004), Vector2(0.022, 0.07), Vector2(0, 0.075)], at + Vector3(0.075, -0.075, 0.02), "#d2571e r0.4")
	cone.rotation.z = 0.25
	_shade = ball(0.026, at + Vector3(0.075, -0.068, 0.02), "#ffe0b0 g3")
	_light = lamp(at + Vector3(0.1, -0.12, 0.08), Color("ffd29a"), 0.55, 1.7)
	_light.distance_fade_begin = 4.5
	_light.distance_fade_length = 1.5
	_lamp_use = handle("", Vector3(0.14, 0.16, 0.14), at + Vector3(0.06, -0.03, 0.02), func(_player: Player) -> void: _switch())


func _switch() -> void:
	lamp_on = not lamp_on
	sound("click", _light.position, -10.0)
	_show()


func _make_curtain() -> void:
	var cloth: String = ["#4f6256", "#a84e2a", "#6f7a3a", "#c89a34", "#b8a878", "#8a4a2c", "#8fa392"][who]
	tube([Vector3(-HALF, HIGH - 0.06, -0.012), Vector3(HALF, HIGH - 0.06, -0.012)], 0.006, "#b4b9bb r0.3 m0.8")
	_curtain = pivot(Vector3(HALF - 0.01, 0, -0.03))
	var hang := MeshInstance3D.new()
	hang.mesh = MoonLivingKit.sheet(func(u: float, v: float) -> Vector3:
		var fold := sin(u * TAU * 11.0 + v * 0.8) * 0.02 * (0.75 + 0.35 * v)
		return Vector3(-u * (HALF * 2.0 - 0.02), HIGH - 0.075 - v * (HIGH - 0.075 - 0.424), fold), 88, 4, MoonLivingKit.thin(cloth, 0.95))
	hang.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_curtain.add_child(hang)
	_curtain_use = handle("Draw the curtain", Vector3(0.3, 0.6, 0.06), Vector3(HALF - 0.16, 0.68, 0.0), func(_player: Player) -> void: _draw(true))
	_closed_use = handle("Open the curtain", Vector3(HALF * 2.0, 0.66, 0.05), Vector3(0, 0.68, 0.0), func(_player: Player) -> void: _draw(false))
	_draw(closed, true)


func _draw(shut: bool, at_once := false) -> void:
	if who == 7:
		return
	closed = shut
	var to := 1.0 if shut else 0.14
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
	rounded(Vector3(to - from, 0.014, 0.15), 0.005, Vector3((from + to) / 2.0, y, -DEEP + 0.075), "#5c3d28 r0.55")
	box(Vector3(to - from, 0.022, 0.006), Vector3((from + to) / 2.0, y + 0.014, -DEEP + 0.148), "#b4b9bb r0.3 m0.8") # So nothing walks off it.


func _books(from: float, colors: Array[String], y := TOP + 0.347) -> float:
	var x := from
	for i: int in colors.size():
		var thick := 0.018 + 0.008 * ((i * 7) % 3)
		var tall := 0.15 + 0.018 * ((i * 5) % 3)
		rounded(Vector3(thick, tall, 0.105), 0.003, Vector3(x + thick / 2.0, y + tall / 2.0, -DEEP + 0.07), colors[i] + " r0.8")
		box(Vector3(thick * 0.7, 0.02, 0.001), Vector3(x + thick / 2.0, y + tall * 0.72, -DEEP + 0.1232), "#e2cf9a r0.6")
		x += thick + 0.001
	return x


# What each keeps

func _make_brandywine() -> void:
	_pin("adler", 0.4, Vector3(HALF - 0.012, TOP + 0.37, -0.47), true)
	_shelf(-0.3, 0.7)
	_books(-0.27, ["#4a2a22", "#23364a", "#4a2a22", "#3a4a34"])
	_paper("brandywine", Vector3(0.3, TOP + 0.032, -0.42), 0.2, true)
	# A travel clock that folds.
	var clock := pivot(Vector3(0.45, TOP + 0.347, -DEEP + 0.075))
	rounded(Vector3(0.11, 0.1, 0.03), 0.012, Vector3(0, 0.055, 0), "#4a2a22 r0.6", clock)
	cylinder(0.04, 0.004, Vector3(0, 0.055, 0.0155), "#f4efe0 r0.5", clock).rotation.x = PI / 2.0
	for i: int in 12:
		box(Vector3(0.002, 0.007, 0.001), Vector3(sin(i * TAU / 12.0), cos(i * TAU / 12.0), 0) * 0.034 + Vector3(0, 0.055, 0.018), "#22262a r0.5", clock).rotation.z = -i * TAU / 12.0
	for hand: Array in [[10.13 / 12.0, 0.02, 0.003], [8.0 / 60.0, 0.03, 0.002]]: # Eight minutes past ten.
		var arm := pivot(Vector3(0, 0.055, 0.0185), clock)
		arm.rotation.z = -float(hand[0]) * TAU
		box(Vector3(float(hand[2]), float(hand[1]), 0.001), Vector3(0, float(hand[1]) / 2.0, 0), "#22262a r0.5", arm)
	MoonLivingKit.Squash.parts(clock)
	handle("Wind the clock", Vector3(0.13, 0.13, 0.08), clock.position + Vector3(0, 0.06, 0.01), func(_player: Player) -> void:
		sound("moon_living_wind", clock.position, -8.0)
		Captions.say(self, "Wound already. He'd never let it run down."))


func _make_calloway() -> void:
	_pin("chart", 0.72, Vector3(0.36, TOP + 0.4, -DEEP + 0.004))
	_pin("card_luna", 0.2, Vector3(HALF - 0.012, TOP + 0.44, -0.56), true, 0.04)
	_pin("ranger", 0.22, Vector3(HALF - 0.012, TOP + 0.42, -0.28), true, -0.05)
	_paper("calloway", Vector3(0.38, TOP + 0.064, -0.4), -0.25, true)
	# Rocks, along the foot of the bed.
	for i: int in 5:
		var rock := ball(0.03 + 0.008 * (i % 3), Vector3(0.84 - 0.03 * (i % 2), TOP + 0.05, -0.76 + i * 0.13), ["#8d8a84 r1", "#6d6a66 r1", "#a8a49a r1"][i % 3])
		rock.scale = Vector3(1.0, 0.7, 1.25)
		rock.rotation.y = i * 1.2
	handle("Hold the biggest rock", Vector3(0.16, 0.12, 0.7), Vector3(0.84, TOP + 0.07, -0.5), func(_player: Player) -> void:
		sound("click", Vector3(0.84, TOP, -0.5), -8.0, 0.5)
		Captions.say(self, ["It weighs about as much as a sandwich. It's four billion years old.", "A label under it says NOTHING SPECIAL. I JUST LIKE IT."].pick_random()))


func _make_pokorny() -> void:
	_pin("still_shell", 0.34, Vector3(0.0, TOP + 0.42, -DEEP + 0.004), false, 0.02)
	_pin("still_cannon", 0.34, Vector3(0.38, TOP + 0.41, -DEEP + 0.004), false, -0.03)
	_pin("still_mushrooms", 0.34, Vector3(HALF - 0.012, TOP + 0.4, -0.46), true)
	_label("NOT TO SPEC", Vector3(0.0, TOP + 0.255, -DEEP + 0.006))
	_label("ALSO NOT TO SPEC", Vector3(0.38, TOP + 0.245, -DEEP + 0.006))
	_label("PILLOW", Vector3(-0.72, TOP + 0.0, -0.045))
	_label("FEET", Vector3(0.75, TOP + 0.0, -0.045))
	_paper("pokorny", Vector3(0.25, TOP + 0.064, -0.4), 0.15)
	# A box with one switch.
	var at := Vector3(-0.4, TOP + 0.42, -DEEP + 0.03)
	rounded(Vector3(0.14, 0.1, 0.05), 0.01, at, "#8fa392 r0.5")
	_label("DOES NOTHING", at + Vector3(0, 0.032, 0.0262))
	var toggle := pivot(at + Vector3(0, -0.012, 0.025))
	cylinder(0.004, 0.032, Vector3(0, 0, 0.014), "#b4b9bb r0.25 m0.85", toggle).rotation.x = PI / 2.0
	ball(0.006, Vector3(0, 0, 0.031), "#b4b9bb r0.25 m0.85", toggle)
	toggle.rotation.x = 0.5
	handle("Flip the switch", Vector3(0.14, 0.12, 0.09), at + Vector3(0, 0, 0.02), func(_player: Player) -> void:
		toggle.rotation.x = -toggle.rotation.x
		sound("click", at, -5.0, 0.9)
		if randf() < 0.34:
			Captions.say(self, ["It does it very well.", "Somewhere, nothing happens.", "You feel better."].pick_random()))


func _label(text: String, at: Vector3) -> void:
	var wide := 0.011 * text.length() + 0.014
	box(Vector3(wide, 0.018, 0.001), at, "#a8321e r0.35")
	words(text, 0.0155, at + Vector3(0, 0, 0.0012), Color("f4f0e6"), "sign")


func _make_sorrell() -> void:
	_pin("troublesome_moon", 0.36, Vector3(HALF - 0.012, TOP + 0.35, -0.47), true)
	_pin("card_moonrise", 0.2, Vector3(0.0, TOP + 0.5, -DEEP + 0.004), false, 0.05)
	_pin("card_windsor", 0.2, Vector3(0.24, TOP + 0.47, -DEEP + 0.004), false, -0.06)
	_shelf(-0.35, 0.5, TOP + 0.24)
	_books(-0.32, ["#c89a34", "#a84e2a", "#e2dcc4", "#6f7a3a", "#a84e2a"], TOP + 0.247)
	_paper("sorrell", Vector3(0.3, TOP + 0.064, -0.4), -0.18)
	# A transistor radio. There is only one station within reach of it, and she runs it.
	var at := Vector3(0.12, TOP + 0.302, -DEEP + 0.075)
	rounded(Vector3(0.17, 0.11, 0.045), 0.012, at, "#d2571e r0.4")
	for i: int in 6:
		box(Vector3(0.08, 0.004, 0.002), at + Vector3(-0.032, -0.03 + i * 0.011, 0.0225), "#2a2d2e r0.6")
	cylinder(0.022, 0.012, at + Vector3(0.05, 0.015, 0.025), "#e9ebe5 r0.4").rotation.x = PI / 2.0
	tube([at + Vector3(0.07, 0.05, 0), at + Vector3(0.12, 0.23, 0.01)], 0.0015, "#b4b9bb r0.2 m0.9")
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
			_radio.stream = Sounds.stream("moon_living_record_hello")
			_radio.play(9.0)
		knob.prompt = "Turn off the radio" if _radio.playing else "Turn on the radio")


func _make_achterberg() -> void:
	_pin("zion", 0.38, Vector3(HALF - 0.012, TOP + 0.36, -0.47), true)
	_shelf(-0.3, 0.75)
	var end := _books(-0.27, ["#6a1f1a", "#22303a", "#6a1f1a", "#5a5a3a", "#c8b88a"])
	for i: int in 3: # Seedlings that needed company.
		var at := Vector3(end + 0.09 + i * 0.1, TOP + 0.347, -DEEP + 0.075)
		cylinder(0.026, 0.05, at + Vector3(0, 0.025, 0), "#e9ebe5 r0.4")
		var sprout := MeshInstance3D.new()
		sprout.mesh = MoonLivingKit.lettuce()
		sprout.material_override = MoonLivingKit.thin("#93b84a", 0.65)
		sprout.scale = Vector3.ONE * (0.3 + 0.08 * i)
		sprout.rotation.y = i * 2.0
		pivot(at + Vector3(0, 0.048, 0)).add_child(sprout)
	_paper("achterberg", Vector3(0.3, TOP + 0.064, -0.4), 0.12)
	var hook := Vector3(-0.42, TOP + 0.52, -DEEP + 0.012)
	ball(0.012, hook, "#b4b9bb r0.3 m0.8")
	tube([hook + Vector3(0, 0, 0.01), hook + Vector3(-0.06, -0.12, 0.012), hook + Vector3(-0.05, -0.26, 0.012), hook + Vector3(0.0, -0.3, 0.012)], 0.004, "#2a2d2e r0.5")
	tube([hook + Vector3(0, 0, 0.01), hook + Vector3(0.05, -0.12, 0.012), hook + Vector3(0.045, -0.17, 0.012)], 0.004, "#2a2d2e r0.5")
	cylinder(0.02, 0.01, hook + Vector3(0.0, -0.31, 0.014), "#b4b9bb r0.25 m0.85").rotation.x = PI / 2.0
	handle("Listen to your heart", Vector3(0.16, 0.36, 0.06), hook + Vector3(0, -0.16, 0.02), func(_player: Player) -> void:
		for i: int in 4:
			sound("moon_living_heart", hook, 0.0)
			await get_tree().create_timer(0.86).timeout
		Captions.say(self, "Slow and even. It has less to lift up here."))


func _make_lamb() -> void:
	_pin("spacewalk", 0.4, Vector3(HALF - 0.012, TOP + 0.4, -0.47), true)
	_pin("lassen", 0.3, Vector3(0.36, TOP + 0.38, -DEEP + 0.004), false, 0.02)
	_pin("agena", 0.28, Vector3(-0.02, TOP + 0.44, -DEEP + 0.004), false, -0.04)
	rounded(Vector3(0.2, 0.02, 0.15), 0.008, Vector3(0.62, TOP + 0.05, -0.62), "#e2c98c r0.8")
	lathe([Vector2(0.09, 0), Vector2(0.088, 0.045), Vector2(0.05, 0.085), Vector2(0, 0.095)], Vector3(0.62, TOP + 0.055, -0.7), "#d2571e r0.85")
	_ball = pivot(Vector3(-0.2, TOP + 0.075, -0.25))
	ball(0.036, Vector3.ZERO, "#efeadb r0.7", _ball)
	for side: float in [-1.0, 1.0]:
		var stitch: Array[Vector3] = []
		for i: int in 13:
			var turn := -1.2 + 2.4 * i / 12.0
			stitch.append(Vector3(side * (0.036 * cos(turn) * 0.62 + 0.002), 0.0365 * sin(turn), 0.036 * cos(turn) * 0.79))
		tube(stitch, 0.0012, "#a8321e r0.6", _ball)
	MoonLivingKit.Squash.parts(_ball)
	var toss := handle("Toss the baseball", Vector3(0.1, 0.1, 0.1), _ball.position, func(_player: Player) -> void:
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


## Made so tightly that nobody could have slept in it. On the pillow is a paper plane.
func _make_ivy() -> void:
	_plane = pivot(Vector3(-0.7, TOP + 0.145, -0.44))
	_plane.rotation.y = -0.9
	var paper := MeshInstance3D.new()
	paper.mesh = MoonLivingKit.plane()
	paper.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_plane.add_child(paper)
	_plane_use = handle("Take the paper plane", Vector3(0.3, 0.12, 0.3), _plane.position, func(player: Player) -> void:
		has_plane = false
		sound("page", _plane.position, -8.0, 1.2)
		Hands.of(player).take(MoonLivingPlane.new())
		_show())


func _make_linen() -> void:
	for level: int in 2:
		var y := 0.34 + level * 0.36
		rounded(Vector3(1.86, 0.016, 0.7), 0.005, Vector3(0, y, -0.5), "#b4b9bb r0.38 m0.75")
		for i: int in 6:
			var color: String = ["#e9ebe5", "#c89a34", "#8fa392", "#a84e2a"][(i * 3 + level) % 4]
			for fold: int in 2 + (i + level) % 3:
				rounded(Vector3(0.26, 0.05, 0.42), 0.02, Vector3(-0.76 + i * 0.3, y + 0.035 + fold * 0.052, -0.42), color + " r0.95")
	words("LINEN", 0.036, Vector3(-0.79, 0.225, 0.0225), Color("23302a"), "sign")
	MoonLivingKit.Squash.parts(self)
	handle("Smell the clean towels", Vector3(1.8, 0.7, 0.1), Vector3(0, 0.66, -0.2), func(_player: Player) -> void:
		sound("moon_living_cloth", Vector3(0, 0.6, -0.3), -8.0)
		Captions.say(self, "Soap, and a little gunpowder. That's the Moon. It gets into everything."))
