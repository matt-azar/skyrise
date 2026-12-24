class_name LullKitchenPlate
extends Held
## One of the club's plates, with whatever has been put on it. All of it is in `data`:
## "foods" (see LullKitchenFood), "butter", "syrup" (0 to 1), "pepper", "dirty", and
## "had", which lists what was eaten off it.

const SLOTS: Dictionary[String, Array] = {
	"waffle": [Vector3(-0.022, 0.009, -0.004), Vector3(-0.012, 0.026, 0.004)],
	"chicken": [Vector3(-0.004, 0.026, 0.026), Vector3(-0.03, 0.03, -0.03), Vector3(0.026, 0.034, -0.014)],
	"grits": [Vector3(0.068, 0.012, 0.034)],
	"eggs": [Vector3(0.05, 0.0085, -0.045), Vector3(-0.045, 0.0095, 0.05), Vector3(-0.05, 0.0105, -0.045)],
	"hash": [Vector3(-0.052, 0.01, 0.052)],
	"biscuit": [Vector3(0.082, 0.012, -0.034), Vector3(0.03, 0.012, 0.085)],
	"pie": [Vector3(0.0, 0.009, 0.0)],
	"tomato": [Vector3(0.07, 0.012, 0.0), Vector3(0.0, 0.012, 0.075)],
}

var _drawn: Node3D


func _init(from: Dictionary = {}) -> void:
	super(&"lull_plate", "Warm plate", Vector3(0.26, 0.06, 0.26))
	data = from if not from.is_empty() else {"foods": []}
	pose = Transform3D(Basis(Vector3.RIGHT, 0.42), Vector3(0.09, -0.3, -0.5))
	on_use = bite
	redraw()


func foods() -> Array:
	return data.get_or_add("foods", []) as Array


func count(id: String) -> int:
	return foods().filter(func(food: Dictionary) -> bool: return food.id == id).size()


func is_dirty() -> bool:
	return bool(data.get("dirty", false))


func is_bare() -> bool:
	return foods().is_empty() and not is_dirty()


## Adds something to eat. Returns why not, or "".
func add(food: Dictionary) -> String:
	if is_dirty():
		return "That plate has been used. The sink is under the window."
	var id: String = food.id
	if count(id) >= LullKitchenFood.MOST[id]:
		return "That plate has all the %s it can hold." % LullKitchenFood.NAMES[id].to_lower()
	if (id == "pie") != (count("pie") > 0) and not foods().is_empty():
		return "Pie goes on a plate of its own. House rule."
	foods().append(food)
	redraw()
	return ""


## Dresses it: "butter", "syrup" or "pepper". Returns what to say.
func dress(with: String, warm := 1.0) -> String:
	if foods().is_empty():
		return "Food first."
	if with == "syrup":
		data["syrup"] = minf(float(data.get("syrup", 0.0)) + 0.5, 1.0)
		redraw()
		return "It runs into every square." if warm > 0.6 else "Cold syrup. It leaves the jug when it’s ready."
	if data.get(with, false):
		return "That’s enough butter. There is such a thing." if with == "butter" else "It has been peppered."
	data[with] = true
	redraw()
	return ""


## Eats one thing off the plate.
func bite(player: Player) -> void:
	if foods().is_empty():
		return
	# The best things last: chicken after waffles, pie after everything.
	var food: Dictionary = foods().pop_front()
	Sounds.play(player.camera, LullKitchenFood.noise_of(food), Vector3(0, -0.15, -0.35), -8.0, randf_range(0.94, 1.06))
	var had := data.get_or_add("had", []) as Array
	if food.id not in had:
		Captions.say(player, LullKitchenFood.tasted(food, data))
		had.append(food.id)
	if foods().is_empty():
		data["dirty"] = true
		Facts.announce(&"device_used", "lull_kitchen:ate")
	if "chicken" in had and "waffle" in had:
		Lull.mark(player, "breakfast")
	redraw()
	if Hands.of(player).item == self:
		Hands.of(player).describe()


func wash() -> void:
	data = {"foods": []}
	redraw()


