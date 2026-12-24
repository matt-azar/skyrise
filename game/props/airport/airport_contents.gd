class_name AirportContents
extends Prop
## What is inside each suitcase, built around the middle of its tray. The X-ray
## machine builds the same things to photograph them.

const PAPER := "#e9e4d4 r0.9"

## Said when the case opens.
var first_words := ""

var _spin: Array[Node3D] = []
var _hands: Array[Node3D] = []
var _tick: AudioStreamPlayer3D
var _belts: Array[Dictionary] = []


func _init() -> void:
	name = "Contents"
	collision_layer = 0
	collision_mask = 0


func fill(which: String) -> void:
	call("_fill_" + which)


func _process(delta: float) -> void:
	for thing: Node3D in _spin:
		thing.rotate_y(delta * 0.12)
	for thing: Dictionary in _belts:
		thing.gone = fposmod(thing.gone + delta * 0.02, 0.36)
		var a: float = thing.gone / 0.36 * TAU
		(thing.box as Node3D).position = Vector3(sin(a) * 0.05, 0.036, cos(a) * 0.075)
	if not _hands.is_empty():
		var beat := Time.get_ticks_msec() / 500
		for i: int in _hands.size():
			_hands[i].rotation.z = -TAU * (beat % 120) / 120.0 - i * 0.4


## Looking at a thing says a line.
func _look(prompt: String, line: String, size: Vector3, at: Vector3, noise := "") -> Interactable:
	return handle(prompt, size, at, func(_player: Player) -> void:
		Captions.say(self, line)
		if noise != "":
			sound(noise, at, -6.0))


func _fill_grey() -> void:
	first_words = "Elevator buttons. All of them say 13."
	var weld := Office80Weld.new()
	var glow := Office80Weld.new()
	for row: int in 5:
		for column: int in 8:
			var at := Vector3(-0.252 + column * 0.072, 0, -0.145 + row * 0.072)
			var lit := row == 3 and column == 5
			weld.lathe([Vector2(0, 0), Vector2(0.028, 0), Vector2(0.028, 0.02), Vector2(0.025, 0.024), Vector2(0.022, 0.02), Vector2(0.0, 0.02)], at, "airport_aluminum", Vector3.ZERO, 20)
			(glow if lit else weld).cylinder(0.021, 0.008, at + Vector3(0, 0.022, 0), "#ffd98a g1.6" if lit else "#d9d4c4 r0.4")
			var label := words("13", 0.024, at + Vector3(0, 0.0275, 0), Color("2a2a2a"), "sign")
			label.rotation.x = -PI / 2.0
	part(weld.done(), Vector3.ZERO)
	part(glow.done(), Vector3.ZERO)
	handle("Press 13", Vector3(0.05, 0.05, 0.05), Vector3(0.108, 0.03, 0.071), func(_player: Player) -> void:
		sound("airport_ding", Vector3(0.108, 0.03, 0.071), -8.0)
		Captions.say(self, "Somewhere, a door opens and closes."))


