class_name LullKitchenCupboard
extends Prop
## Anything with doors that has food or china in it: the refrigerator, the icebox, the pie
## safe, the bread box and the dresser. `stock` says which. Doors are "side x y z width
## height", with L and R for the hinge and D for one that drops, split by ";".

@export var stock := "fridge"
@export var doors := ""
## "enamel", "oak", "tin" or "bread".
@export var style := "enamel"
@export var title := "door"
@export var noise := "jazz_kitchen_latch"

var open: Array[bool] = []
## How many are left of what runs out.
var left := 6

var _hinges: Array[Node3D] = []
var _turns: Array[float] = []
var _axes: Array[String] = []
var _handles: Array[Interactable] = []
var _light: OmniLight3D
var _stock: Node3D
var _counted: Array[Node3D] = []
var _ice: Node3D
var _was_near := false


func _ready() -> void:
	remember()
	for entry: String in doors.split(";", false):
		_add_door(entry.strip_edges().split(" ", false))
	if stock == "fridge":
		_light = lamp(Vector3(0, 1.25, 0.2), Color("fff0d8"), 0.8, 1.5)
		_light.hide()
		var hum := loop("loop_freezer", Vector3(0, 1.5, 0), -26.0, 6.0)
		hum.autoplay = true
		hum.play()
	Blocks.light_from_probes(self)
	if stock == "china": # Seen through its glass.
		_fill()
	var clock := Timer.new()
	clock.wait_time = 0.6
	clock.autostart = true
	clock.timeout.connect(_look_about)
	add_child(clock)


func _add_door(about: PackedStringArray) -> void:
	var which := open.size()
	var at := Vector3(about[1].to_float(), about[2].to_float(), about[3].to_float())
	var size := Vector2(about[4].to_float(), about[5].to_float())
	var side := 1.0 if about[0] == "R" else -1.0
	var drops := about[0] == "D"
	var hinge := pivot(at + (Vector3(0, -size.y / 2.0, 0) if drops else Vector3(side * size.x / 2.0, 0, 0)))
	var middle := Vector3(0, size.y / 2.0, 0) if drops else Vector3(-side * size.x / 2.0, 0, 0)
	open.append(false)
	_hinges.append(hinge)
	_axes.append("rotation:x" if drops else "rotation:y")
	_turns.append(1.75 if drops else side * 1.95)
	part(_door_mesh(size, side, drops), middle, hinge)
	if style == "enamel":
		box(Vector3(0.2, 0.04, 0.004), middle + Vector3(0, size.y * 0.36, 0.032), LullKitchenFood.NICKEL, hinge)
		words("FROSTWELL", 0.024, middle + Vector3(0, size.y * 0.36, 0.0345), Color("7a2a1a"), "deco", hinge)
	_handles.append(handle("Open the " + title, Vector3(size.x, size.y, 0.09), middle + Vector3(0, 0, 0.02), func(_player: Player) -> void:
		swing(which, not open[which]), hinge))


