class_name RestCartsSweets
extends RestCartsTrolley
## The dessert trolley. Three glass domes tip back on their hinges, over a chocolate cake, a
## plate of éclairs and a tart. In front is a floating island. One slice of the cake is
## always missing, whatever is done about it.

const LONG := 1.4
const DEEP := 0.64
const CAKE := Vector3(-0.45, TOP + 0.074, -0.04)
const TART := Vector3(0.45, TOP + 0.074, -0.04)
const ECLAIRS := Vector3(0, TOP + 0.154, -0.13)
const ISLAND := Vector3(0, TOP, 0.17)
const SLICES := 9
const MOST_ECLAIRS := 6
const TILT := -1.0

## Slices taken from the cake, by number. Number `missing` was gone already.
@export var look := false
var taken: Array[int] = []
var missing := 2
var eclairs := MOST_ECLAIRS
var tart_left := 6
var spoonfuls := 0
var domes: Array[bool] = [false, false, false]

var _lids: Array[Node3D] = []
var _lid_handles: Array[Interactable] = []
var _closed: Array[Vector3] = []
var _cake: Node3D
var _cake_handle: Interactable
var _eclairs: Array[Node3D] = []
var _eclair_handle: Interactable
var _tart: MeshInstance3D
var _tart_handle: Interactable
var _island: Node3D
var _custard: MeshInstance3D
var _filling := false


func _ready() -> void:
	remember()
	_set_up(LONG, DEEP)
	paper("restaurant_carts/sweets", Vector3(-0.25, 0.545, DEEP / 2.0 + 0.012))
	_cake = pivot(CAKE)
	_cake_handle = handle("Take a slice of cake", Vector3(0.28, 0.13, 0.28), CAKE + Vector3(0, 0.06, 0), _take_cake)
	await FloorManager.breathe(self)
	for i: int in MOST_ECLAIRS:
		var one := pivot(ECLAIRS + Vector3((i % 2 - 0.5) * 0.034 + (i / 2 - 1) * 0.07, 0.002, 0.0 if i % 2 == 0 else 0.006))
		one.rotation.y = PI / 2.0 + 0.1 * (i % 3 - 1)
		part(RestCartsKit.cached("eclair", _eclair_mesh), Vector3.ZERO, one)
		_eclairs.append(one)
	_eclair_handle = handle("Take an éclair", Vector3(0.25, 0.09, 0.2), ECLAIRS + Vector3(0, 0.035, 0), _take_eclair)
	await FloorManager.breathe(self)
	_tart = part(null, TART + Vector3(0, 0.002, 0))
	_tart.visibility_range_end = 0.0
	_tart_handle = handle("Take some tart", Vector3(0.28, 0.09, 0.28), TART + Vector3(0, 0.035, 0), _take_tart)
	_add_dome(CAKE, 0.158, 0.17)
	_add_dome(ECLAIRS, 0.138, 0.12)
	_add_dome(TART, 0.158, 0.12)
	await FloorManager.breathe(self)
	_add_island()
	Blocks.light_from_probes(self)
	domes = [look, look, look]
	_refresh()


# --- Building