func _fill_tan() -> void:
	first_words = "A folded shirt, and lunch."
	rounded(Vector3(0.3, 0.035, 0.26), 0.012, Vector3(-0.1, 0.02, -0.02), "#d5dce2 r0.95")
	box(Vector3(0.09, 0.006, 0.05), Vector3(-0.1, 0.04, -0.12), "#c3ccd4 r0.95")
	for i: int in 4:
		cylinder(0.005, 0.003, Vector3(-0.1, 0.0395, -0.08 + i * 0.05), "#f2f0ea r0.4")
	rounded(Vector3(0.055, 0.012, 0.3), 0.004, Vector3(-0.235, 0.045, 0.0), "#6d2f35 r0.7").rotation.y = 0.12
	_look("Feel the shirt", "Ironed this morning. Whichever morning this is.", Vector3(0.3, 0.05, 0.26), Vector3(-0.1, 0.03, -0.02))
	var paper := pivot(Vector3(0.17, 0.003, 0.0))
	rounded(Vector3(0.19, 0.004, 0.19), 0.001, Vector3.ZERO, PAPER, paper).rotation.y = 0.2
	for side: float in [-1.0, 1.0]:
		var half := pivot(Vector3(side * 0.03, 0.004, side * 0.026), paper)
		half.rotation.y = 0.2 + (PI if side > 0.0 else 0.0)
		var wedge := PackedVector2Array([Vector2(-0.055, -0.03), Vector2(0.055, -0.03), Vector2(0.0, 0.03)])
		for layer: Array in [["#d9b98a r0.9", 0.012, 0.006], ["#7f9a4c r0.8", 0.004, 0.014], ["#e8cf7a r0.6", 0.005, 0.018], ["#d9b98a r0.9", 0.012, 0.027]]:
			var slice := part(Shapes.prism(wedge, layer[1], Blocks.material(layer[0])), Vector3(0, layer[2], 0), half)
			slice.rotation.x = -PI / 2.0
	var bite := handle("Take the sandwich", Vector3(0.19, 0.06, 0.18), Vector3(0.17, 0.035, 0.0), func(player: Player) -> void:
		paper.hide()
		Hands.of(player).take(AirportGoods.make("sandwich"))
		Captions.say(self, "It is still warm."))
	bite.used.connect(func(_player: Player) -> void: bite.enabled = false)


func _fill_red() -> void:
	first_words = "Sand, up to the brim. The sun has been on it."
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material("greenhouse_sand"))
	var dune := func(x: int, z: int) -> Vector3:
		var p := Vector2(x / 14.0 - 0.5, z / 10.0 - 0.5)
		var edge := minf(minf(0.5 - absf(p.x), 0.5 - absf(p.y)) * 8.0, 1.0)
		var tall := 0.058 + (sin(p.x * 9.0 + 1.0) * 0.012 + sin(p.y * 7.0 + p.x * 5.0) * 0.010 + sin(p.x * 23.0 + p.y * 31.0) * 0.002) * edge
		return Vector3(p.x * 0.57, tall, p.y * 0.38)
	for x: int in 14:
		for z: int in 10:
			for step: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)] as Array[Vector2i]:
				tool.set_smooth_group(0)
				tool.add_vertex(dune.call(x + step.x, z + step.y))
	tool.generate_normals()
	part(tool.commit(), Vector3.ZERO).visibility_range_end = 0.0
	cylinder(0.002, 0.13, Vector3(0.14, 0.12, -0.06), "#e9e4d4 r0.6").rotation.z = 0.1
	var flag := part(Shapes.prism(PackedVector2Array([Vector2(0, -0.02), Vector2(0, 0.02), Vector2(0.06, 0)]), 0.0015, Blocks.material("#f4b80c r0.7")), Vector3(0.136, 0.165, -0.06))
	flag.rotation.y = 0.4
	var spade := pivot(Vector3(-0.12, 0.075, 0.06))
	spade.rotation = Vector3(0.15, 0.7, 0)
	rounded(Vector3(0.05, 0.006, 0.07), 0.002, Vector3(0, 0, -0.05), "#2f6f9a r0.4", spade)
	cylinder(0.006, 0.1, Vector3(0, 0.004, 0.03), "#2f6f9a r0.4", spade).rotation.x = PI / 2.0
	_look("Feel the sand", "Dry on top. Wet about a hand down. The tide must be out.", Vector3(0.42, 0.05, 0.34), Vector3(-0.06, 0.055, 0.0), "airport_sand")
	_look("Read the flag", "\"41.\" Somebody has claimed it for this floor.", Vector3(0.09, 0.12, 0.07), Vector3(0.155, 0.14, -0.06))


func _fill_nest() -> void:
	first_words = "A smaller suitcase."
	_nested(self, 0.8, 1, Vector3(0, 0, 0))