func _door_mesh(size: Vector2, side: float, drops: bool) -> Mesh:
	var w := size.x
	var h := size.y
	var parts: Array = []
	match style:
		"enamel":
			parts = [[PenthouseLarder.slab(Vector3(w, h, 0.05), 0.02, "#ece4cf r0.14"), Vector3.ZERO], [PenthouseLarder.slab(Vector3(w - 0.14, h - 0.16, 0.016), 0.008, "#ece4cf r0.14"), Vector3(0, 0, 0.024)],
				[PenthouseLarder.slab(Vector3(0.03, 0.17, 0.03), 0.01, LullKitchenFood.NICKEL), Vector3(-side * (w / 2.0 - 0.05), 0, 0.04)], [PenthouseLarder.slab(Vector3(0.13, 0.026, 0.02), 0.009, LullKitchenFood.NICKEL), Vector3(-side * (w / 2.0 - 0.09), 0.02, 0.062)]]
		"china":
			for high: float in [-0.5, 0.5]:
				parts.append([PenthouseLarder.slab(Vector3(w, 0.05, 0.022), 0.004, "#cfd6b8 r0.5"), Vector3(0, high * (h - 0.05), 0)])
				parts.append([PenthouseLarder.slab(Vector3(0.05, h, 0.022), 0.004, "#cfd6b8 r0.5"), Vector3(high * (w - 0.05), 0, 0)])
			parts.append([Blocks.box_mesh(Vector3(w - 0.08, h - 0.08, 0.004), "#dfeaea r0.04 a0.16"), Vector3.ZERO])
			parts.append([PenthouseLarder.orb(Vector3.ONE * 0.022, LullKitchenFood.NICKEL, 10), Vector3(-side * (w / 2.0 - 0.025), 0, 0.02)])
		"tin": # Punched tin in a painted frame: a star in a ring.
			for high: float in [-0.5, 0.5]:
				parts.append([PenthouseLarder.slab(Vector3(w, 0.055, 0.024), 0.004, "#5f7d66 r0.55"), Vector3(0, high * (h - 0.055), 0)])
				parts.append([PenthouseLarder.slab(Vector3(0.055, h, 0.024), 0.004, "#5f7d66 r0.55"), Vector3(high * (w - 0.055), 0, 0)])
			parts.append([Blocks.box_mesh(Vector3(w - 0.08, h - 0.08, 0.004), "#a9a79c r0.45 m0.7"), Vector3.ZERO])
			for star: int in 3:
				var middle := (star - 1) * (h - 0.11) / 3.0
				for i: int in 40:
					var way := Vector2.from_angle(TAU * i / 40.0 + PI / 2.0) * w * (0.3 if i % 8 == 0 else 0.12 + 0.17 * absf(((i % 8) - 4.0) / 4.0))
					var ring := Vector2.from_angle(TAU * i / 40.0) * w * 0.36
					parts.append([Blocks.box_mesh(Vector3(0.006, 0.006, 0.0055), "#2a2824 r0.9"), Vector3(way.x, middle + way.y, 0)])
					parts.append([Blocks.box_mesh(Vector3(0.005, 0.005, 0.0055), "#2a2824 r0.9"), Vector3(ring.x, middle + ring.y, 0)])
			parts.append([PenthouseLarder.orb(Vector3.ONE * 0.026, "#b8924e r0.32 m0.9", 10), Vector3(-side * (w / 2.0 - 0.028), 0, 0.022)])
		"bread":
			parts = [[PenthouseLarder.slab(Vector3(w, h, 0.012), 0.005, "#ece4cf r0.2"), Vector3.ZERO], [Blocks.box_mesh(Vector3(w - 0.01, 0.014, 0.0125), "#d9694f r0.3"), Vector3(0, -h * 0.3, 0)],
				[PenthouseLarder.orb(Vector3.ONE * 0.026, "#d9694f r0.35", 10), Vector3(0, h * 0.34, 0.016)]]
		_:
			parts = [[PenthouseLarder.slab(Vector3(w, h, 0.034), 0.008, "#9a6432 r0.4"), Vector3.ZERO], [PenthouseLarder.slab(Vector3(w - 0.13, h - 0.13, 0.012), 0.005, "#84532a r0.42"), Vector3(0, 0, 0.016)],
				[PenthouseLarder.slab(Vector3(0.035, 0.1, 0.02), 0.006, "#b8924e r0.3 m0.9"), Vector3(-side * (w / 2.0 - 0.035), 0, 0.022)], [PenthouseLarder.slab(Vector3(0.09, 0.018, 0.016), 0.006, "#b8924e r0.3 m0.9"), Vector3(-side * (w / 2.0 - 0.07), 0.01, 0.036)],
				[PenthouseLarder.slab(Vector3(0.07, 0.022, 0.01), 0.004, "#b8924e r0.3 m0.9"), Vector3(side * (w / 2.0 - 0.05), h * 0.34, 0.018)], [PenthouseLarder.slab(Vector3(0.07, 0.022, 0.01), 0.004, "#b8924e r0.3 m0.9"), Vector3(side * (w / 2.0 - 0.05), -h * 0.34, 0.018)]]
	if drops and style != "bread":
		parts.append([PenthouseLarder.slab(Vector3(0.1, 0.016, 0.02), 0.006, "#b8924e r0.3 m0.9"), Vector3(0, h * 0.4, 0.02)])
	return PenthouseLarder.gather(parts)


