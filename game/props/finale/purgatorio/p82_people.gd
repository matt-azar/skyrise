class_name P82People
extends Prop
## The wrathful in the smoke, stone people who walk in a row, each with a hand on the shoulder of the one
## before: "E'en as a blind man goes behind his guide". They lead from the edge of the smoke to the knot.
## Marco the Lombard stands beside them. The visions of cantos 15 and 17 are cut into the cliff,
## and come in the smoke, made of it (`appear`).

const VISION := preload("res://game/props/finale/purgatorio/p82_vision.gdshader")
const BUBBLE := preload("res://game/props/finale/purgatorio/p82_bubble.gdshader")
const LED: Array[String] = ["p82_led_a", "p82_led_b", "p82_led_c", "p82_led_d"]
const ORDER: Array[int] = [0, 1, 3, 2, 0, 3, 1, 0, 2, 3, 1, 0, 3, 2, 1, 0, 3, 0, 2, 1, 3, 0, 1, 3]
const FIRST := -5.6 ## Where on the way the row begins and ends.
const LAST := 13.7
const STEP := 0.64 ## An arm's length: see ARMS in tools/finale/figures/p82.py. Also in tools/finale/p82_shaders.py.
const PANELS: Array[float] = [17.6, 13.4, 9.2, 5.0, 0.8, -3.4] # The same as in tools/finale/land/p82.py.
const RELIEF_SIZE: Array[float] = [1.14, 1.12, 1.04, 1.34, 0.86, 1.22]
const MARCO := Vector3(2.35, 0, 2.6)
## Who is in each vision: the figure, where, turned how far, and how large. Then its lines of the poem.
const VISIONS: Array[Dictionary] = [
	{"who": [["p82_mother", Vector3(-0.55, 0, 0), 38.0, 1.0], ["p82_boy", Vector3(0.62, 0, 0.35), -62.0, 1.0]], "canto": 15, "lines": [90, 91]},
	{"who": [["p82_lord", Vector3(-0.62, 0, 0), 28.0, 1.0], ["p82_wife", Vector3(0.72, 0, 0.25), -52.0, 1.0]], "canto": 15, "lines": [104, 105]},
	{"who": [["p82_stephen", Vector3(-0.1, 0, 0.45), 8.0, 1.0], ["p82_stoner_a", Vector3(1.08, 0, -0.1), -72.0, 0.92], ["p82_stoner_b", Vector3(-1.02, 0, -0.25), 64.0, 0.86]], "canto": 15, "lines": [109, 110, 111]},
	{"who": [["p82_procne", Vector3(0, 0.1, 0), 0.0, 0.74]], "canto": 17, "lines": [19, 20]},
	{"who": [["p82_haman", Vector3(0, 0.78, -0.1), 0.0, 0.8], ["p82_mordecai", Vector3(-1.05, 0, 0.2), 50.0, 0.86], ["standing_robed", Vector3(1.05, 0, 0.2), -46.0, 0.86]], "canto": 17, "lines": [26, 27]},
	{"who": [["p82_lavinia", Vector3(0, 0, 0.1), 12.0, 1.12]], "canto": 17, "lines": [37, 38]},
]
const COMES_SECONDS := 1.8
const BURST_SECONDS := 0.8

var showing := -1
var reach := 0.0

var _smoke: P82Smoke
var _groups: Array[Node3D] = []
var _materials: Array[ShaderMaterial] = []
var _skins: Array[ShaderMaterial] = []
var _labels: Array[Label3D] = []
var _tween: Tween


static func of(node: Node) -> P82People:
	return node.get_tree().get_first_node_in_group(&"p82_people") as P82People


## The way the row takes over the terrace, by how far south.
static func on_row(z: float) -> Vector3:
	return Vector3(-0.7 + 0.95 * sin(z * 0.27 + 0.4), 0, z)


static func marble(shadow := 1.0) -> ShaderMaterial:
	var material := FinaleFigures.stone(Color("#c9c1b2"), 0.62, 0.0, 0.3)
	material.shader = P82Smoke.STONE
	material.set_shader_parameter(&"seen", Vector2(shadow, 1.0))
	material.set_shader_parameter(&"rim", 0.05)
	return material