func redraw() -> void:
	title = _title()
	verb = "" if foods().is_empty() else "Eat"
	if _drawn != null:
		_drawn.free()
	_drawn = Node3D.new()
	add_child(_drawn)
	PenthouseLarder.show_mesh(LullKitchenFood.plate_mesh(), Vector3.ZERO, _drawn)
	LullKitchenFood.crest(_drawn, 0.03, Vector3(0, 0.0158, -0.103), -0.27)
	var seen: Dictionary[String, int] = {}
	for food: Dictionary in foods():
		var which := int(seen.get_or_add(food.id, 0))
		seen[food.id] = which + 1
		var slot: Vector3 = SLOTS[food.id][mini(which, SLOTS[food.id].size() - 1)]
		if food.id == "chicken" and count("waffle") == 0:
			slot.y -= 0.018
		elif food.id == "chicken" and count("waffle") == 2:
			slot.y += 0.016
		var turn := Node3D.new()
		turn.position = slot
		turn.rotation.y = 0.4 + which * 2.2
		_drawn.add_child(turn)
		LullKitchenFood.draw(turn, food)
	var top := 0.026 + 0.017 * (count("waffle") - 1) if count("waffle") > 0 else 0.03
	if data.get("butter", false) and not foods().is_empty():
		var pat := PenthouseLarder.show_mesh(PenthouseLarder.cached("lull_pat", func() -> Mesh: return PenthouseLarder.gather([
			[PenthouseLarder.slab(Vector3(0.024, 0.009, 0.022), 0.003, "#f4d970 r0.3"), Vector3.UP * 0.004], [PenthouseLarder.orb(Vector3(0.042, 0.004, 0.036), "#eebc48 r0.1", 12), Vector3.ZERO]])), Vector3(-0.055, top, 0.022), _drawn)
		pat.rotation.y = 0.5
	if float(data.get("syrup", 0.0)) > 0.0:
		_draw_syrup(top)
	if is_dirty():
		LullKitchenFood.lump(_drawn, "smear", [[Vector3.ZERO, Vector3(0.09, 0.0015, 0.05)], [Vector3(0.03, 0, 0.03), Vector3(0.04, 0.0015, 0.05)]], Vector3(-0.01, 0.0085, 0), Color("a8611c"), 0.2)
		for i: int in 5:
			PenthouseLarder.show_mesh(PenthouseLarder.cached("lull_crumb", func() -> Mesh: return PenthouseLarder.orb(Vector3(0.006, 0.004, 0.005), "#b87a34 r0.8", 6)), Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * 0.013 * (i + 1) + Vector3.UP * 0.0095, _drawn)
	Blocks.light_from_probes(_drawn)


func _draw_syrup(top: float) -> void:
	var sheen := Blocks.material("#8a3f0c r0.04 a0.82")
	var poured := float(data.syrup)
	if count("waffle") > 0:
		for i: int in roundi(poured * 6.0): # Over the ridges and down the side.
			var way := Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * 0.024 * sqrt(i)
			PenthouseLarder.show_mesh(PenthouseLarder.cached("lull_syrup", func() -> Mesh: return PenthouseLarder.orb(Vector3(0.034, 0.005, 0.028), "#8a3f0c", 12)), Vector3(-0.02, top - 0.0005, 0) + way, _drawn).material_override = sheen
	var pool := PenthouseLarder.show_mesh(PenthouseLarder.cached("lull_pool", func() -> Mesh: return PenthouseLarder.disc(1.0, 0.0012, "#8a3f0c")), Vector3(-0.012, 0.0088, 0.006), _drawn)
	pool.scale = Vector3(0.055 + 0.028 * poured, 1, 0.05 + 0.028 * poured)
	pool.material_override = sheen


func _title() -> String:
	if foods().is_empty():
		return "Used plate" if is_dirty() else "Warm plate"
	var waffles := count("waffle")
	if waffles > 0 and count("chicken") > 0:
		return "Chicken and waffles"
	var parts := PackedStringArray()
	for id: String in LullKitchenFood.NAMES:
		var many := count(id)
		if many > 0:
			var words := LullKitchenFood.NAMES[id]
			if many > 1 and id != "chicken":
				words += "es" if id == "tomato" else "s"
			parts.append(words if parts.is_empty() else words.to_lower())
	if parts.size() < 2:
		return parts[0]
	return ", ".join(parts.slice(0, -1)) + " and " + parts[-1]