func swing(which: int, now: bool, instant := false) -> void:
	open[which] = now
	_handles[which].prompt = ("Close the " if now else "Open the ") + title
	if now:
		_fill()
	var turn := _turns[which] if now else 0.0
	if _light != null:
		_light.visible = now
	if instant:
		_hinges[which].set_indexed(NodePath(_axes[which]), turn)
		return
	sound(noise if now or stock in ["fridge", "icebox"] else "cupboard_close", _hinges[which].position, -9.0, 1.0 if now else 0.9)
	create_tween().tween_property(_hinges[which], _axes[which], turn, 0.5).set_trans(Tween.TRANS_SINE)


func _fill() -> void:
	if _stock == null:
		_stock = pivot(Vector3.ZERO)
		call("_stock_" + stock)
		Blocks.light_from_probes(_stock)


func _look_about() -> void:
	var near := HotelFood.is_near(self, 7.0)
	if _was_near and not near and _stock != null and stock != "china" and open.all(func(is_open: bool) -> bool: return not is_open):
		_stock.queue_free() # Filled again by whoever fills it.
		_stock = null
		_counted.clear()
		left = 6
	_was_near = near


func capture() -> Variant:
	return {"open": open.duplicate(), "left": left}


func restore(state: Variant) -> void:
	left = int((state as Dictionary).get("left", 6))
	var was: Array = (state as Dictionary).get("open", [])
	for i: int in mini(was.size(), open.size()):
		swing(i, bool(was[i]), true)
	_count()


# --- What is inside


func _shown(key: String, maker: Callable, at: Vector3) -> MeshInstance3D:
	return PenthouseLarder.show_mesh(PenthouseLarder.cached("lull_" + key, maker), at, _stock)


func _look(prompt: String, size: Vector3, at: Vector3, line: String, tap := "jazz_kitchen_plate") -> void:
	handle(prompt, size, at, func(_player: Player) -> void:
		sound(tap, at, -14.0)
		Captions.say(self, line), _stock)


func _take(prompt: String, size: Vector3, at: Vector3, maker: Callable, tap := "jazz_kitchen_plate") -> void:
	handle(prompt, size, at, func(player: Player) -> void:
		sound(tap, at, -14.0)
		Hands.of(player).take(maker.call() as Held), _stock)


## A note on a string, or stuck to a dish.
func _tag(text: String, at: Vector3, wide := 0.1) -> void:
	box(Vector3(wide, 0.04, 0.001), at, "#efe6cc r0.9", _stock)
	words(text, 0.017, at + Vector3(0, 0, 0.0012), Color("25356b"), "hand", _stock)


func _count() -> void:
	for i: int in _counted.size():
		_counted[i].visible = i < left