func _add_dome(at: Vector3, wide: float, tall: float) -> void:
	var i := _lids.size()
	var hinge := pivot(at + Vector3(0, 0.006, -wide))
	var outline: Array[Vector2] = [Vector2(wide, 0), Vector2(wide, tall * 0.4)]
	for j: int in range(1, 7):
		var angle := PI / 2.0 * j / 6.0
		outline.append(Vector2(cos(angle) * wide, tall * 0.4 + sin(angle) * tall * 0.6))
	var glass := part(RestCartsKit.turned(outline, Blocks.material(RestCartsKit.FROST), 36), Vector3(0, 0, wide), hinge)
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.visibility_range_end = 0.0
	var gilt := Blocks.material(RestCartsKit.GILT)
	part(RestCartsKit.gather([
		[RestCartsKit.turned([Vector2(0, 0), Vector2(0.014, 0.001), Vector2(0.007, 0.01), Vector2(0.013, 0.02), Vector2(0.01, 0.03), Vector2(0, 0.034)], gilt, 14), Vector3(0, tall, wide)],
		[RestCartsKit.turned([Vector2(wide - 0.003, -0.002), Vector2(wide + 0.003, 0), Vector2(wide + 0.0025, 0.006), Vector2(wide - 0.003, 0.007)], gilt, 36), Vector3(0, 0, wide)],
		[Shapes.tube(PackedVector3Array([Vector3(-0.025, 0, -0.002), Vector3(0.025, 0, -0.002)]), 0.005, gilt, 8), Vector3.ZERO]]), Vector3.ZERO, hinge).visibility_range_end = 0.0
	_lids.append(hinge)
	_closed.append(Vector3(wide * 2.0, tall + 0.04, wide * 2.0))
	_lid_handles.append(handle("Lift the glass", Vector3(wide * 2.0, tall + 0.04, wide * 2.0), Vector3(0, tall / 2.0 + 0.01, wide), func(_player: Player) -> void: lift(i, not domes[i]), hinge))


static func _eclair_mesh() -> Mesh:
	return RestCartsKit.gather([
		[RestCartsKit.orb(Vector3(0.125, 0.036, 0.034), RestCartsKit.food("pastry"), 16), Vector3(0, 0.017, 0)],
		[RestCartsKit.orb(Vector3(0.112, 0.017, 0.029), RestCartsKit.food("icing"), 16), Vector3(0, 0.0295, 0)],
		[Blocks.box_mesh(Vector3(0.007, 0.0012, 0.005), RestCartsKit.GILT), RestCartsKit.set_at(Vector3(0.012, 0.0385, 0.002), Vector3(4, 30, 3))]])


static func _cake_slice() -> Mesh:
	return RestCartsKit.cached("cake slice", func() -> Mesh:
		var half := 180.0 / SLICES - 0.35
		var parts: Array = [[RestCartsKit.cut(PackedVector2Array([Vector2(0, 0), Vector2(0.121, 0), Vector2(0.125, 0.006), Vector2(0.125, 0.074), Vector2(0.12, 0.08), Vector2(0, 0.08)]), -half, half, RestCartsKit.food("icing"), RestCartsKit.food("sponge")), Vector3.ZERO]]
		parts.append([RestCartsKit.turned([Vector2(0, 0), Vector2(0.013, 0), Vector2(0.01, 0.007), Vector2(0.006, 0.012), Vector2(0, 0.017)], RestCartsKit.food("meringue"), 10), Vector3(0, 0.08, 0.1)])
		parts.append([RestCartsKit.orb(Vector3(0.015, 0.014, 0.015), Blocks.material("#8c1420 r0.12"), 10), Vector3(0, 0.101, 0.1)])
		return RestCartsKit.gather(parts))


## The tart, or a piece of it: a crimped case, custard, and berries in rings.
static func _tart_mesh(from: float, to: float) -> Mesh:
	var crust := RestCartsKit.food("pastry")
	var parts: Array = [
		[RestCartsKit.cut(PackedVector2Array([Vector2(0, 0), Vector2(0.122, 0), Vector2(0.136, 0.026), Vector2(0.131, 0.027), Vector2(0.125, 0.019), Vector2(0, 0.019)]), from, to, crust, crust), Vector3.ZERO],
		[RestCartsKit.cut(PackedVector2Array([Vector2(0, 0.019), Vector2(0.125, 0.019), Vector2(0.123, 0.0225), Vector2(0, 0.024)]), from, to, RestCartsKit.food("custard"), RestCartsKit.food("custard")), Vector3.ZERO]]
	var red := Blocks.material("#a01424 r0.14")
	var dark := Blocks.material("#2c1840 r0.22")
	for ring: int in 5:
		var count: int = [1, 7, 13, 19, 25][ring]
		for i: int in count:
			var angle := 360.0 * i / count + ring * 7.0
			var turn := fposmod(angle - from, 360.0)
			if turn < 3.0 or turn > to - from - 3.0:
				continue
			var far: float = [0.0, 0.026, 0.051, 0.076, 0.102][ring]
			var at := Vector3(sin(deg_to_rad(angle)) * far, 0.029, cos(deg_to_rad(angle)) * far)
			parts.append([RestCartsKit.orb(Vector3(0.02, 0.017, 0.02) if ring % 2 == 0 else Vector3(0.017, 0.015, 0.017), red if ring % 2 == 0 else dark, 7), at])
	return RestCartsKit.gather(parts)


