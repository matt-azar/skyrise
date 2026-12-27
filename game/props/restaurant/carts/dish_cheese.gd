class_name RestCartsDishCheese
## A plate of cheese: the wedges that were chosen, clockwise from the top, with bread and
## something sweet in the middle. `picks` lists the cheeses by id, in order.

const FACTS := "res://data/restaurant/carts_cheese.json"
const DEFAULT: Array[String] = ["brillat", "comte", "brie", "roquefort"]
const ROOM := 0.068 # How long a wedge may be on the plate.

static var _facts: Dictionary = {}


## The cheeses, by id.
static func cheeses() -> Dictionary:
	if _facts.is_empty():
		for one: Dictionary in Building.read_json(FACTS).cheeses:
			_facts[String(one.id)] = one
	return _facts


static func skin(id: String) -> ShaderMaterial:
	return RestCartsKit.food("cheese skin " + id, cheeses()[id].skin)


static func inside(id: String) -> ShaderMaterial:
	return RestCartsKit.food("cheese inside " + id, cheeses()[id].inside)


static func outline(id: String, size := 1.0) -> PackedVector2Array:
	var points := PackedVector2Array()
	for pair: Array in cheeses()[id].outline:
		points.append(Vector2(pair[0], pair[1]) * size)
	return points


static func draw(root: Node3D, data: Dictionary) -> void:
	var picks: Array = data.get("picks", DEFAULT)
	var left := ceili(picks.size() * clampf(float(data.get("left", 1.0)), 0.0, 1.0))
	for i: int in left:
		var node := portion(String(picks[i]))
		node.transform = place(i, maxi(picks.size(), 3))
		root.add_child(node)
	# Quince paste and three walnuts.
	var middle := MeshInstance3D.new()
	middle.mesh = RestCartsKit.cached("quince", func() -> Mesh:
		var parts: Array = [[Blocks.rounded_mesh(Vector3(0.02, 0.011, 0.02), 0.002, "#9a2c1c r0.15"), RestCartsKit.set_at(Vector3(0.0, 0.0175, 0.0), Vector3(0, 25, 0))]]
		for i: int in 3:
			parts.append([RestCartsKit.orb(Vector3(0.013, 0.007, 0.01), Blocks.material("#8a5a32 r0.7"), 9), RestCartsKit.set_at(Vector3(sin(i * 2.1 + 0.6) * 0.021, 0.0145, cos(i * 2.1 + 0.6) * 0.021), Vector3(10, i * 77, 12))])
		return RestCartsKit.gather(parts))
	root.add_child(middle)


## Where the wedge with this number goes, of so many: the first at the top, then clockwise.
static func place(i: int, of: int) -> Transform3D:
	var way := TAU * i / of
	return Transform3D(Basis(Vector3.UP, -way), Vector3(sin(way) * 0.034, 0.0125, -cos(way) * 0.034))


## One portion, with its point at the origin and its rind toward -Z.
static func portion(id: String) -> Node3D:
	var root := Node3D.new()
	var node := MeshInstance3D.new()
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.mesh = RestCartsKit.cached("portion " + id, _portion_mesh.bind(id))
	root.add_child(node)
	return root


static func _portion_mesh(id: String) -> Mesh:
	var facts: Dictionary = cheeses()[id]
	if facts.get("boxed", false): # A spoonful, which settles.
		return RestCartsKit.gather([[RestCartsKit.orb(Vector3(0.046, 0.016, 0.052), inside(id), 18), Vector3(0, 0.005, -0.034)], [RestCartsKit.orb(Vector3(0.03, 0.012, 0.034), skin(id), 14), RestCartsKit.set_at(Vector3(0.003, 0.0095, -0.038), Vector3(0, 30, 6))]])
	var points := outline(id)
	var wide := 0.0
	var tall := 0.0
	for point: Vector2 in points:
		wide = maxf(wide, point.x)
		tall = maxf(tall, point.y)
	var fit := PackedVector2Array() # A slice has the shape of its cheese, but fits the plate.
	for point: Vector2 in points:
		fit.append(Vector2(point.x * ROOM / wide, point.y * minf(1.0, 0.036 / tall)))
	var half := 17.0
	return RestCartsKit.cut(fit, 180.0 - half, 180.0 + half, skin(id), inside(id))


## From 0 to 1: mild to strong, no two alike, at least four, and cut with the right knife.
static func judge(picks: Array, clean: Array) -> float:
	if picks.is_empty():
		return 0.0
	var all := cheeses()
	var rising := 0
	var families: Dictionary = {}
	var kinds: Dictionary = {}
	for i: int in picks.size():
		families[all[picks[i]].family] = true
		kinds[picks[i]] = true
		if i > 0 and int(all[picks[i]].strength) > int(all[picks[i - 1]].strength):
			rising += 1
	var order := float(rising) / maxi(picks.size() - 1, 1)
	var variety := clampf(float(families.size()) / mini(picks.size(), 4), 0.0, 1.0) * float(kinds.size()) / picks.size()
	var neat := float(clean.count(true)) / maxi(clean.size(), 1)
	return clampf(0.42 * order + 0.3 * variety + 0.16 * neat + 0.04 * clampi(picks.size() - 2, 0, 3), 0.0, 1.0)


static func taste(data: Dictionary) -> String:
	var picks: Array = data.get("picks", DEFAULT)
	var gone := clampi(picks.size() - ceili(picks.size() * float(data.get("left", 1.0))), 0, picks.size())
	if gone < picks.size() and gone > 0:
		var facts: Dictionary = cheeses()[picks[gone - 1]]
		return "%s. %s" % [facts.name, facts.about + "."]
	var good := float(data.get("quality", 1.0))
	if good > 0.85:
		return "The cheeses go well together, from mild to strong."
	return ("It is a good plate, but %s." if good > 0.5 else "It is a poor plate, because %s.") % _fault(picks)


## What was wrong with a plate, the worst first.
static func _fault(picks: Array) -> String:
	var all := cheeses()
	var families: Dictionary = {}
	for i: int in picks.size():
		if i > 0 and int(all[picks[i]].strength) < int(all[picks[i - 1]].strength):
			return "a strong cheese came before a milder one"
		families[all[picks[i]].family] = true
	if families.size() < mini(picks.size(), 4):
		return "some of the cheeses are too much alike"
	return "some pieces were cut with the wrong knife"