func _stock_fridge() -> void:
	_shown("basket", LullKitchenTable.basket_mesh, Vector3(-0.1, 0.635, 0.03))
	_take("Take the eggs, milk and butter", Vector3(0.38, 0.27, 0.22), Vector3(-0.1, 0.77, 0.03), func() -> Held: return LullKitchenTable.basket_held())
	_shown("cold_pitcher", func() -> Mesh: return PenthouseLarder.gather([
		[PenthouseLarder.turned([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.06, 0.03), Vector2(0.056, 0.1), Vector2(0.044, 0.15), Vector2(0.05, 0.19)], "#dfeaea r0.04 a0.24", 24), Vector3.ZERO],
		[PenthouseLarder.turned([Vector2(0, 0.004), Vector2(0.048, 0.004), Vector2(0.057, 0.03), Vector2(0.053, 0.1), Vector2(0.048, 0.125), Vector2(0, 0.125)], "#8a4a18 r0.06 a0.85", 24), Vector3.ZERO],
		[PenthouseLarder.bent([Vector3(0.05, 0.17, 0), Vector3(0.095, 0.16, 0), Vector3(0.09, 0.07, 0), Vector3(0.06, 0.05, 0)], 0.006, "#dfeaea r0.04 a0.4", 8), Vector3.ZERO]]), Vector3(0.25, 0.635, 0.05))
	handle("Drink some iced tea", Vector3(0.15, 0.2, 0.13), Vector3(0.26, 0.73, 0.05), func(player: Player) -> void:
		Sounds.play(player.camera, "slurp", Vector3(0, -0.1, -0.3), -10.0)
		Captions.say(self, "Iced tea. Sweet enough to stand a spoon in."), _stock)
	for i: int in 4:
		PenthouseLarder.offer(self, PenthouseLarder.make("egg"), Vector3(-0.315 + i * 0.055, 1.133, 0.05), _stock)
	PenthouseLarder.offer(self, PenthouseLarder.make("cheese"), Vector3(-0.08, 1.133, 0.02), _stock, 0.4)
	PenthouseLarder.offer(self, PenthouseLarder.make("lemon"), Vector3(0.03, 1.133, 0.05), _stock)
	PenthouseLarder.offer(self, PenthouseLarder.make("lemon"), Vector3(0.09, 1.133, -0.04), _stock, 1.0)
	_shown("crock", _crock, Vector3(0.24, 1.133, 0.0))
	_tag("Cole slaw. BAND.", Vector3(0.24, 1.183, 0.088))
	_look("Lift the lid", Vector3(0.17, 0.15, 0.17), Vector3(0.24, 1.198, 0.0), "Cole slaw. A fork has been here before you.")
	_shown("peaches", func() -> Mesh:
		var parts: Array = [[PenthouseLarder.turned([Vector2(0, 0), Vector2(0.1, 0), Vector2(0.14, 0.055), Vector2(0.137, 0.055), Vector2(0.095, 0.008), Vector2(0, 0.006)], "#dfeaea r0.05 a0.35", 24), Vector3.ZERO]]
		for i: int in 9:
			parts.append([PenthouseLarder.orb(Vector3(0.068, 0.06, 0.066), "#e8a050 r0.6" if i % 3 else "#d9694f r0.6", 12), Vector3(cos(i * 2.4) * 0.03 * sqrt(i), 0.04 + 0.034 * float(i < 4), sin(i * 2.4) * 0.03 * sqrt(i))])
		return PenthouseLarder.gather(parts), Vector3(-0.2, 0.29, 0.0))
	handle("Eat a peach", Vector3(0.28, 0.13, 0.26), Vector3(-0.2, 0.35, 0.0), func(player: Player) -> void:
		Sounds.play(player.camera, "bite", Vector3(0, -0.1, -0.3), -8.0, 0.9)
		Captions.say(self, "Cold, and ripe to the stone. In October."), _stock)
	_shown("dish", _covered_dish, Vector3(0.18, 0.29, 0.02))
	_tag("Teddy: NO", Vector3(0.18, 0.335, 0.124))
	_look("Lift the lid", Vector3(0.28, 0.14, 0.2), Vector3(0.18, 0.36, 0.02), "Potato salad. One spoonful is gone, very neatly.")
	box(Vector3(0.3, 0.02, 0.05), Vector3(0, 1.36, 0.16), "#fff2dc r0.4 g1.4", _stock)


static func _crock() -> Mesh:
	return PenthouseLarder.gather([[PenthouseLarder.turned([Vector2(0, 0), Vector2(0.07, 0), Vector2(0.078, 0.02), Vector2(0.078, 0.085), Vector2(0.072, 0.1), Vector2(0.076, 0.104), Vector2(0.07, 0.114), Vector2(0.02, 0.122), Vector2(0.012, 0.126), Vector2(0.018, 0.14), Vector2(0, 0.146)], "#c9b48c r0.3", 26), Vector3.ZERO], [PenthouseLarder.turned([Vector2(0.0775, 0.07), Vector2(0.0792, 0.073), Vector2(0.0775, 0.08)], "#1c2a5a r0.3", 26), Vector3.ZERO]])


static func _covered_dish() -> Mesh:
	return PenthouseLarder.gather([[PenthouseLarder.slab(Vector3(0.27, 0.08, 0.2), 0.014, "#8fb3a4 r0.18"), Vector3(0, 0.04, 0)], [PenthouseLarder.slab(Vector3(0.28, 0.022, 0.21), 0.008, "#8fb3a4 r0.18"), Vector3(0, 0.09, 0)], [PenthouseLarder.slab(Vector3(0.09, 0.016, 0.03), 0.007, "#8fb3a4 r0.18"), Vector3(0, 0.108, 0)]])


