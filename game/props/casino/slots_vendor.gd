class_name CasinoSlotsVendor
extends Prop
## A penny machine that takes a chip: gumballs, or one of six prizes in a capsule.
## The stand and its case are boxes in tools/floors/casino_slots.py.

const FLAVORS: Array[Array] = [
	["Cherry", "#d02f3a"], ["Lemon", "#f2cf3a"], ["Mint", "#6fd0a0"], ["Grape", "#7a3a8a"], ["Orange", "#ec7f28"], ["Blue", "#2f7fc4"], ["Licorice", "#1c171c"]]
const TRINKETS: Array[Array] = [
	["Comet ring", "Look at it", "Adjustable. It fits the moon, or a finger."],
	["Tin sheriff's star", "Polish", "DEPUTY, it says. Of what, it doesn't say."],
	["Pocket mule", "Push", "He won't budge."],
	["Pair of small dice", "Roll", ""],
	["Bubble pipe", "Blow", "One perfect bubble. It outlasts most jackpots."],
	["Tin whistle", "Blow", "Somewhere on this floor, a machine sits up."]]

@export var sells := "gum"

var got: Array[int] = [] # Trinkets that have come out, each once until there are six.

var _crank: Node3D
var _turn := 0.0
var _busy := false
var _waiting: Held # In the tray, if the player's hands were full.
var _outlet: Interactable


func _ready() -> void:
	if sells == "gum":
		_fill_globe()
	_crank = pivot(Vector3(0, 0.93 if sells == "gum" else 0.86, 0.135 if sells == "gum" else 0.215))
	cylinder(0.034, 0.02, Vector3.ZERO, "chrome", _crank).rotation.x = PI / 2.0
	box(Vector3(0.018, 0.088, 0.016), Vector3(0, 0, 0.018), "chrome", _crank)
	var size := Vector3(0.38, 0.7, 0.4) if sells == "gum" else Vector3(0.5, 0.8, 0.1)
	handle("Gumball, one chip" if sells == "gum" else "Prize, one chip", size, Vector3(0, 1.08, 0.0 if sells == "gum" else 0.2), _buy)
	_outlet = handle("Take it", Vector3(0.24, 0.18, 0.2), Vector3(0, 0.79, 0.16) if sells == "gum" else Vector3(0, 0.57, 0.22), func(player: Player) -> void:
		var thing := _waiting
		_wait_with(null)
		Hands.of(player).take(thing))
	_wait_with(null)
	remember()
	set_process(false)


## Leaves something in the tray, or nothing.
func _wait_with(thing: Held) -> void:
	_waiting = thing
	_outlet.enabled = thing != null
	_outlet.collision_layer = Interactable.LAYER if thing != null else 0
	if thing != null:
		_outlet.prompt = "Take the " + thing.title.to_lower()
		add_child(thing)
		thing.position = _outlet.position + Vector3(0, -0.02, 0.02)
		Blocks.light_from_probes(thing)


func _fill_globe() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = 54
	var balls := MultiMeshInstance3D.new()
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.25
	balls.multimesh = MultiMesh.new()
	balls.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	balls.multimesh.use_colors = true
	balls.multimesh.mesh = Shapes.sphere(Vector3.ONE * 0.034, paint, 8)
	var spots: Array[Vector3] = []
	for y: int in 8:
		for x: int in range(-5, 6):
			for z: int in range(-5, 6):
				var at := Vector3(x + (y % 2) * 0.5, y * 0.86, z + (y % 2) * 0.5) * 0.034 - Vector3(0, 0.115, 0)
				# Only the outer ones can be seen.
				if at.length() < 0.145 and (at.length() > 0.105 or y == 7):
					spots.append(at)
	balls.multimesh.instance_count = spots.size()
	for i: int in spots.size():
		balls.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, spots[i] + Vector3(luck.randf(), luck.randf(), luck.randf()) * 0.006))
		balls.multimesh.set_instance_color(i, Color(String(FLAVORS[luck.randi() % FLAVORS.size()][1])))
	balls.position = Vector3(0, 1.21, 0)
	balls.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	balls.visibility_range_end = 16.0
	add_child(balls)


func _buy(player: Player) -> void:
	if _busy:
		return
	if _waiting != null:
		Captions.say(self, "There's something in the tray already.")
		return
	if Casino.chips(self) < 1:
		Casino.stake(self)
	Casino.pay(self, -1)
	_busy = true
	_turn = 0.0
	sound("casino_slots_crank", _crank.position, -5.0)
	set_process(true)
	get_tree().create_timer(0.95, false).timeout.connect(_deliver.bind(player))


func _process(delta: float) -> void:
	_turn += delta
	_crank.rotation.z = -TAU * smoothstep(0.0, 1.0, _turn / 0.8)
	if _turn > 0.8:
		set_process(false)


func _deliver(player: Player) -> void:
	_busy = false
	sound("casino_slots_clink", Vector3(0, 0.75, 0.15), -8.0, 0.7)
	if not is_instance_valid(player):
		return
	var made := _gumball() if sells == "gum" else _trinket(_next_trinket())
	if Hands.of(player).item == null:
		Hands.of(player).take(made)
	else:
		_wait_with(made)


