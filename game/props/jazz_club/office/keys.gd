class_name LullOfficeKeys
extends Prop
## Every key in the club, on numbered hooks.

const COLUMNS := 9
const EMPTY: Array[int] = [7, 13, 22, 30, 34] # Of 36 hooks, so 31 keys.
const TAGS: Array[String] = ["Bar", "Bar storeroom", "Stage piano", "Cellar", "Coal hatch", "Hat check", "Hat check drawer", "Unused", "Stage door", "Darkroom", "Ladies' washroom", "Gents' washroom", "Alley", "Unused", "Table drawers", "Bandstand", "Roof", "Ice box", "Kitchen", "Kitchen pantry", "Hall clock", "Recording booth", "Unused", "Shop front", "Shop register", "Stock room", "Star's dressing room", "Band room", "Arranger's room", "Office", "Unused", "Filing cabinets", "Telephone booths", "Camera studio", "Unused", "Fuse box"]

var held := -1 # The hook whose key was taken, or -1.

var _keys: Dictionary[int, Node3D] = {}


func _ready() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 31
	var hooks: Array = []
	for i: int in 36:
		var at := _at(i)
		hooks.append([Shapes.tube(PackedVector3Array([Vector3(0, 0.004, 0), Vector3(0, 0.0, 0.016), Vector3(0, 0.006, 0.02)]), 0.0018, Blocks.material("#b8924e r0.32 m0.9"), 6), Transform3D(Basis.IDENTITY, at)])
		hooks.append([LullAlley.rod(0.01, 0.002, "#ece2c6 r0.5", 12), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), at + Vector3(0, 0.024, 0.001))])
		words(str(i + 1), 0.011, at + Vector3(0, 0.024, 0.0026), Color("2a1c10"), "sign").visibility_range_end = 2.6
		if i in EMPTY:
			continue
		var key := pivot(at + Vector3(0, 0.002, 0.012))
		add_key(key, dice.randi() % 4, dice.randf_range(0.8, 1.15))
		key.rotation.z = dice.randf_range(-0.12, 0.12)
		_keys[i] = key
	part(LullAlley.joined(hooks), Vector3.ZERO)
	box(Vector3(0.36, 0.034, 0.003), Vector3(0, 0.665, 0.0235), "#efe6cc r0.7")
	words("31 KEYS", 0.026, Vector3(0, 0.665, 0.0255), Color("7a2a22"), "typed")
	handle("Take a key", Vector3(0.96, 0.56, 0.08), Vector3(0, 0.33, 0.04), _on_use)


func _at(i: int) -> Vector3:
	return Vector3(-0.42 + (i % COLUMNS) * 0.105, 0.545 - (i / COLUMNS) * 0.145, 0.022)


static func add_key(parent: Node3D, kind: int, size: float) -> void:
	var paint := Blocks.material(["#b8924e r0.32 m0.9", "#8a8a86 r0.35 m0.9", "#5a4a3a r0.5 m0.7", "#c9c8c4 r0.25 m1"][kind])
	var parts: Array = []
	var bow := PackedVector3Array()
	for i: int in 13:
		bow.append(Vector3(cos(TAU * i / 12.0) * 0.011, -0.011 + sin(TAU * i / 12.0) * 0.011, 0) * size)
	parts.append([Shapes.tube(bow, 0.0022, paint, 6), Transform3D.IDENTITY])
	parts.append([Shapes.tube(PackedVector3Array([Vector3(0, -0.022, 0) * size, Vector3(0, -0.066, 0) * size]), 0.0024, paint, 6), Transform3D.IDENTITY])
	for k: int in 2 + kind % 2:
		var tooth := BoxMesh.new()
		tooth.size = Vector3(0.012 - 0.002 * k, 0.005, 0.0025) * size
		tooth.material = paint
		parts.append([tooth, Transform3D(Basis.IDENTITY, Vector3(0.006, -0.064 + k * 0.008, 0) * size)])
	Blocks.add_mesh(parent, "Key", LullAlley.joined(parts), Vector3.ZERO)


func _on_use(player: Player) -> void:
	if held >= 0:
		if Hands.has(self, "jazz_key"):
			Hands.of(player).discard()
		_hang_back()
		return
	var hooks := _keys.keys()
	var which: int = hooks[randi() % hooks.size()]
	held = which
	_keys[which].visible = false
	sound("jazz_office_click", _at(which), -8.0, 1.3)
	var key := Held.new(&"jazz_key", "Key %d" % (which + 1), Vector3(0.06, 0.03, 0.14))
	var turned := Node3D.new()
	turned.rotation.x = 1.2
	key.add_child(turned)
	add_key(turned, which % 4, 1.4)
	key.pose = Transform3D(Basis.IDENTITY, Vector3(0.17, -0.16, -0.42))
	key.verb = "Read the tag"
	var tag := TAGS[which]
	key.on_use = func(by: Player) -> void: Captions.say(by, "The tag says: \"%s.\"" % tag.trim_suffix("."), 4.0)
	key.tree_exited.connect(func() -> void:
		if is_inside_tree() and key.is_queued_for_deletion() and held == which:
			_hang_back.call_deferred())
	Hands.of(player).take(key)
	Captions.say(self, "Key %d. \"%s.\"" % [which + 1, tag.trim_suffix(".")], 4.0)


func _hang_back() -> void:
	if held < 0:
		return
	_keys[held].visible = true
	sound("jazz_office_click", _at(held), -8.0, 1.1)
	held = -1


