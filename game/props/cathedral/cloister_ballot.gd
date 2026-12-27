extends Prop
## The chapter votes in secret, as cathedral chapters have for centuries: a white pebble for yes and a
## black one for no, dropped in a box. The first vote is the election of a dean. Thirty-nine canons
## have voted. The fortieth pebble is the player's.

const WORDS := "res://data/cathedral/cloister.json"
const STONES := 26 # In each bowl
const BOX := Vector3(0.27, 0.86, -0.02)

var motion := 0
var cast := "" # The player's pebble in the box: "white", "black" or none
var counted := false

var _motions: Array = []
var _drawer: Node3D
var _heap: Dictionary[String, MultiMeshInstance3D] = {}
var _card: Label3D
var _slot: Interactable
var _count: Interactable
var _busy := false

static var _stone: Mesh


func _ready() -> void:
	remember()
	_motions = Building.read_json(WORDS).motions
	if _stone == null:
		_stone = Shapes.sphere(Vector3(0.026, 0.016, 0.021), null, 8)
	var dice := RandomNumberGenerator.new()
	dice.seed = 40
	for color: String in ["white", "black"]:
		var places: Array[Transform3D] = []
		for i: int in STONES:
			var r := 0.085 * sqrt(dice.randf())
			var a := dice.randf() * TAU
			places.append(Transform3D(Basis.from_euler(Vector3(dice.randf_range(-0.4, 0.4), a, dice.randf_range(-0.4, 0.4))), Vector3(cos(a) * r, 0.03 + 0.024 * dice.randf() + r * 0.2, sin(a) * r)))
		var bowl := _many(places, color)
		bowl.position = Vector3(-0.56 if color == "white" else -0.27, 0.865, 0.08)
		add_child(bowl)
		handle("Take a %s pebble" % color, Vector3(0.25, 0.14, 0.25), bowl.position + Vector3(0, 0.05, 0), _take.bind(color))
	_drawer = pivot(Vector3(BOX.x, 0.88, BOX.z))
	var made := BowlingAssembly.new()
	made.box(Vector3(0.314, 0.1, 0.016), Vector3(0, 0.05, 0.132), CathedralCloister.OAK)
	made.box(Vector3(0.3, 0.01, 0.26), Vector3(0, 0.008, 0), "#6d1b22 r0.95")
	for side: float in [-1.0, 1.0]:
		made.box(Vector3(0.01, 0.06, 0.26), Vector3(side * 0.148, 0.035, 0), CathedralCloister.OAK)
	made.box(Vector3(0.006, 0.05, 0.26), Vector3(0, 0.03, 0), CathedralCloister.OAK)
	made.ball(Vector3.ONE * 0.03, Vector3(0, 0.05, 0.152), CathedralCloister.BRASS)
	part(made.build(), Vector3.ZERO, _drawer)
	_slot = handle("", Vector3(0.4, 0.2, 0.36), Vector3(BOX.x, 1.2, BOX.z), _drop)
	_count = handle("Count the pebbles", Vector3(0.34, 0.12, 0.08), Vector3(BOX.x, 0.93, 0.16), _open)
	var stand := BowlingAssembly.new()
	stand.box(Vector3(0.36, 0.2, 0.01), Vector3(-0.42, 1.03, -0.17), "#dccfae r0.9", Vector3(-12, 0, 0))
	stand.box(Vector3(0.38, 0.016, 0.05), Vector3(-0.42, 0.925, -0.135), CathedralCloister.BRASS)
	stand.box(Vector3(0.05, 0.07, 0.04), Vector3(-0.42, 0.89, -0.16), CathedralCloister.BRASS)
	part(stand.build(), Vector3.ZERO)
	_card = words("", 0.021, Vector3(-0.42, 1.032, -0.162), Color("2a2622"), "serif")
	_card.rotation.x = deg_to_rad(-12)
	_card.width = 0.32 / _card.pixel_size
	_card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card.shaded = true
	_card.visibility_range_end = 7.0
	_show()


func _process(_delta: float) -> void:
	if CathedralCloister.near(self, 3.5) and not _busy:
		_ask()


func _ask() -> void:
	var held := _held()
	_slot.prompt = "Drop the %s pebble in the box" % held if not held.is_empty() and cast.is_empty() else "Read the question"