func _stock_icebox() -> void:
	_ice = pivot(Vector3(-0.23, 0.77, 0.0), _stock)
	PenthouseLarder.show_mesh(PenthouseLarder.cached("lull_ice", func() -> Mesh: return PenthouseLarder.gather([[PenthouseLarder.slab(Vector3(0.32, 0.27, 0.26), 0.03, "#cfe6ea r0.04 a0.62"), Vector3(0, 0.137, 0)], [PenthouseLarder.slab(Vector3(0.2, 0.17, 0.14), 0.05, "#eaf6f8 r0.1 a0.5"), Vector3(0.01, 0.13, 0)]])), Vector3.ZERO, _ice)
	_shown("ice_pick", func() -> Mesh: return PenthouseLarder.gather([[PenthouseLarder.disc(0.0035, 0.1, LullKitchenFood.NICKEL), Vector3(0, 0.05, 0)], [PenthouseLarder.turned([Vector2(0, 0.1), Vector2(0.011, 0.103), Vector2(0.013, 0.15), Vector2(0.009, 0.185), Vector2(0, 0.19)], "#d9694f r0.45", 12), Vector3.ZERO]]), Vector3(-0.16, 1.02, 0.06)).rotation = Vector3(0.3, 0, -0.25)
	handle("Chip some ice", Vector3(0.34, 0.36, 0.28), Vector3(-0.23, 0.94, 0.0), func(player: Player) -> void:
		sound("jazz_kitchen_ice", Vector3(-0.23, 0.95, 0.1), -6.0, randf_range(0.93, 1.08))
		_ice.scale *= Vector3(0.985, 0.98, 0.985)
		var held := Hands.of(player).item
		if held != null and held.data.has("holds") and float(held.data.level) < 0.05:
			PenthouseLarder.pour(held, "water")
			held.title = "Cup of ice water"
			Hands.of(player).describe()
			Captions.say(self, "Ice water. It rings against the cup.")
		else:
			Captions.say(self, ["Twenty-five pounds, delivered by Fenwick & Daughters.", "A chip for you. Cold, and gone.", "Mrs. Tibbs keeps the icebox for the chicken. She doesn’t trust the motor."][randi() % 3]), _stock)
	_shown("chicken_crock", func() -> Mesh:
		var parts: Array = [[PenthouseLarder.turned([Vector2(0, 0), Vector2(0.12, 0), Vector2(0.135, 0.02), Vector2(0.14, 0.12), Vector2(0.145, 0.13), Vector2(0.13, 0.13), Vector2(0.125, 0.09), Vector2(0, 0.09)], "#c9b48c r0.3", 28), Vector3.ZERO],
			[PenthouseLarder.turned([Vector2(0, 0.1), Vector2(0.128, 0.1)], "#f8f2e0 r0.2", 24), Vector3.ZERO], [PenthouseLarder.turned([Vector2(0.1385, 0.06), Vector2(0.1405, 0.065), Vector2(0.1395, 0.075)], "#1c2a5a r0.3", 28), Vector3.ZERO]]
		return PenthouseLarder.gather(parts), Vector3(0.22, 0.77, 0.02))
	for i: int in 4:
		LullKitchenFood.chicken(_stock, "dark" if i < 2 else "white", 0.0, 0.0, Vector3(0.17 + 0.095 * (i / 2), 0.858, -0.025 + 0.08 * (i % 2))).rotation.y = i * 1.3
	_take("Take dark meat", Vector3(0.12, 0.14, 0.22), Vector3(0.16, 0.86, 0.02), func() -> Held: return LullKitchenTable.raw_held("dark"), "moby_town_splat")
	_take("Take white meat", Vector3(0.12, 0.14, 0.22), Vector3(0.285, 0.86, 0.02), func() -> Held: return LullKitchenTable.raw_held("white"), "moby_town_splat")
	for i: int in 5:
		_shown("ginger_beer", func() -> Mesh: return PenthouseLarder.gather([
			[PenthouseLarder.turned([Vector2(0, 0), Vector2(0.031, 0), Vector2(0.033, 0.005), Vector2(0.033, 0.11), Vector2(0.014, 0.165), Vector2(0.014, 0.205), Vector2(0, 0.207)], "#3a5a34 r0.06 a0.88", 16), Vector3.ZERO], [PenthouseLarder.turned([Vector2(0.0335, 0.03), Vector2(0.034, 0.032), Vector2(0.034, 0.088), Vector2(0.0335, 0.09)], "#efe2c0 r0.7", 16), Vector3.ZERO], [PenthouseLarder.disc(0.0155, 0.009, "#d9694f r0.4 m0.4"), Vector3(0, 0.207, 0)]]), Vector3(-0.32 + i * 0.09, 0.2, 0.02 - 0.05 * (i % 2)))
	handle("Open a ginger beer", Vector3(0.44, 0.23, 0.2), Vector3(-0.14, 0.31, 0.0), func(player: Player) -> void:
		sound("penthouse_kitchen_pop", Vector3(-0.1, 0.4, 0.1), -14.0, 1.4)
		Sounds.play(player.camera, "slurp", Vector3(0, -0.1, -0.3), -12.0)
		Captions.say(self, "It bites back. Sal sends them down when he’s sorry."), _stock)
	_shown("lard", func() -> Mesh: return PenthouseLarder.gather([[PenthouseLarder.turned([Vector2(0, 0), Vector2(0.08, 0), Vector2(0.08, 0.15), Vector2(0.084, 0.152), Vector2(0.084, 0.17), Vector2(0, 0.172)], "#c23a28 r0.35 m0.2", 24), Vector3.ZERO], [PenthouseLarder.turned([Vector2(0.0805, 0.045), Vector2(0.081, 0.047), Vector2(0.081, 0.11), Vector2(0.0805, 0.112)], "#f0e4c4 r0.5", 24), Vector3.ZERO]]), Vector3(0.26, 0.2, 0.0))
	words("PURE LARD", 0.017, Vector3(0.26, 0.28, 0.083), Color("7a1c14"), "deco", _stock)
	_look("Look in the can", Vector3(0.18, 0.2, 0.18), Vector3(0.26, 0.3, 0.0), "Lard, very clean. The skillet is full already.")