## A suitcase in a suitcase, down to one the size of a tooth.
func _nested(parent: Node3D, scale_by: float, depth: int, at: Vector3) -> void:
	var colors: Array[String] = ["#7c5a34 r0.5", "#3d5a63 r0.5", "#87322c r0.5", "#b4a06a r0.5", "#26282c r0.4"]
	var size := Vector3(0.7, 0.28, 0.46) * scale_by
	var home := pivot(at, parent)
	var shells: Array[Node3D] = [pivot(Vector3.ZERO, home), pivot(Vector3(0, size.y * 0.5, -size.z / 2.0), home)]
	for half: int in 2:
		var weld := Office80Weld.new()
		var tall := size.y * 0.5
		var middle := Vector3(0, 0, size.z / 2.0 if half == 1 else 0.0)
		var wall := 0.02 * scale_by
		weld.box(Vector3(size.x, wall, size.z), middle + Vector3(0, tall - wall / 2.0 if half == 1 else wall / 2.0, 0), colors[depth - 1])
		for side: float in [-1.0, 1.0]:
			weld.box(Vector3(wall, tall, size.z), middle + Vector3(side * (size.x - wall) / 2.0, tall / 2.0, 0), colors[depth - 1])
			weld.box(Vector3(size.x, tall, wall), middle + Vector3(0, tall / 2.0, side * (size.z - wall) / 2.0), colors[depth - 1])
			weld.box(Vector3(size.x * 0.06, tall * 0.3, wall), middle + Vector3(side * size.x * 0.3, tall * (0.12 if half == 1 else 0.86), size.z / 2.0 + wall * 0.3), "#c9a95c r0.3 m0.7")
		if half == 0:
			weld.box(Vector3(size.x * 0.24, tall * 0.12, wall * 1.6), Vector3(0, tall * 0.7, size.z / 2.0 + wall), "#1a1817 r0.6")
		Blocks.add_mesh(shells[half], "Shell", weld.done(), Vector3.ZERO).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	var opener := Interactable.new()
	opener.prompt = "Open the smaller suitcase" if depth < 5 else "Open the last one"
	opener.position = Vector3(0, size.y + 0.01, 0)
	Blocks.add_shape(opener, "Shape", Vector3(maxf(size.x, 0.05), 0.03, maxf(size.z, 0.05)), Vector3.ZERO)
	home.add_child(opener)
	opener.used.connect(func(_player: Player) -> void:
		opener.enabled = false
		opener.collision_layer = 0
		sound("airport_latch", at, -6.0, 1.0 + depth * 0.22)
		create_tween().tween_property(shells[1], "rotation:x", -1.95, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		if depth < 5:
			_nested(home, scale_by * 0.58, depth + 1, Vector3(0, 0.02 * scale_by, 0))
			Captions.say(self, ["", "A smaller suitcase.", "And again.", "This one has a tiny tag. It says: Mind your fingers.", "The last one is the size of a tooth."][depth])
		else:
			Captions.say(self, "Inside is a claim ticket, folded once. It is for a brown trunk."))


func _fill_blue() -> void:
	first_words = "Eleven gloves. All of them are left hands."
	var colors: Array[String] = ["#7a2f36", "#26303a", "#c9a36a", "#4c6b57", "#8a8f94", "#191919", "#b8643a", "#5a4a78", "#d9d2bd", "#35586b", "#6b4a2c"]
	for i: int in 11:
		var glove := pivot(Vector3(-0.21 + (i % 6) * 0.084, 0.012 + (i / 6) * 0.018, -0.07 + (i / 6) * 0.13 + (i % 2) * 0.02))
		glove.rotation = Vector3(0, (i * 1.7 - 3.0) * 0.12, 0)
		var weld := Office80Weld.new()
		var cloth := colors[i] + " r0.95"
		weld.box(Vector3(0.062, 0.016, 0.075), Vector3(0, 0, 0.02), cloth, Vector3.ZERO, 0.007)
		weld.box(Vector3(0.056, 0.018, 0.035), Vector3(0, 0, 0.07), cloth, Vector3.ZERO, 0.007)
		for finger: int in 4:
			weld.box(Vector3(0.0135, 0.013, [0.05, 0.06, 0.056, 0.042][finger]), Vector3(0.0225 - finger * 0.015, 0, -0.038), cloth, Vector3(0, (1.5 - finger) * -4.0, 0), 0.006)
		weld.box(Vector3(0.015, 0.013, 0.05), Vector3(0.042, 0, 0.012), cloth, Vector3(0, -38, 0), 0.006) # The thumb of a left hand lying palm down.
		part(weld.done(), Vector3.ZERO, glove)
	_look("Try one on", "It fits. It is a little warm, as if someone had only just let go.", Vector3(0.5, 0.06, 0.3), Vector3(0, 0.03, 0), "airport_cloth")


func _fill_black() -> void:
	first_words = "Not an instrument. Four meters of black handrail, coiled up."
	var coil := pivot(Vector3(0, 0.015, 0))
	var path := PackedVector3Array()
	for i: int in 130:
		var a := i * 0.2
		var wide := 0.135 - i * 0.0007
		path.append(Vector3(cos(a) * wide, 0.012 + i * 0.0004, sin(a) * wide))
	part(Shapes.tube(path, 0.0105, Blocks.material("airport_rubber"), 6), Vector3.ZERO, coil)
	_spin.append(coil)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.17, 0.05, 0.26), 0.02, Vector3(side * 0.3, 0.025, 0), "#6d2531 r0.95")
	_look("Hold the rubber", "It is still moving. Slowly, to the right.", Vector3(0.34, 0.09, 0.3), Vector3(0, 0.05, 0), "airport_rubber")