func _held() -> String:
	var held := Hands.carried(self)
	return String(held.id).get_slice(":", 1) if held != null and String(held.id).begins_with("cathedral_pebble:") else ""


func _many(places: Array[Transform3D], color: String) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = _stone
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = Blocks.material("#d9d4c6 r0.45" if color == "white" else "#1a1b1f r0.35")
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.visibility_range_end = 12.0
	return node


func _take(player: Player, color: String) -> void:
	if _held() == color:
		Hands.of(player).discard()
	else:
		if not _held().is_empty():
			Hands.of(player).discard()
		var pebble := Held.new(StringName("cathedral_pebble:" + color), color.capitalize() + " pebble", Vector3(0.03, 0.02, 0.025))
		pebble.pose.origin = Vector3(0.16, -0.16, -0.36)
		var body := MeshInstance3D.new()
		body.mesh = _stone
		body.material_override = Blocks.material("#d9d4c6 r0.45" if color == "white" else "#1a1b1f r0.35")
		body.position.y = 0.008
		pebble.add_child(body)
		Hands.of(player).take(pebble)
	sound("rome_brutus_pebble", Vector3(-0.4, 0.9, 0.1), -12.0)
	_ask()


func _drop(player: Player) -> void:
	var held := _held()
	if _busy or held.is_empty() or not cast.is_empty():
		Captions.say(self, "“%s” White means yes and black means no." % String(_motions[motion].text))
		return
	Hands.of(player).discard()
	cast = held
	sound("cathedral_cloister_pebble_box", Vector3(BOX.x, 1.0, 0), -4.0)
	_show()


func _open(_player: Player) -> void:
	if _busy:
		return
	if cast.is_empty():
		Captions.say(self, "Thirty-nine canons have voted. Yours is the last vote. Take a white or a black pebble.")
		return
	_busy = true
	CathedralCloister.allow(_count, false)
	_fill()
	counted = true
	sound("drawer_open", Vector3(BOX.x, 0.93, 0.1), -10.0, 1.3)
	create_tween().tween_property(_drawer, ^"position:z", BOX.z + 0.24, 0.5).set_trans(Tween.TRANS_SINE)
	var now: Dictionary = _motions[motion]
	var white := int(now.white) + (1 if cast == "white" else 0)
	Captions.say(self, "%d white, %d black." % [white, 40 - white], 3.0)
	await get_tree().create_timer(3.1, false).timeout
	var verdict := String(now["for" if cast == "white" or String(now.against).is_empty() else "against"])
	Captions.say(self, verdict, 5.0)
	await get_tree().create_timer(5.2, false).timeout
	create_tween().tween_property(_drawer, ^"position:z", BOX.z, 0.5).set_trans(Tween.TRANS_SINE)
	sound("drawer_close", Vector3(BOX.x, 0.93, 0.1), -10.0, 1.3)
	await get_tree().create_timer(0.6, false).timeout
	_empty()
	motion = (motion + 1) % _motions.size()
	cast = ""
	counted = false
	sound("page", Vector3(-0.42, 1.0, -0.1), -12.0)
	_show()
	_busy = false
	CathedralCloister.allow(_count, true)


## Lays the pebbles out in the drawer, white on the left.
func _fill() -> void:
	_empty()
	var white := int(_motions[motion].white) + (1 if cast == "white" else 0)
	for color: String in ["white", "black"]:
		var places: Array[Transform3D] = []
		for i: int in (white if color == "white" else 40 - white):
			var x := (-0.128 if color == "white" else 0.022) + i % 5 * 0.0265
			places.append(Transform3D(Basis(Vector3.UP, i * 1.7), Vector3(x, 0.021 + 0.0 * i, -0.112 + i / 5 * 0.0285)))
		_heap[color] = _many(places, color)
		_drawer.add_child(_heap[color])


func _empty() -> void:
	for node: MultiMeshInstance3D in _heap.values():
		node.queue_free()
	_heap.clear()


func _show() -> void:
	var now: Dictionary = _motions[motion]
	_card.text = "%s\n%s" % [now.year, now.text]
	_ask()


func capture() -> Dictionary:
	return {"motion": posmod(motion + (1 if counted else 0), _motions.size()), "cast": "" if counted else cast}


func restore(state: Dictionary) -> void:
	motion = posmod(int(state.get("motion", 0)), _motions.size())
	cast = String(state.get("cast", ""))
	_show()