func _add_island() -> void:
	var bowl := pivot(ISLAND)
	part(RestCartsKit.turned([Vector2(0, 0), Vector2(0.04, 0), Vector2(0.043, 0.006), Vector2(0.018, 0.016), Vector2(0.02, 0.026), Vector2(0.075, 0.042), Vector2(0.112, 0.074), Vector2(0.116, 0.076), Vector2(0.109, 0.074), Vector2(0.073, 0.047), Vector2(0, 0.034)], Blocks.material("#dcebe4 r0.05 a0.42"), 36), Vector3.ZERO, bowl)
	_custard = part(Shapes.lathe(PackedVector2Array([Vector2(0.02, 0.036), Vector2(0.074, 0.049), Vector2(0.094, 0.0625), Vector2(0, 0.063)]), RestCartsKit.food("custard"), 32), Vector3.ZERO, bowl)
	_island = pivot(Vector3(0, 0.063, 0), bowl)
	var caramel := Blocks.material("#c4781e r0.08")
	var parts: Array = [[RestCartsKit.orb(Vector3(0.112, 0.058, 0.096), RestCartsKit.food("meringue"), 22), Vector3(0, 0.013, 0)], [RestCartsKit.orb(Vector3(0.062, 0.05, 0.058), RestCartsKit.food("meringue"), 16), Vector3(0.022, 0.024, -0.012)], [RestCartsKit.orb(Vector3(0.05, 0.042, 0.05), RestCartsKit.food("meringue"), 14), Vector3(-0.028, 0.02, 0.012)]]
	for i: int in 5: # Threads of caramel.
		var turn := Basis(Vector3.UP, i * 0.67)
		parts.append([Shapes.tube(RestCartsKit.bend([turn * Vector3(-0.05, 0.02, 0.01), turn * Vector3(-0.02, 0.049 + i * 0.001, -0.01), turn * Vector3(0.018, 0.05 + i * 0.001, 0.008), turn * Vector3(0.05, 0.018, -0.006)] as Array[Vector3], 5), 0.0011, caramel, 5), Vector3.ZERO])
	for i: int in 9:
		parts.append([Blocks.box_mesh(Vector3(0.011, 0.0012, 0.005), "#e6c48e r0.7"), RestCartsKit.set_at(Vector3(cos(i * 2.4) * 0.026, 0.0455 - 0.0005 * i, sin(i * 2.4) * 0.024), Vector3(i * 17, i * 60, 10))])
	part(RestCartsKit.gather(parts), Vector3.ZERO, _island)
	handle("Taste the floating island", Vector3(0.24, 0.13, 0.2), ISLAND + Vector3(0, 0.07, 0.02), func(_player: Player) -> void: _taste_island())
	var spoon := pivot(ISLAND + Vector3(0.19, 0.006, 0.0))
	part(RestCartsKit.gather([[Shapes.tube(PackedVector3Array([Vector3(0, 0.003, 0.1), Vector3(0, 0.007, 0.02), Vector3(0, 0.003, -0.04)]), 0.0028, Blocks.material(RestCartsKit.SILVER), 7), Vector3.ZERO], [RestCartsKit.orb(Vector3(0.034, 0.007, 0.048), Blocks.material(RestCartsKit.SILVER), 14), Vector3(0, 0.002, -0.06)]]), Vector3.ZERO, spoon)


# --- What it remembers


func _state() -> Dictionary:
	return {"taken": taken.duplicate(), "missing": missing, "eclairs": eclairs, "tart": tart_left, "domes": domes.duplicate()}