func _fill_green() -> void:
	first_words = "Six alarm clocks. They agree with each other."
	for i: int in 6:
		var at := Vector3(-0.17 + (i % 3) * 0.17, 0.02, -0.075 + (i / 3) * 0.155)
		var clock := pivot(at)
		clock.rotation = Vector3(-PI / 2.0 + 0.25, 0, (i * 37 % 11 - 5) * 0.03)
		var color: String = ["#d9d2bd r0.4", "#a03a2f r0.4", "#5d8a86 r0.4", "#c0923c r0.4", "#26282c r0.4", "#d9d2bd r0.4"][i]
		var weld := Office80Weld.new()
		weld.cylinder(0.058, 0.04, Vector3(0, 0, 0), color, Vector3(90, 0, 0))
		weld.cylinder(0.05, 0.004, Vector3(0, 0, 0.0205), "#f0ebda r0.6 g0.1", Vector3(90, 0, 0))
		for side: float in [-1.0, 1.0]:
			weld.lathe([Vector2(0, 0.02), Vector2(0.012, 0.016), Vector2(0.021, 0.0), Vector2(0, 0.0)], Vector3(side * 0.03, 0.058, 0), "airport_aluminum", Vector3(0, 0, -side * 28.0), 14)
			weld.cylinder(0.004, 0.02, Vector3(side * 0.03, -0.062, 0), "airport_aluminum", Vector3(0, 0, side * 20.0))
		for hour: int in 12:
			var a := TAU * hour / 12.0
			weld.box(Vector3(0.002, 0.007, 0.001), Vector3(sin(a) * 0.043, cos(a) * 0.043, 0.0227), "#1c1c1c", Vector3(0, 0, -rad_to_deg(a)))
		# Twenty to four.
		weld.box(Vector3(0.004, 0.028, 0.001), Vector3(sin(TAU * 3.667 / 12.0) * 0.012, cos(TAU * 3.667 / 12.0) * 0.012, 0.0232), "#1c1c1c", Vector3(0, 0, -110))
		weld.box(Vector3(0.0028, 0.042, 0.001), Vector3(sin(TAU * 40 / 60.0) * 0.018, cos(TAU * 40 / 60.0) * 0.018, 0.0236), "#1c1c1c", Vector3(0, 0, -240))
		part(weld.done(), Vector3.ZERO, clock)
		var hand := pivot(Vector3(0, 0, 0.0245), clock)
		box(Vector3(0.0014, 0.05, 0.0008), Vector3(0, 0.017, 0), "#b8231c", hand)
		_hands.append(hand)
	_tick = loop("loop_airport_clocks", Vector3(0, 0.05, 0), -12.0, 7.0)
	_tick.autoplay = true
	var quiet := _look("Hold them still", "They stop. So does something down the hall.", Vector3(0.46, 0.09, 0.3), Vector3(0, 0.05, 0))
	quiet.used.connect(func(_player: Player) -> void:
		if _tick.playing:
			_tick.stop()
			set_process(false)
			quiet.prompt = "Let them go"
		else:
			_tick.play()
			set_process(true)
			quiet.prompt = "Hold them still"
			Captions.say(self, "They pick up exactly where they left off."))


