extends Prop
## The perfume counter. Three notes, poured by hand, make one of twenty-seven
## perfumes. It can be bottled and carried off.

const Stock := preload("res://game/props/mall/west15/stock.gd")
const TOP := 1.0
## Name, color, and what it does to the description.
const NOTES: Array[Array] = [
	["Cut grass", "#7aa03a", "Opens with a lawn nobody asked you to keep off."],
	["Cold rain", "#7ab0c8", "Opens like a coat somebody just brought in."],
	["Orange peel", "#e8913a", "Opens bright, then checks the time."],
	["Old roses", "#c04a6a", "The roses arrive late and a little tired."],
	["Library", "#8a6a48", "Underneath, paper, and a person being shushed."],
	["Warm vinyl", "#5a3a5a", "Then a car that has been sitting in the sun."],
	["Cedar", "#a05a34", "Dries down to a pencil."],
	["Vanilla", "#ead9a0", "Dries down to a cake in another apartment."],
	["Elevator", "#b89a50", "Dries down to brass, carpet and a soft bell."],
]
const NAMES: Array[String] = [
	"Croquet", "Picnic, Interrupted", "Roof Garden", "Summer Reading", "Treehouse", "Atrium", "Convertible", "Driving Lesson", "Parking Level Green",
	"The Long Hedge", "Forgiven", "Umbrella Stand", "Overdue", "Lamp in the Window", "Fourteen and a Half", "Taxi, Midnight", "Back Seat Nap", "Nobody's Floor",
	"Cruise Ship, Winter", "Aunt's Handbag", "Matinee", "Marmalade Thief", "Good Report Card", "Waiting Room", "First Stereo", "Roller Rink", "Going Up",
]
const TESTERS: Array[Array] = [["Lobby", "Marble, floor wax and a door that keeps turning."], ["Mezzanine", "Neither here nor there. A little pepper."], ["Overcoat No. 4", "Somebody else's. They were just here."]]
const MOST := 0.46
const POUR := 0.24 # A second.

## Which note was chosen from each group of three, and how much of it.
var picks: Array[int] = []
var amounts: Array[float] = []

var _station: PropStation
var _bottles: Array[Node3D] = []
var _fill: MeshInstance3D
var _paint: StandardMaterial3D
var _card: Label3D
var _choice := 1
var _pouring := 0.0
var _drip := 0.0


func _ready() -> void:
	for i: int in NOTES.size():
		var group := i / 3
		var bottle := pivot(Vector3((group - 1) * 0.62 + (i % 3 - 1) * 0.17, TOP, 0.12 - 0.05 * (i % 3 % 2)))
		lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.05, 0.012), Vector2(0.05, 0.075), Vector2(0.018, 0.1), Vector2(0.014, 0.125), Vector2(0, 0.125)], Vector3.ZERO, String(NOTES[i][1]) + " r0.08 g0.25", bottle)
		lathe([Vector2(0, 0), Vector2(0.014, 0), Vector2(0.024, 0.02), Vector2(0.016, 0.045), Vector2(0, 0.05)], Vector3(0, 0.125, 0), "#f0b040 r0.25 m0.6", bottle)
		var label := words(String(NOTES[i][0]), 0.026, Vector3(0, 0.004, 0.088), Color("3a1a38"), "sign", bottle)
		label.rotation.x = -PI / 2.0 + 0.2
		_bottles.append(bottle)
	_paint = StandardMaterial3D.new()
	_paint.roughness = 0.08
	_paint.emission_enabled = true
	_paint.emission_energy_multiplier = 0.3
	_fill = cylinder(0.042, 1.0, Vector3(0, TOP, 0.36), "white_gloss")
	(_fill.mesh as CylinderMesh).material = _paint
	lathe([Vector2(0.03, 0), Vector2(0.046, 0), Vector2(0.047, 0.15), Vector2(0.053, 0.16), Vector2(0.049, 0.158), Vector2(0.044, 0.15), Vector2(0.044, 0.004), Vector2(0, 0.004)], Vector3(0, TOP, 0.36), "#d8eef0 r0.05 a0.28")
	for i: int in 2: # Marks up the side.
		cylinder(0.0475, 0.0015, Vector3(0, TOP + 0.05 * (i + 1), 0.36), "#f0b040 r0.4")
	_card = words("", 0.03, Vector3(0, TOP + 0.013, 0.49), Color("3a1a38"), "script")
	_card.rotation.x = -PI / 2.0 + 0.12
	_card.width = 900
	_station = station("Blend a perfume", "", Vector3(1.9, 0.26, 0.5), Vector3(0, 1.12, 0.3), Vector3(0, 1.62, 0.92), Vector3(0, 1.03, 0.22))
	_station.pressed.connect(_pressed)
	_station.began.connect(_start)
	_station.finished.connect(func() -> void:
		if is_inside_tree():
			_start())
	for i: int in TESTERS.size():
		var x := (i - 1) * 0.5
		handle("Try " + String(TESTERS[i][0]), Vector3(0.22, 0.32, 0.2), Vector3(x, 1.62, -0.3), _test.bind(i))
	_start()


