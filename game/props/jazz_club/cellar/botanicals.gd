class_name LullCellarBotanicals
extends Prop
## The botanicals: five drawers of seeds and roots, five jars, and a balance with a copper
## pan. Each use puts one scoop in the pan, which is carried to the still.

const PAN := &"jazz_cellar_pan"
const REST := Vector3(-0.36, 1.115, 0.02) # Where the pan hangs level.
const BEAM := Vector3(-0.12, 1.36, 0.02)
const DRAWERS := 5

var scoops: Array = []

var _pan: Node3D
var _heap: Node3D
var _beam: Node3D
var _other: Node3D
var _pan_handle: Interactable
var _drawers: Array[Node3D] = []


func _ready() -> void:
	remember()
	var ids := LullCellarGin.BOTANICALS.keys()
	for i: int in DRAWERS:
		var drawer := pivot(Vector3(-0.58 + i * 0.29, 0.77, 0.2))
		var weld := BowlingAssembly.new()
		weld.rounded(Vector3(0.27, 0.17, 0.022), 0.005, Vector3(0, 0, 0.011), "jazz_wood_loose")
		weld.box(Vector3(0.24, 0.13, 0.32), Vector3(0, -0.01, -0.16), "#3a2a1e r0.8")
		weld.box(Vector3(0.22, 0.012, 0.3), Vector3(0, 0.056, -0.155), String(LullCellarGin.BOTANICALS[ids[i]][1]))
		weld.box(Vector3(0.13, 0.036, 0.004), Vector3(0, 0.03, 0.023), "#e6dabd r0.8")
		weld.lathe([Vector2(0, 0), Vector2(0.018, 0.001), Vector2(0.008, 0.01), Vector2(0.014, 0.022), Vector2(0, 0.028)], Vector3(0, -0.035, 0.022), "#b8924e r0.32 m0.9", Vector3(90, 0, 0), 12)
		part(weld.build(), Vector3.ZERO, drawer)
		_say(LullCellarGin.title(ids[i]).to_upper(), 0.017, Vector3(0, 0.03, 0.026), drawer, 0.12)
		_drawers.append(drawer)
		handle("Add " + LullCellarGin.title(ids[i]).to_lower(), Vector3(0.27, 0.17, 0.1), Vector3(-0.58 + i * 0.29, 0.77, 0.23), add.bind(ids[i]))
	for i: int in DRAWERS:
		var id: String = ids[DRAWERS + i]
		var at := Vector3(-0.56 + i * 0.28, 1.585, 0.0)
		_jar(id, at)
		handle("Add " + (LullCellarGin.title(id).to_lower() if id != "unlabeled" else "some of the unlabeled jar"), Vector3(0.18, 0.26, 0.18), at + Vector3(0, 0.13, 0.02), add.bind(id))
	_beam = pivot(BEAM)
	var arm := BowlingAssembly.new()
	arm.tube([Vector3(-0.24, 0, 0), Vector3(-0.1, 0.014, 0), Vector3(0, 0.02, 0), Vector3(0.1, 0.014, 0), Vector3(0.24, 0, 0)], 0.0055, "#b8924e r0.3 m0.9")
	arm.box(Vector3(0.004, 0.12, 0.003), Vector3(0, -0.05, 0.012), "#1a1614 r0.5")
	part(arm.build(), Vector3.ZERO, _beam)
	_pan = pivot(REST)
	part(_pan_mesh(), Vector3.ZERO, _pan)
	_heap = pivot(Vector3.ZERO, _pan)
	_chains(_pan)
	_other = pivot(REST + Vector3(0.48, 0, 0))
	part(_pan_mesh(), Vector3.ZERO, _other)
	_chains(_other)
	cylinder(0.022, 0.035, Vector3(0, 0.03, 0), "#b8924e r0.3 m0.9", _other)
	cylinder(0.015, 0.025, Vector3(0.03, 0.026, 0.03), "#b8924e r0.3 m0.9", _other)
	_pan_handle = handle("", Vector3(0.24, 0.16, 0.24), REST + Vector3(0, 0.05, 0.02), _use_pan)
	_show()