func _fill_white() -> void:
	first_words = "Boarding passes. Several hundred, all for the same seat."
	var weld := Office80Weld.new()
	for i: int in 9:
		var at := Vector3(-0.19 + (i % 3) * 0.19, 0, -0.115 + (i / 3) * 0.115)
		var tall := 0.04 + (i * 5 % 4) * 0.009
		weld.box(Vector3(0.17, tall, 0.082), at + Vector3(0, tall / 2.0, 0), PAPER, Vector3(0, (i * 7 % 5 - 2) * 1.6, 0))
		weld.box(Vector3(0.172, tall + 0.001, 0.007), at + Vector3(0, tall / 2.0, 0), "#b8643a r0.7", Vector3(0, (i * 7 % 5 - 2) * 1.6, 0))
	part(weld.done(), Vector3.ZERO)
	for i: int in 9:
		var at := Vector3(-0.19 + (i % 3) * 0.19, 0.0415 + (i * 5 % 4) * 0.009, -0.115 + (i / 3) * 0.115)
		var label := words("D4   1A", 0.022, at + Vector3(0, 0, 0.024), Color("23405c"), "sign")
		label.rotation = Vector3(-PI / 2.0, deg_to_rad((i * 7 % 5 - 2) * 1.6), 0)
	handle("Take one", Vector3(0.56, 0.09, 0.36), Vector3(0, 0.04, 0), func(player: Player) -> void:
		sound("airport_paper", Vector3.ZERO, -8.0)
		Hands.of(player).take(AirportPass.new({"to": "CONCOURSE D", "name": "Here", "flight": "OA 040", "seat": "1A", "welcome": "welcome_here"})))


## A baggage carousel, running, with one cardboard box on it.
func _fill_box() -> void:
	first_words = "A baggage carousel, running. There is a box on it."
	rounded(Vector3(0.4, 0.02, 0.3), 0.004, Vector3(0, 0.01, 0), "#a9a69c r0.4")
	var toy := pivot(Vector3(0, 0.02, 0))
	var weld := Office80Weld.new()
	weld.lathe([Vector2(0.072, 0), Vector2(0.072, 0.024), Vector2(0.066, 0.026)], Vector3.ZERO, "airport_aluminum", Vector3.ZERO, 32)
	var ring := part(weld.done(), Vector3.ZERO, toy)
	ring.scale = Vector3(1.0, 1.0, 1.4)
	var belt := part(Shapes.lathe(PackedVector2Array([Vector2(0.066, 0.026), Vector2(0.032, 0.026)]), Blocks.material("airport_rubber"), 32), Vector3.ZERO, toy)
	belt.scale = Vector3(1.0, 1.0, 1.4)
	var hub := part(Shapes.lathe(PackedVector2Array([Vector2(0.033, 0.026), Vector2(0.03, 0.036), Vector2(0, 0.036)]), Blocks.material("airport_aluminum"), 24), Vector3.ZERO, toy)
	hub.scale = Vector3(1.0, 1.0, 1.4)
	box(Vector3(0.004, 0.05, 0.004), Vector3(0, 0.06, 0), "airport_aluminum", toy)
	box(Vector3(0.044, 0.018, 0.004), Vector3(0, 0.09, 0), "#f4b80c g0.7", toy)
	words("1", 0.016, Vector3(0, 0.09, 0.0025), Color("121212"), "sign", toy)
	var little := pivot(Vector3(0.05, 0.036, 0), toy)
	box(Vector3(0.02, 0.012, 0.016), Vector3.ZERO, "#a9835a r0.9", little)
	_belts.append({"gone": 0.0, "box": little})
	for i: int in 5:
		box(Vector3(0.012, 0.014, 0.012), Vector3(-0.17 + i * 0.024, 0.027, -0.115), "airport_vinyl")
	_look("Look closer", "The box on it is open, a little. Something in there is running, too.", Vector3(0.36, 0.13, 0.28), Vector3(0, 0.07, 0), "airport_flap")