func _stock_pie() -> void:
	for shelf: int in 3:
		var y: float = [0.35, 0.73, 1.11][shelf]
		if shelf == 1:
			_shown("pie_dish", _pie_dish, Vector3(0, y, 0.0))
			for i: int in 6:
				var slice := pivot(Vector3(0, y + 0.007, 0), _stock)
				slice.rotation.y = PI / 3.0 * i + PI / 2.0
				LullKitchenFood.pie(slice, Vector3(0.062, 0, 0)).scale = Vector3(1.06, 1, 1.0)
				_counted.append(slice)
			handle("Take a slice of sweet potato pie", Vector3(0.3, 0.14, 0.3), Vector3(0, y + 0.07, 0), func(player: Player) -> void:
				if left <= 0:
					Captions.say(self, "Crumbs, and a clean fork.")
					return
				if LullKitchenFood.serve(player, {"id": "pie", "done": 1.0}):
					left -= 1
					sound("jazz_kitchen_fork", Vector3(0, y, 0.1), -10.0)
					_count(), _stock)
		else:
			_shown("whole_pie%d" % shelf, _whole_pie.bind("#7c2030 r0.3" if shelf == 0 else "#c88a30 r0.5"), Vector3(0, y, 0.0))
			_look("Look at the pie", Vector3(0.3, 0.14, 0.3), Vector3(0, y + 0.07, 0), "Cherry, for Sunday. It has been counted." if shelf == 0 else "Apple. The crust has a quarter note cut in it.", "jazz_kitchen_fork")
	_count()


static func _pie_dish() -> Mesh:
	return PenthouseLarder.turned([Vector2(0, 0), Vector2(0.1, 0), Vector2(0.132, 0.034), Vector2(0.137, 0.036), Vector2(0.129, 0.036), Vector2(0.098, 0.005), Vector2(0, 0.005)], "#b9bab4 r0.35 m0.85", 30)