func is_done() -> bool:
	return amounts.size() == 3


func title() -> String:
	return NAMES[picks[0] * 9 + (picks[1] - 3) * 3 + picks[2] - 6]


func description() -> String:
	var text := "%s %s %s" % [NOTES[picks[0]][2], NOTES[picks[1]][2], NOTES[picks[2]][2]]
	var total := amounts[0] + amounts[1] + amounts[2]
	for i: int in 3:
		var share := amounts[i] / total
		if share > 0.52:
			return text + " Mostly %s, if anyone asks." % String(NOTES[picks[i]][0]).to_lower()
		if share < 0.12:
			return text + " The %s is only a rumor." % String(NOTES[picks[i]][0]).to_lower()
	return text


func _start() -> void:
	picks.clear()
	amounts.clear()
	_pouring = 0.0
	_choice = 1
	_card.text = ""
	_level()
	_point()


func _pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"extra"):
		_start()
		sound("mall_w15_drip", Vector3(0, TOP, 0.3), -8.0, 0.6)
	elif is_done():
		if event.is_action_pressed(&"fire") and _station.is_held():
			_bottle_it()
	elif _pouring <= 0.0 and (event.is_action_pressed(&"left") or event.is_action_pressed(&"right")):
		_choice = clampi(_choice + (1 if event.is_action_pressed(&"right") else -1), 0, 2)
		sound("museum_glass_tap", Vector3(0, TOP, 0.2), -22.0, 1.3)
		_point()


func _process(delta: float) -> void:
	if not _station.in_use() or is_done():
		return
	if _station.is_held() and _pouring < MOST:
		_pouring = minf(_pouring + POUR * delta, MOST)
		_drip -= delta
		if _drip <= 0.0:
			_drip = 0.17
			sound("mall_w15_drip", Vector3(0, TOP, 0.36), -12.0, 0.8 + _pouring + 0.4 * randf())
		_level()
	elif _pouring > 0.0 and not _station.is_held():
		picks.append(picks.size() * 3 + _choice)
		amounts.append(_pouring)
		_pouring = 0.0
		_choice = 1
		_level()
		_point()
		if is_done():
			_finish()


func _finish() -> void:
	sound("mall_w15_chime_end", Vector3(0, 1.2, 0), -18.0, 1.5)
	_card.text = title()
	Captions.say(self, description(), 12.0)
	fact("perfume")


func _level() -> void:
	var tint := Color(0, 0, 0)
	var total := 0.0
	for i: int in amounts.size():
		tint += Color(String(NOTES[picks[i]][1])) * amounts[i]
		total += amounts[i]
	if _pouring > 0.0:
		tint += Color(String(NOTES[picks.size() * 3 + _choice][1])) * _pouring
		total += _pouring
	_fill.visible = total > 0.0
	if total > 0.0:
		tint /= total
		tint.a = 1.0
		_paint.albedo_color = tint
		_paint.emission = tint
		var high := total / (MOST * 3.0) * 0.145
		_fill.scale.y = high
		_fill.position.y = TOP + 0.005 + high / 2.0