func _gumball() -> Held:
	var flavor: Array = FLAVORS.pick_random()
	var gum := Held.new(&"gumball", "%s gumball" % flavor[0], Vector3.ONE * 0.04)
	gum.verb = "Chew"
	gum.pose = Transform3D(Basis.IDENTITY, Vector3(0.16, -0.2, -0.42))
	part(Shapes.sphere(Vector3.ONE * 0.036, Blocks.material("%s r0.2" % flavor[1]), 14), Vector3(0, 0.018, 0), gum)
	gum.on_use = func(player: Player) -> void:
		Sounds.play(player, "bite", Vector3(0, 1.5, 0), -8.0)
		Captions.say(player, "Blue is not a flavor, but here it is." if flavor[0] == "Blue" else "%s, for about a minute." % flavor[0])
		Hands.of(player).discard()
	return gum


func _next_trinket() -> int:
	var rest: Array[int] = []
	for i: int in TRINKETS.size():
		if i not in got:
			rest.append(i)
	if rest.is_empty():
		return randi() % TRINKETS.size()
	var pick: int = rest.pick_random()
	got.append(pick)
	var left := rest.size() - 1
	Captions.say(self, "%s. %s" % [TRINKETS[pick][0], "That's all six. The machine looks lighter." if left == 0 else "%d of 6." % got.size()], 4.0)
	return pick


func _trinket(which: int) -> Held:
	var thing: Array = TRINKETS[which]
	var made := Held.new(StringName("trinket:%d" % which), thing[0], Vector3(0.06, 0.05, 0.06))
	made.verb = thing[1]
	made.pose = Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.17, -0.2, -0.38))
	match which:
		0:
			var hoop := part(Shapes.tube(_circle(0.012, 16), 0.002, Blocks.material("pent_brass"), 6), Vector3(0, 0.014, 0), made)
			hoop.rotation.x = PI / 2.0
			_flat_star(0.013, 8, 0.45, "#f0b83c r0.3 m0.5", Vector3(0, 0.03, 0.002), made)
		1:
			_flat_star(0.032, 5, 0.5, "chrome", Vector3(0, 0.032, 0), made)
		2:
			box(Vector3(0.042, 0.022, 0.018), Vector3(0, 0.03, 0), "#8a5a34 r0.6", made)
			for at: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				box(Vector3(0.005, 0.02, 0.005), Vector3(at.x * 0.016, 0.01, at.y * 0.006), "#5a3820 r0.6", made)
			box(Vector3(0.012, 0.022, 0.012), Vector3(0.024, 0.045, 0), "#8a5a34 r0.6", made)
			box(Vector3(0.018, 0.012, 0.012), Vector3(0.034, 0.05, 0), "#c9a070 r0.6", made)
			for side: float in [-0.004, 0.004]:
				box(Vector3(0.003, 0.016, 0.003), Vector3(0.022, 0.062, side), "#8a5a34 r0.6", made)
		3:
			for i: int in 2:
				var die := rounded(Vector3.ONE * 0.018, 0.003, Vector3(i * 0.026 - 0.013, 0.009, i * 0.01), "#b3202a r0.2", made)
				die.rotation.y = i * 0.7
				for spot: Vector2 in [Vector2(-0.005, -0.005), Vector2(0.005, 0.005)]:
					cylinder(0.0018, 0.0006, Vector3(i * 0.026 - 0.013 + spot.x, 0.0183, i * 0.01 + spot.y), "#fff6e0 r0.5", made)
		4:
			tube([Vector3(-0.04, 0.03, 0), Vector3(-0.01, 0.016, 0), Vector3(0.02, 0.012, 0)], 0.0035, "#2fa39b r0.4", made)
			lathe([Vector2(0.008, 0), Vector2(0.013, 0.012), Vector2(0.012, 0.028), Vector2(0.009, 0.028), Vector2(0.0001, 0.01)], Vector3(0.026, 0.006, 0), "#2fa39b r0.4", made)
		5:
			tube([Vector3(-0.045, 0.008, 0), Vector3(0.045, 0.008, 0)], 0.007, "chrome", made)
			for i: int in 6:
				cylinder(0.002, 0.0008, Vector3(-0.012 + i * 0.009, 0.0152, 0), "#17130f r0.6", made)
	made.on_use = func(player: Player) -> void:
		if which == 3:
			var a := randi_range(1, 6)
			var b := randi_range(1, 6)
			Sounds.play(player, "clink", Vector3(0, 1.3, -0.4), -12.0, 1.4)
			Captions.say(player, "%d and %d.%s" % [a, b, " Seven." if a + b == 7 else " Snake eyes." if a + b == 2 else ""])
			return
		if which == 5:
			Sounds.play(player, "casino_slots_whistle", Vector3(0, 1.5, -0.3), -6.0, randf_range(0.96, 1.05))
		Captions.say(player, thing[2])
	return made


func _flat_star(radius: float, points: int, waist: float, paint: String, at: Vector3, parent: Node3D) -> void:
	var outline := PackedVector2Array()
	for i: int in points * 2:
		outline.append(Vector2.UP.rotated(PI * i / points) * -radius * (1.0 if i % 2 == 0 else waist))
	part(Shapes.prism(outline, 0.004, Blocks.material(paint)), at, parent)


func _circle(radius: float, sides: int) -> PackedVector3Array:
	var points := PackedVector3Array()
	for i: int in sides + 1:
		var way := Vector2.from_angle(TAU * i / sides) * radius
		points.append(Vector3(way.x, 0, way.y))
	return points


func capture() -> Dictionary:
	return {"got": got}


func restore(state: Dictionary) -> void:
	got.clear()
	for which: float in state.get("got", []):
		if int(which) not in got and int(which) < TRINKETS.size():
			got.append(int(which))
