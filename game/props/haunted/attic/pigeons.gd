class_name HauntedPigeons
extends HauntedAtticProp
## A pigeon loft. Scatter some grain and they come down for it, and one of them
## has a message that has been on its way since the 1920s.

const NESTS: Array[Vector3] = [Vector3(-0.5, 1.05, 0.14), Vector3(0.04, 1.49, 0.14), Vector3(0.5, 1.05, 0.14), Vector3(-0.44, 1.92, 0.14)]
const FEED := 7.0
const BIRD := "res://art/models/dove_scan/dove_scan.gltf"
const COATS: Array[Color] = [Color("7a828e"), Color("b0a89c"), Color("666c7a"), Color("ffffff")]

var letters := 0

var _birds: Array[Node3D] = []
var _heads: Array[Node3D] = []
var _rest: Basis ## How the head sits on the neck.
var _grain: Node3D
var _post: Interactable
var _feeding := 0.0
var _clock := 0.0
var _coo := 3.0


func _ready() -> void:
	remember()
	for i: int in NESTS.size():
		_birds.append(_bird(COATS[i], NESTS[i]))
	_grain = pivot(Vector3(0, 0.012, 0.85))
	for i: int in 34:
		ball(0.006, Vector3(sin(i * 2.4) * 0.03 * sqrt(i) * 2.2, 0, cos(i * 2.4) * 0.03 * sqrt(i)), "#c8a050 r0.8", _grain)
	_grain.hide()
	handle("Scatter some grain", Vector3(0.36, 0.4, 0.36), Vector3(0.86, 0.6, 0.34), func(_by: Player) -> void: feed())
	_post = handle("Take the message", Vector3(0.24, 0.24, 0.24), Vector3(0, 0.1, 0), _take, _birds[3])
	var tag := cylinder(0.008, 0.03, Vector3(0.03, 0.012, 0.02), "haunted_brass", _birds[3])
	tag.name = "Tag"
	allow(_post, false)
	if house() != null:
		house().news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"toll" and _feeding <= 0.0 and is_near():
				_ruffle())


func _bird(coat: Color, at: Vector3) -> Node3D:
	var bird := pivot(at)
	var model := (load(BIRD) as PackedScene).instantiate() as Node3D
	var scan: Material = null
	for mesh: Node in model.find_children("*", "MeshInstance3D", true, false):
		var shape := mesh as MeshInstance3D
		if scan == null:
			scan = shape.mesh.surface_get_material(0).duplicate() as Material
			(scan as BaseMaterial3D).albedo_color = coat
		shape.material_override = scan
		shape.visibility_range_end = 14.0
	model.position.y = -0.021
	bird.add_child(model)
	var head := model.get_node(^"Head") as Node3D
	_rest = head.basis
	_heads.append(head)
	Blocks.light_from_probes(model)
	return bird


func feed() -> void:
	if _feeding > 0.0:
		return
	_feeding = FEED
	_grain.show()
	sound("greenhouse_sow", Vector3(0, 0.1, 0.8), -10.0)
	for i: int in _birds.size():
		var spot := Vector3(-0.3 + i * 0.2, 0, 0.75 + 0.16 * (i % 2))
		_fly(_birds[i], spot, 0.3 + i * 0.22)
	var pecks := create_tween().set_loops(4)
	pecks.tween_interval(1.4)
	pecks.tween_callback(sound.bind("haunted_attic_peck", Vector3(0, 0.05, 0.8), -14.0))
	fact("haunted_attic_pigeons")
	if letters < words_for("pigeon").size():
		allow(_post, true)


func _fly(bird: Node3D, to: Vector3, wait: float) -> void:
	var hop := create_tween().set_trans(Tween.TRANS_SINE)
	hop.tween_interval(wait)
	hop.tween_callback(sound.bind("haunted_attic_wings", to, -12.0, randf_range(0.95, 1.1)))
	hop.tween_property(bird, ^"position", (bird.position + to) / 2.0 + Vector3(0, 0.25, 0.1), 0.35)
	hop.tween_property(bird, ^"position", to, 0.35)


func _ruffle() -> void:
	for i: int in _birds.size():
		var jump := create_tween()
		jump.tween_interval(i * 0.06)
		jump.tween_property(_birds[i], ^"position:y", NESTS[i].y + 0.05, 0.1)
		jump.tween_property(_birds[i], ^"position:y", NESTS[i].y, 0.15)
	sound("haunted_attic_wings", Vector3(0, 1.5, 0.3), -14.0, 1.2)


func _take(by: Player) -> void:
	var note := Held.new(&"pigeon_post", "Message", Vector3(0.16, 0.004, 0.1))
	var paper := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.18, 0.11)
	quad.material = Blocks.material("#e6dabb r0.9")
	paper.mesh = quad
	paper.rotation.x = -PI / 2.0
	paper.position.y = 0.002
	note.add_child(paper)
	var ink := words(String(words_for("pigeon")[letters]), 0.0115, Vector3(0, 0, 0.001), Color("2a2622"), "hand", paper)
	ink.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ink.width = 0.16 / ink.pixel_size
	note.pose = Transform3D(Basis(Vector3.RIGHT, 1.3), Vector3(0.1, -0.1, -0.32))
	Hands.of(by).take(note)
	letters += 1
	allow(_post, false)
	sound("page", Vector3(0, 0.2, 0.8), -12.0, 1.4)


func _process(delta: float) -> void:
	if not is_near(14.0):
		return
	_clock += delta
	_coo -= delta
	if _coo < 0.0:
		_coo = randf_range(5.0, 14.0)
		sound("haunted_attic_coo", _birds[randi() % 4].position, -18.0, randf_range(0.9, 1.1))
	var down := _feeding > 0.0
	for i: int in _heads.size():
		var beat := _clock * (3.1 if down else 0.5) + i * 1.9
		var turn := Vector3(maxf(sin(beat * 2.0), 0.0) * 0.8, 0, 0) if down else Vector3(0, floorf(sin(beat) * 2.5) * 0.4, 0)
		_heads[i].basis = _rest * Basis.from_euler(turn)
	(_birds[3].get_node(^"Tag") as Node3D).visible = _post.enabled
	if down:
		_feeding -= delta
		# The one with the message waits for it to be taken.
		if _feeding <= 0.0 and _post.enabled:
			_feeding = 1.0
		elif _feeding <= 0.0:
			_grain.hide()
			for i: int in _birds.size():
				_fly(_birds[i], NESTS[i], i * 0.2)


func capture() -> Variant:
	return letters


func restore(state: Variant) -> void:
	letters = int(state)