## Puts one scoop in the pan, on the balance or in the player's hands.
func add(player: Player, id: String) -> void:
	var which := LullCellarGin.BOTANICALS.keys().find(id)
	var drawer := _drawers[which] if which < DRAWERS else null
	if drawer != null:
		var slide := create_tween()
		slide.tween_property(drawer, ^"position:z", 0.36, 0.22).set_trans(Tween.TRANS_SINE)
		slide.tween_interval(0.3)
		slide.tween_property(drawer, ^"position:z", 0.2, 0.25).set_trans(Tween.TRANS_SINE)
	sound("jazz_cellar_drawer" if drawer != null else "jazz_cellar_jar", Vector3(0, 1.0, 0.2), -8.0, randf_range(0.95, 1.05))
	var item := Hands.of(player).item
	var into: Array = item.data.botanicals if item != null and item.id == PAN else scoops
	if into.size() >= LullCellarGin.FULL_PAN:
		Captions.say(self, "The pan is full. The still is only so big.")
		return
	into.append(id)
	sound("jazz_cellar_scoop", REST, -7.0, randf_range(0.92, 1.08))
	if item != null and item.id == PAN:
		_refill(item)
	else:
		_show(true)
	if id == "unlabeled" and into.count(id) == 1:
		Captions.say(self, "It is dry, and pale, and smells of a street after rain.")


func _use_pan(player: Player) -> void:
	var item := Hands.of(player).item
	if item != null and item.id == PAN:
		scoops = (item.data.botanicals as Array).duplicate()
		Hands.of(player).discard()
		sound("hotel_clink", REST, -14.0, 0.7)
	elif scoops.is_empty():
		Captions.say(self, "An empty pan, and the balance knows it. Pick something from the drawers and the jars.")
	else:
		take(player)
	_show(true)


## Hands the pan to the player.
func take(player: Player) -> void:
	var item := Held.new(PAN, "", Vector3(0.22, 0.06, 0.22))
	item.data = {"botanicals": scoops.duplicate()}
	item.add_child(_mesh(_pan_mesh()))
	var pile := Node3D.new()
	pile.name = "Heap"
	item.add_child(pile)
	item.pose = Transform3D(Basis.from_euler(Vector3(0.25, 0, 0)), Vector3(0.12, -0.3, -0.5))
	item.verb = "Tip it back"
	item.on_use = func(_by: Player) -> void:
		sound("jazz_cellar_scoop", REST, -7.0, 0.8)
		scoops = []
		Hands.of(player).discard()
		_show(true)
	scoops = []
	sound("hotel_clink", REST, -14.0, 0.7)
	Hands.of(player).take(item)
	_refill(item)


func _refill(item: Held) -> void:
	_pile(item.get_node(^"Heap") as Node3D, item.data.botanicals)
	item.title = "Pan of " + LullCellarGin.listed(LullCellarGin.kinds(item.data.botanicals).slice(0, 3).map(func(id: String) -> String: return LullCellarGin.title(id).to_lower()))
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null:
		Hands.of(player).describe()


func _show(moving := false) -> void:
	_pile(_heap, scoops)
	var out := Hands.has(self, String(PAN)) if is_inside_tree() else false
	_pan.visible = not out
	_pan_handle.prompt = "Hang the pan back" if out else "Look at the pan" if scoops.is_empty() else "Take the pan"
	var tilt := clampf((scoops.size() - 4.0) / 6.0, -1.0, 1.0) * 0.16 if not out else -0.16
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var time := 0.9 if moving else 0.01
	tween.tween_property(_beam, ^"rotation:z", tilt, time)
	tween.tween_property(_pan, ^"position:y", REST.y - sin(tilt) * 0.24, time)
	tween.tween_property(_other, ^"position:y", REST.y + sin(tilt) * 0.24, time)


func capture() -> Variant:
	return scoops


func restore(state: Variant) -> void:
	scoops = (state as Array).filter(func(id: Variant) -> bool: return LullCellarGin.BOTANICALS.has(id))
	_show()


# --- Shapes