func _ready() -> void:
	add_to_group(&"p82_people")
	_smoke = P82Smoke.of(self)
	_add_row()
	_add_marco()
	_add_reliefs()
	_add_visions()
	for node: Node in find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).lod_bias = 0.3 # Forty people in one view.


func _add_row() -> void:
	var stone := marble()
	stone.set_shader_parameter(&"color", Color("#b5aea2"))
	var places: Array[Array] = [[], [], [], []]
	var z := FIRST
	var count := 0
	while z < LAST:
		var here := on_row(z)
		var ahead := on_row(z - 0.4) - here
		var turn := atan2(ahead.x, ahead.z)
		if count == 0:
			var first := FinaleFigures.one("p82_first", stone)
			first.position = here
			first.rotation.y = turn
			add_child(first)
			_smoke.cover(first)
		else:
			(places[ORDER[count % ORDER.size()]] as Array).append(Transform3D(Basis(Vector3.UP, turn), here))
		var solid := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = 0.27
		shape.height = 1.8
		solid.shape = shape
		solid.position = here + Vector3.UP * 0.9
		add_child(solid)
		z += STEP
		count += 1
	for kind: int in LED.size():
		# One by one, so that those far off are drawn plainer.
		for place: Transform3D in places[kind]:
			var led := FinaleFigures.one(LED[kind], stone)
			led.transform = place
			add_child(led)
			_smoke.cover(led)


func _add_marco() -> void:
	var marco := FinaleFigures.one("p82_marco", marble())
	marco.position = MARCO
	marco.rotation.y = deg_to_rad(-12.0)
	add_child(marco)
	_smoke.cover(marco)
	var solid := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.3
	shape.height = 1.8
	solid.shape = shape
	solid.position = MARCO + Vector3.UP * 0.9
	add_child(solid)
	handle("Listen", Vector3(0.8, 1.5, 0.8), MARCO + Vector3.UP * 1.0, func(_who: Player) -> void: _speak())


func _speak() -> void:
	var words := FinalePoem.lines("purgatorio", 16)
	Captions.say(self, "\n".join([words[45], words[46], words[47], words[48]]), 9.0)
	sound("finale_p82_voice", MARCO + Vector3.UP * 1.6, -8.0)


func _add_reliefs() -> void:
	for i: int in PANELS.size():
		var group := pivot(Vector3(-6.36, 0.79, PANELS[i]))
		group.rotation.y = PI / 2.0
		var size := RELIEF_SIZE[i]
		group.scale = Vector3(size, size, 0.62)
		_fill(group, i, marble(0.9))
		# A slab of colored marble behind them, red and green in turn, in a gilded edge.
		var slab := FinaleFigures.stone(Color("#4a1712") if i % 2 == 0 else Color("#12301f"), 0.25, 0.0, 0.35)
		slab.shader = P82Smoke.STONE
		FinaleFigures.carve(slab)
		slab.set_shader_parameter(&"shine", 0.10)
		slab.set_shader_parameter(&"seen", Vector2(0.45, 1.0))
		var edge := FinaleFigures.stone(Color("#a8752a"), 0.35, 0.8, 0.0)
		edge.shader = P82Smoke.STONE
		FinaleFigures.carve(edge)
		edge.set_shader_parameter(&"shine", 0.5)
		edge.set_shader_parameter(&"seen", Vector2(0.6, 1.0))
		var back := pivot(Vector3(-6.82, 0.80, PANELS[i]))
		var plate := part(Blocks.box_mesh(Vector3(0.06, 2.12, 2.62), "#ffffff"), Vector3(0, 1.10, 0), back)
		plate.material_override = slab
		for bar: Array in [[Vector3(0.09, 0.045, 2.72), Vector3(0, 2.18, 0)], [Vector3(0.09, 0.045, 2.72), Vector3(0, 0.02, 0)], [Vector3(0.09, 2.2, 0.045), Vector3(0, 1.10, 1.335)], [Vector3(0.09, 2.2, 0.045), Vector3(0, 1.10, -1.335)]]:
			part(Blocks.box_mesh(bar[0], "#ffffff"), bar[1], back).material_override = edge
		_smoke.cover(back)
		_smoke.cover(group)