static func _whole_pie(filling: String) -> Mesh:
	var parts: Array = [[_pie_dish(), Vector3.ZERO], [PenthouseLarder.disc(0.122, 0.03, filling), Vector3(0, 0.02, 0)]]
	for i: int in 5: # A lattice.
		var off := (i - 2) * 0.045
		var long := 2.0 * sqrt(0.122 * 0.122 - off * off)
		parts.append([PenthouseLarder.slab(Vector3(long, 0.006, 0.017), 0.003, "#c8924c r0.75"), Vector3(0, 0.038, off)])
		parts.append([PenthouseLarder.slab(Vector3(0.017, 0.006, long), 0.003, "#c8924c r0.75"), Vector3(off, 0.0415, 0)])
	for i: int in 26:
		parts.append([PenthouseLarder.orb(Vector3(0.026, 0.017, 0.02), "#c8924c r0.75", 7), Transform3D(Basis(Vector3.UP, -TAU * i / 26.0), Vector3(cos(TAU * i / 26.0), 0, sin(TAU * i / 26.0)) * 0.126 + Vector3.UP * 0.038)])
	return PenthouseLarder.gather(parts)


func _stock_bread() -> void:
	_shown("loaf", func() -> Mesh:
		var outline: Array[Vector2] = [Vector2(-0.05, 0), Vector2(0.05, 0), Vector2(0.053, 0.055), Vector2(0.06, 0.07), Vector2(0.052, 0.092), Vector2(0.028, 0.105), Vector2(0, 0.109), Vector2(-0.028, 0.105), Vector2(-0.052, 0.092), Vector2(-0.06, 0.07), Vector2(-0.053, 0.055)]
		var inner := PackedVector2Array()
		for point: Vector2 in outline:
			inner.append(Vector2(point.x * 0.93, 0.05 + (point.y - 0.05) * 0.93))
		return PenthouseLarder.gather([[Shapes.prism(PackedVector2Array(outline), 0.2, Blocks.material("#a8692c r0.75")), PenthouseLarder.tilted(Vector3(0, PI / 2.0, 0), Vector3.ZERO)], [Shapes.prism(inner, 0.2015, Blocks.material("#f0e0b8 r0.9")), PenthouseLarder.tilted(Vector3(0, PI / 2.0, 0), Vector3.ZERO)]]), Vector3(-0.04, 0.03, 0.0))
	_take("Take a slice of bread", Vector3(0.26, 0.15, 0.16), Vector3(-0.04, 0.09, 0.0), func() -> Held: return PenthouseLarder.make("bread"), "penthouse_kitchen_cut")


func _stock_china() -> void:
	for i: int in 4: # Stacks along the shelves.
		_shown("plate_stack", func() -> Mesh:
			var parts: Array = []
			for k: int in 7:
				parts.append([PenthouseLarder.turned([Vector2(0, 0), Vector2(0.075, 0), Vector2(0.132, 0.018), Vector2(0.134, 0.021), Vector2(0.08, 0.008), Vector2(0, 0.008)], LullKitchenFood.CHINA, 22), Vector3(0, k * 0.0115, 0)])
				parts.append([PenthouseLarder.turned([Vector2(0.131, 0.0177), Vector2(0.1345, 0.0195), Vector2(0.131, 0.0213)], "#1c2a5a r0.2", 22), Vector3(0, k * 0.0115, 0)])
			return PenthouseLarder.gather(parts), Vector3(-0.2 + 0.4 * (i % 2), [0.98, 1.3][i / 2], 0.0))
	_take("Take a plate", Vector3(0.7, 0.2, 0.28), Vector3(0, 1.07, 0), func() -> Held: return LullKitchenPlate.new())
	_take("Take a plate", Vector3(0.7, 0.2, 0.28), Vector3(0, 1.4, 0), func() -> Held: return LullKitchenPlate.new())
	for i: int in 5:
		PenthouseLarder.offer(self, PenthouseLarder.make("cup"), Vector3(-0.3 + i * 0.145, 1.62, 0.0), _stock, 0.4)