func _take_state(saved: Dictionary) -> void:
	taken.clear()
	for one: Variant in saved.get("taken", []):
		taken.append(int(one))
	missing = int(saved.get("missing", 2))
	eclairs = clampi(int(saved.get("eclairs", MOST_ECLAIRS)), 0, MOST_ECLAIRS)
	tart_left = clampi(int(saved.get("tart", 6)), 0, 6)
	var open: Array = saved.get("domes", [])
	for i: int in 3:
		domes[i] = bool(open[i]) if i < open.size() else false
	_refresh()
	if not taken.is_empty() or eclairs < MOST_ECLAIRS or tart_left < 6:
		_fill_up()


# --- Using it


func lift(i: int, now: bool) -> void:
	domes[i] = now
	sound("restaurant_carts_dome", _lids[i].position, -8.0, [0.9, 1.1, 1.0][i] * (1.0 if now else 0.94))
	create_tween().tween_property(_lids[i], "rotation:x", TILT if now else 0.0, 0.6).set_trans(Tween.TRANS_SINE)
	_show_handles()


func _show_handles() -> void:
	for i: int in 3:
		_lid_handles[i].prompt = "Lower the glass" if domes[i] else "Lift the glass"
		# Once it is up, only its knob is to be held, so that it does not hide the cake.
		var glass := _lid_handles[i].get_node(^"Shape") as CollisionShape3D
		(glass.shape as BoxShape3D).size = Vector3(0.12, 0.1, 0.12) if domes[i] else _closed[i]
		_lid_handles[i].position.y = _closed[i].y if domes[i] else _closed[i].y / 2.0 - 0.01
		var under: Interactable = [_cake_handle, _eclair_handle, _tart_handle][i]
		under.collision_layer = Interactable.LAYER if domes[i] else 0
	_eclair_handle.prompt = "Take an éclair" if eclairs > 0 else "A plate that had éclairs"
	_tart_handle.prompt = "Take some tart" if tart_left > 0 else "Crumbs"


func _take_cake(player: Player) -> void:
	var left: Array[int] = []
	for i: int in SLICES:
		if i != missing and not taken.has(i):
			left.append(i)
	if left.is_empty():
		Captions.say(self, "All gone. The first one was gone before you.")
		return
	var next := left[0] # The one beside the gap, as anybody would.
	for i: int in left:
		if (i - missing + SLICES) % SLICES < (next - missing + SLICES) % SLICES:
			next = i
	taken.append(next)
	sound("hotel_silver", CAKE, -10.0)
	_draw_cake()
	Hands.of(player).take(_dessert("cake", "Slice of chocolate cake", _cake_slice(), RestCartsKit.set_at(Vector3(0, 0.0095, -0.055), Vector3.ZERO, Vector3.ONE * 0.95), ["Dark, damp and serious.", "The cherry was hiding a second layer of opinion.", "Finished. The crumbs are yours too."]))
	if taken.size() == 1:
		Captions.say(self, "The second slice. The first was gone when you came.")
	_fill_up()


func _take_eclair(player: Player) -> void:
	if eclairs <= 0:
		Captions.say(self, "Six éclairs were here. The plate remembers.")
		return
	eclairs -= 1
	_refresh()
	sound("hotel_china", ECLAIRS, -14.0, 1.2)
	Hands.of(player).take(_dessert("eclair", "Éclair", RestCartsKit.cached("eclair", _eclair_mesh), RestCartsKit.set_at(Vector3(0, 0.0095, 0.01), Vector3(0, 24, 0)), ["Coffee cream. It was worth the tie.", "The name means lightning. It is about that quick."]))
	_fill_up()


func _take_tart(player: Player) -> void:
	if tart_left <= 0:
		Captions.say(self, "Crumbs, and one very round stain.")
		return
	tart_left -= 1
	_refresh()
	sound("hotel_silver", TART, -12.0, 1.1)
	Hands.of(player).take(_dessert("tart", "Slice of berry tart", RestCartsKit.cached("tart slice", _tart_mesh.bind(-29.0, 29.0)), RestCartsKit.set_at(Vector3(0, 0.0095, -0.06)), ["Sharp, then sweet, then gone.", "The custard is by Bettine. It says so by itself.", "One seed, for later."]))
	_fill_up()