func _fill(group: Node3D, which: int, material: Material) -> void:
	for who: Array in VISIONS[which].who:
		var figure := FinaleFigures.one(who[0], material)
		figure.position = who[1]
		figure.rotation.y = deg_to_rad(who[2])
		figure.scale = Vector3.ONE * float(who[3])
		group.add_child(figure)


## Each stands where the player goes next, between two ropes, and looks at them.
static func vision_place(which: int) -> Vector3:
	var a := TAU * (which + 0.52) / P82Knot.ROPES
	return Vector3(P82Knot.MIDDLE.x, 0, P82Knot.MIDDLE.z) + Vector3(-sin(a), 0, cos(a)) * 6.3


func _add_visions() -> void:
	var ball_ := SphereMesh.new()
	ball_.radius = 1.0
	ball_.height = 2.0
	ball_.radial_segments = 48
	ball_.rings = 24
	for i: int in VISIONS.size():
		var material := ShaderMaterial.new()
		material.shader = VISION
		material.set_shader_parameter(&"smoke_noise", P82Smoke.noise())
		var skin := ShaderMaterial.new()
		skin.shader = BUBBLE
		material.render_priority = 2
		skin.render_priority = 2
		skin.set_shader_parameter(&"smoke_noise", P82Smoke.noise())
		var at := vision_place(i)
		var group := pivot(at + Vector3.UP * 0.12)
		var knot := P82Knot.MIDDLE - at
		group.rotation.y = atan2(knot.x, knot.z) - 0.5
		group.scale = Vector3.ONE * 1.1
		_fill(group, i, material)
		var bubble := part(ball_, Vector3(0, 1.05, 0.05), group)
		bubble.scale = Vector3(1.75, 1.62, 1.3)
		bubble.material_override = skin
		bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var poem := FinalePoem.lines("purgatorio", int(VISIONS[i].canto))
		var said := PackedStringArray()
		for line: int in VISIONS[i].lines:
			said.append(poem[line - 1])
		var label := words("\n".join(said), 0.115, Vector3(0, -0.02, 1.25), Color(1.0, 0.86, 0.66, 0.0), "garamond_italic", group)
		label.shaded = false
		label.no_depth_test = false
		label.render_priority = 3
		for node: Node in group.find_children("*", "MeshInstance3D", true, false):
			(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group.hide()
		_groups.append(group)
		_materials.append(material)
		_skins.append(skin)
		_labels.append(label)


## How far off the stone people are drawn, because the smoke hides the rest. 0 is any distance.
func set_reach(meters: float) -> void:
	meters = snappedf(meters, 2.0)
	if reach == meters:
		return
	reach = meters
	for node: Node in find_children("*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		var stone := piece.material_override as ShaderMaterial
		if stone != null and stone.shader == P82Smoke.STONE:
			piece.visibility_range_end = meters


## One of the visions gathers in the smoke.
func appear(which: int) -> void:
	burst()
	showing = which
	_groups[which].show()
	_tween = create_tween().set_parallel()
	for material: ShaderMaterial in [_materials[which], _skins[which]]:
		material.set_shader_parameter(&"burst", 0.0)
		_tween.tween_method(func(much: float) -> void: material.set_shader_parameter(&"strength", much), 0.0, 1.0, COMES_SECONDS)
	_tween.tween_property(_labels[which], "modulate:a", 0.95, COMES_SECONDS).from(0.0).set_delay(0.6)
	sound("finale_p82_vision", vision_place(which) + Vector3.UP * 1.2, -7.0, 1.0 - 0.04 * which)


## And bursts, "in fashion of a bubble".
func burst() -> void:
	if showing < 0:
		return
	var which := showing
	showing = -1
	if _tween != null:
		_tween.kill()
	var tween := create_tween().set_parallel()
	for material: ShaderMaterial in [_materials[which], _skins[which]]:
		material.set_shader_parameter(&"strength", 1.0)
		tween.tween_method(func(much: float) -> void: material.set_shader_parameter(&"burst", much), 0.0, 1.0, BURST_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(_labels[which], "modulate:a", 0.0, BURST_SECONDS * 0.6)
	tween.chain().tween_callback(_groups[which].hide)
	sound("finale_p82_burst", vision_place(which) + Vector3.UP * 1.2, -9.0)
