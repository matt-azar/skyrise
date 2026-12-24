class_name HauntedPigeons
extends HauntedAtticProp
## A pigeon loft. Scatter some grain and they come down for it, and one of them
## has a message that has been on its way since the 1920s.

const NESTS: Array[Vector3] = [Vector3(-0.5, 1.05, 0.14), Vector3(0.04, 1.49, 0.14), Vector3(0.5, 1.05, 0.14), Vector3(-0.44, 1.92, 0.14)]
const FEED := 7.0

var letters := 0

var _birds: Array[Node3D] = []
var _heads: Array[Node3D] = []
var _grain: Node3D
var _post: Interactable
var _feeding := 0.0
var _clock := 0.0
var _coo := 3.0


func _ready() -> void:
	remember()
	for i: int in NESTS.size():
		_birds.append(_bird(["#5a626c r0.8", "#8a857c r0.8", "#4a4f5a r0.8", "#c9c4b8 r0.8"][i], NESTS[i]))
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


func _bird(coat: String, at: Vector3) -> Node3D:
	var bird := pivot(at)
	part(HauntedShapes.sphere(Vector3(0.12, 0.12, 0.2), Blocks.material(coat), 14), Vector3(0, 0.1, 0), bird).rotation.x = -0.35
	part(HauntedShapes.prism(PackedVector2Array([Vector2(-0.03, 0), Vector2(0.03, 0), Vector2(0.045, 0.13), Vector2(-0.045, 0.13)]), 0.012, Blocks.material(coat)), Vector3(0, 0.075, -0.07), bird).rotation.x = -1.75
	for side: float in [-1.0, 1.0]:
		part(HauntedShapes.sphere(Vector3(0.03, 0.09, 0.17), Blocks.material("#3a3e46 r0.8"), 10), Vector3(side * 0.055, 0.105, -0.015), bird).rotation.x = -0.4
		cylinder(0.004, 0.05, Vector3(side * 0.025, 0.02, 0.01), "#a04a3a r0.7", bird)
	var head := pivot(Vector3(0, 0.15, 0.07), bird)
	part(HauntedShapes.lathe(PackedVector2Array([Vector2(0.042, -0.03), Vector2(0.03, 0.02), Vector2(0.02, 0.05)]), Blocks.material("#3f6a5e r0.35 m0.3"), 12), Vector3.ZERO, head)
	ball(0.027, Vector3(0, 0.065, 0.006), coat, head)
	part(HauntedShapes.lathe(PackedVector2Array([Vector2(0.008, 0), Vector2(0, 0.026)]), Blocks.material("#2a2622 r0.6"), 8), Vector3(0, 0.062, 0.029), head).rotation.x = PI / 2.0
	for side: float in [-1.0, 1.0]:
		ball(0.005, Vector3(side * 0.023, 0.07, 0.016), "#d86a2a r0.2 g0.3", head)
	_heads.append(head)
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
		_heads[i].rotation.x = maxf(sin(beat * 2.0), 0.0) * 1.5 if down else 0.0
		_heads[i].rotation.y = 0.0 if down else floorf(sin(beat) * 2.5) * 0.4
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