## Lifts the chosen bottle a little.
func _point() -> void:
	var group := picks.size()
	for i: int in _bottles.size():
		var chosen := i == group * 3 + _choice and _station.in_use()
		create_tween().tween_property(_bottles[i], "position:y", TOP + (0.055 if chosen else 0.0), 0.15)
	if is_done():
		_station.say_hint("[Space]  Bottle it      [Q]  Pour it out")
	else:
		_station.say_hint("%s      [A] [D]  Choose      [Space]  Hold to pour      [Q]  Pour it out" % ["First note", "Second note", "Last note"][group])


func _bottle_it() -> void:
	var held := _atomizer(title(), description(), _paint.albedo_color)
	var player := _station.player
	_station.leave()
	Hands.of(player).take(held)
	sound("museum_glass_tap", Vector3(0, TOP, 0.4), -10.0)


func _atomizer(called: String, text: String, tint: Color) -> Held:
	var held := Held.new(&"mall_perfume", called, Vector3(0.07, 0.13, 0.07))
	held.verb = "Spray"
	held.data = {"left": 14}
	held.pose = Transform3D(Basis.from_euler(Vector3(0, 0.3, 0)), Vector3(0.17, -0.2, -0.36))
	lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.036, 0.01), Vector2(0.034, 0.05), Vector2(0.012, 0.075), Vector2(0.011, 0.085), Vector2(0, 0.085)], Vector3.ZERO, "#%s r0.06 g0.2" % tint.to_html(false), held)
	lathe([Vector2(0, 0), Vector2(0.014, 0), Vector2(0.014, 0.025), Vector2(0, 0.027)], Vector3(0, 0.085, 0), "brass", held)
	ball(0.02, Vector3(0.045, 0.09, 0), "#6a2a5a r0.9", held)
	var parts := text.split(". ")
	held.on_use = func(by: Player) -> void:
		if int(held.data.left) <= 0:
			Sounds.play(by, "click", Vector3(0, 1.5, 0), -14.0, 1.4)
			Captions.say(by, "Empty. It lingers, though.")
			return
		held.data.left = int(held.data.left) - 1
		_mist(by, tint)
		Captions.say(by, parts[int(held.data.left) % parts.size()].trim_suffix(".") + ".")
	return held


static func _mist(by: Player, tint: Color) -> void:
	Sounds.play(by, "mall_w15_spray", Vector3(0, 1.5, 0), -8.0, randf_range(0.95, 1.08))
	var cloud := CPUParticles3D.new()
	cloud.one_shot = true
	cloud.explosiveness = 0.85
	cloud.amount = 26
	cloud.lifetime = 1.3
	cloud.direction = Vector3.FORWARD
	cloud.spread = 16.0
	cloud.initial_velocity_min = 0.5
	cloud.initial_velocity_max = 1.3
	cloud.damping_min = 0.8
	cloud.damping_max = 1.2
	cloud.gravity = Vector3(0, -0.12, 0)
	cloud.scale_amount_min = 0.4
	var puff := QuadMesh.new()
	puff.size = Vector2.ONE * 0.035
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.gradient = Gradient.new()
	soft.gradient.set_color(0, Color(1, 1, 1, 0.3))
	soft.gradient.set_color(1, Color(1, 1, 1, 0))
	paint.albedo_texture = soft
	paint.albedo_color = tint.lerp(Color.WHITE, 0.6)
	puff.material = paint
	cloud.mesh = puff
	by.get_parent().add_child(cloud)
	cloud.global_transform = by.camera.global_transform.translated_local(Vector3(0.12, -0.1, -0.4))
	cloud.finished.connect(cloud.queue_free)
	cloud.emitting = true
	by.get_tree().call_group(Stock.FOLK, &"sprayed", by.camera.global_position - by.camera.global_basis.z)


func _test(player: Player, i: int) -> void:
	_mist(player, Color(["#f0b040", "#d86c9c", "#b88a5a"][i]))
	Captions.say(self, "%s. %s" % [TESTERS[i][0], TESTERS[i][1]])