## A little hill of what is in the pan, in the order it went in.
static func _pile(on: Node3D, what: Array) -> void:
	for old: Node in on.get_children():
		old.queue_free()
	if what.is_empty():
		return
	var weld := BowlingAssembly.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	for i: int in what.size():
		var paint := String(LullCellarGin.BOTANICALS[what[i]][1])
		var angle := i * 2.4
		var middle := Vector3(cos(angle), 0, sin(angle)) * (0.022 + 0.004 * i) + Vector3(0, 0.014 + i * 0.0016, 0)
		for j: int in 9:
			var at := middle + Vector3(dice.randfn(0, 0.016), absf(dice.randfn(0, 0.006)), dice.randfn(0, 0.016))
			var turn := Vector3(dice.randf_range(-40, 40), dice.randf() * 360.0, dice.randf_range(-40, 40))
			match String(what[i]):
				"orange", "lemon", "cassia":
					weld.box(Vector3(0.026, 0.003, 0.009), at, paint, turn)
				"cucumber":
					weld.cylinder(0.014, 0.003, at, paint, turn, 10)
				"angelica", "lavender":
					weld.box(Vector3(0.016, 0.006, 0.006), at, paint, turn)
				_:
					weld.ball(Vector3.ONE * 0.0095, at, paint, Vector3.ZERO, 6)
	on.add_child(_mesh(weld.build()))


static func _mesh(mesh: Mesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return node


static func _pan_mesh() -> Mesh:
	var weld := BowlingAssembly.new()
	weld.lathe([Vector2(0, 0.004), Vector2(0.05, 0.0), Vector2(0.09, 0.014), Vector2(0.105, 0.036), Vector2(0.109, 0.038), Vector2(0.109, 0.034)], Vector3.ZERO, "#c77a55 r0.3 m0.9", Vector3.ZERO, 24)
	weld.lathe([Vector2(0.105, 0.036), Vector2(0.088, 0.016), Vector2(0.05, 0.004), Vector2(0, 0.006)], Vector3.ZERO, "#d08a64 r0.3 m0.9", Vector3.ZERO, 24)
	return weld.build()


func _chains(on: Node3D) -> void:
	var weld := BowlingAssembly.new()
	for i: int in 3:
		var angle := TAU * i / 3.0 + 0.5
		weld.tube([Vector3(cos(angle) * 0.106, 0.037, sin(angle) * 0.106), Vector3(0, 0.245, 0)], 0.0014, "#b8924e r0.3 m0.9", 4)
	part(weld.build(), Vector3.ZERO, on)


func _jar(id: String, at: Vector3) -> void:
	var weld := BowlingAssembly.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = id.hash()
	var paint := String(LullCellarGin.BOTANICALS[id][1])
	weld.cylinder(0.062, 0.11, at + Vector3(0, 0.062, 0), paint, Vector3.ZERO, 16)
	for i: int in 26:
		var angle := dice.randf() * TAU
		var out := sqrt(dice.randf()) * 0.05
		var spot := at + Vector3(cos(angle) * out, 0.12 + dice.randf() * 0.012, sin(angle) * out)
		weld.box(Vector3(0.028, 0.004, 0.012) if id != "unlabeled" else Vector3(0.012, 0.004, 0.012), spot, paint, Vector3(dice.randf_range(-50, 50), dice.randf() * 360, dice.randf_range(-50, 50)))
	weld.lathe([Vector2(0.05, 0.196), Vector2(0.056, 0.2), Vector2(0.056, 0.222), Vector2(0.03, 0.23), Vector2(0.014, 0.236), Vector2(0.018, 0.252), Vector2(0, 0.258)], at, "#b8924e r0.35 m0.85", Vector3.ZERO, 18)
	if id != "unlabeled":
		weld.box(Vector3(0.1, 0.042, 0.002), at + Vector3(0, 0.075, 0.0725), "#e6dabd r0.85")
		_say(LullCellarGin.title(id).to_upper(), 0.0165, at + Vector3(0, 0.075, 0.0745), self, 0.09)
	else:
		weld.box(Vector3(0.06, 0.03, 0.0012), at + Vector3(0.003, 0.075, 0.0722), "#b9ad92 r0.95", Vector3(0, 0, 3)) # Where a label was.
	part(weld.build(), Vector3.ZERO)
	part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.066, 0), Vector2(0.07, 0.006), Vector2(0.07, 0.17), Vector2(0.054, 0.19), Vector2(0.052, 0.2)]), Blocks.material("#c8dcd8 r0.05 a0.22"), 18), at)


func _say(text: String, height: float, at: Vector3, on: Node3D, room: float) -> void:
	var wide := Lettering.font("typed").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * height / 64.0
	RomeStreet.paint(words(text, height * minf(1.0, room / wide), at, Color("2a2520"), "typed", on)).visibility_range_end = 7.0