func _taste_island() -> void:
	spoonfuls += 1
	sound("restaurant_carts_plop", ISLAND, -14.0, 1.3)
	Captions.say(self, ["Air, sugar and a little sea.", "It weighs nothing. The spoon came back lighter.", "The island has drifted. It was nearer the other shore.", "Vanilla, and somebody humming, probably in the kitchen."][(spoonfuls - 1) % 4])
	var tween := create_tween() # It dips, bobs and turns.
	tween.tween_method(func(t: float) -> void:
		_island.position = Vector3(0.012 * sin(t * 2.0), 0.063 - 0.012 * sin(t * 9.0) * exp(-t * 1.6), 0.008 * sin(t * 1.4))
		_island.rotation = Vector3(0.09 * sin(t * 7.0) * exp(-t * 1.3), _island.rotation.y + 0.004 * exp(-t), 0.07 * sin(t * 6.0) * exp(-t * 1.3)), 0.0, 3.6, 3.6)


## Something sweet on a plate, eaten in as many bites as it has remarks.
func _dessert(id: String, title: String, mesh: Mesh, at: Transform3D, remarks: Array[String]) -> Held:
	var made := Held.new(StringName("dessert:" + id), title, Vector3(0.24, 0.09, 0.24))
	made.pose = Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(0.12, -0.34, -0.52))
	made.verb = "Taste"
	RestDish._turned(made, [Vector2(0, 0), Vector2(0.06, 0), Vector2(0.074, 0.005), Vector2(0.106, 0.014), Vector2(0.107, 0.017), Vector2(0.072, 0.0095), Vector2(0, 0.008)], RestDish.PLATE)
	RestDish._turned(made, [Vector2(0.093, 0.0128), Vector2(0.102, 0.0166)], RestDish.RIM)
	var food := MeshInstance3D.new()
	food.mesh = mesh
	food.transform = at
	made.add_child(food)
	made.data = {"bites": 0}
	made.on_use = func(player: Player) -> void:
		var bite := int(made.data.bites)
		made.data["bites"] = bite + 1
		Sounds.play(made, "bite", Vector3.ZERO, -8.0)
		Captions.say(made, remarks[mini(bite, remarks.size() - 1)])
		food.scale *= 0.78
		if bite + 1 >= remarks.size():
			food.hide()
			made.on_use = Callable()
			made.verb = ""
			made.id = &"dirty_plate"
			made.title = "Empty plate"
			made.data = {"course": id, "left": 0.0}
			Hands.of(player).describe()
	return made


## Once nobody looks, everything is whole again, except for one slice.
func _fill_up() -> void:
	var restaurant := Personne.of(self)
	if restaurant == null or _filling:
		return
	_filling = true
	await get_tree().create_timer(20.0, false).timeout
	restaurant.when_unseen(self, Vector3(0, TOP + 0.1, 0), func() -> void:
		_filling = false
		restock())


func restock() -> void:
	if not taken.is_empty():
		missing = (missing + 4) % SLICES
	taken.clear()
	eclairs = MOST_ECLAIRS
	tart_left = 6
	_refresh()


# --- What it looks like


func _draw_cake() -> void:
	for old: Node in _cake.get_children():
		old.queue_free()
	for i: int in SLICES:
		if i != missing and not taken.has(i):
			part(_cake_slice(), Vector3.ZERO, _cake).rotation.y = TAU * i / SLICES


func _refresh() -> void:
	_draw_cake()
	for i: int in MOST_ECLAIRS:
		_eclairs[i].visible = i < eclairs
	_tart.visible = tart_left > 0
	if tart_left > 0:
		_tart.mesh = RestCartsKit.cached("tart %d" % tart_left, _tart_mesh.bind(30.0 + 60.0 * (6 - tart_left), 390.0) if tart_left < 6 else _tart_mesh.bind(30.0, 390.0))
	for i: int in 3:
		_lids[i].rotation.x = TILT if domes[i] else 0.0
	_show_handles()