func _fill_yours() -> void:
	first_words = "Your own things."
	# A coat, a toothbrush, a list of everywhere so far, and a photograph.
	rounded(Vector3(0.3, 0.05, 0.36), 0.02, Vector3(-0.14, 0.028, 0), "#3d4652 r0.95")
	rounded(Vector3(0.07, 0.012, 0.34), 0.005, Vector3(-0.08, 0.058, 0), "#353d48 r0.95")
	for i: int in 3:
		cylinder(0.009, 0.004, Vector3(-0.045, 0.055, -0.1 + i * 0.1), "#16181b r0.3")
	_look("Feel the coat", "The pockets are empty except for an elevator button. It is not lit.", Vector3(0.29, 0.06, 0.36), Vector3(-0.145, 0.035, 0), "airport_cloth")
	var brush := pivot(Vector3(0.06, 0.012, 0.0))
	rounded(Vector3(0.011, 0.007, 0.17), 0.003, Vector3.ZERO, "#4f9aa0 r0.3", brush)
	rounded(Vector3(0.01, 0.012, 0.026), 0.002, Vector3(0, 0.008, -0.068), "#f2f0ea r0.8", brush)
	_look("Touch the toothbrush", "Wet.", Vector3(0.04, 0.04, 0.19), Vector3(0.06, 0.015, 0))
	var sheet := pivot(Vector3(0.18, 0.012, -0.075))
	box(Vector3(0.17, 0.0012, 0.15), Vector3.ZERO, PAPER, sheet)
	var places := PackedStringArray()
	for stop: Dictionary in Building.stops():
		var id := "floor_entered:%d" % int(stop.level)
		if Facts.has(id) and int(stop.get("storey", 0)) == 0:
			var times := int(Facts.value(id, 1))
			places.append("%s    %s%s" % [stop.label, stop.name, "" if times < 2 else ", %d times" % times])
	places = places.slice(maxi(places.size() - 8, 0))
	var list := words("ITINERARY\n" + "\n".join(places), 0.0095, Vector3(-0.075, 0.0012, -0.066), Color("26304a"), "typed", sheet)
	list.rotation.x = -PI / 2.0
	list.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	list.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_look("Read the itinerary", "Every floor you have been to, in order. The next line is typed, but not inked.", Vector3(0.17, 0.03, 0.15), Vector3(0.18, 0.02, -0.075), "airport_paper")
	var frame := pivot(Vector3(0.18, 0.012, 0.09))
	frame.rotation.y = -0.14
	box(Vector3(0.17, 0.0016, 0.135), Vector3.ZERO, "#f4f1e8 r0.5", frame)
	var picture := part(QuadMesh.new(), Vector3(0, 0.0012, -0.008), frame)
	(picture.mesh as QuadMesh).size = Vector2(0.15, 0.1)
	picture.rotation.x = -PI / 2.0
	var film := StandardMaterial3D.new()
	film.albedo_color = Color("1c2226")
	film.roughness = 0.25
	picture.material_override = film
	picture.name = "Photograph"
	_look("Look at the photograph", "The security checkpoint, at the moment you walked through it. There is nobody in the picture.", Vector3(0.17, 0.03, 0.135), Vector3(0.18, 0.02, 0.09), "airport_paper")
	tree_entered.connect(_develop.bind(film), CONNECT_ONE_SHOT)


## The photograph is taken from the camera over the checkpoint.
func _develop(film: StandardMaterial3D) -> void:
	for node: Node in get_tree().get_nodes_in_group(&"airport_checkpoint"):
		var picture: Texture2D = node.call(&"photograph")
		if picture != null:
			film.albedo_color = Color.WHITE
			film.albedo_texture = picture
			film.emission_enabled = true
			film.emission_texture = picture
			film.emission_energy_multiplier = 0.25
