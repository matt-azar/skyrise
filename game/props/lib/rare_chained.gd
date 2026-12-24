extends Prop
## A lectern as they had them when a book cost a farm: three volumes on chains
## that run on an iron rod. A book can be taken down, opened and carried exactly
## as far as its chain goes.

const BOOKS: Array[String] = ["urn_burial", "euclid", "dance_of_death"]
const PLACES: Array[float] = [-0.56, 0.0, 0.56]
const ROD := Vector3(0, 0.62, 0.3)
const LONG := 1.75 ## Meters of chain.
const LINKS := 44
const DESK := Vector3(0, 1.06, 0.02)
const LEAN := 30.0

var _bodies: Array[Node3D] = []
var _holds: Array[Interactable] = []
var _chains: Array[MultiMeshInstance3D] = []
var _held: Held
var _which := -1


func _ready() -> void:
	var ring := TorusMesh.new()
	ring.inner_radius = 0.0068
	ring.outer_radius = 0.0112
	ring.rings = 10
	ring.ring_segments = 5
	ring.material = Blocks.material("lib_iron_loose")
	for i: int in BOOKS.size():
		var node := pivot(Vector3(PLACES[i], DESK.y, DESK.z))
		node.rotation.x = deg_to_rad(LEAN)
		node.add_child(_book(i))
		_bodies.append(node)
		_holds.append(handle(_prompt(i), Vector3(0.4, 0.2, 0.44), Vector3(PLACES[i], DESK.y + 0.06, DESK.z), _touch.bind(i)))
		var links := MultiMesh.new()
		links.transform_format = MultiMesh.TRANSFORM_3D
		links.mesh = ring
		links.instance_count = LINKS
		var chain := MultiMeshInstance3D.new()
		chain.multimesh = links
		chain.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		chain.visibility_range_end = 12.0
		chain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		chain.custom_aabb = AABB(Vector3(-2, -0.2, -1), Vector3(4, 2.4, 3.4))
		add_child(chain)
		_chains.append(chain)
		_hang(i, Vector3(PLACES[i], 0.99, 0.245), 1.0)
	set_process(false)


func _entry(i: int) -> Dictionary:
	return LibBooks.entry(BOOKS[i])


func _name_of(i: int) -> String:
	return String(_entry(i).get("title", ["Urn Burial", "The Elements", "The Dance of Death"][i]))


func _prompt(i: int) -> String:
	return "Take down %s, on its chain" % _name_of(i)


## Boards of oak under brown leather, bosses at the corners and a plate for the chain.
func _book(i: int) -> Node3D:
	var root := Node3D.new()
	var size: Vector3 = [Vector3(0.24, 0.062, 0.33), Vector3(0.28, 0.075, 0.37), Vector3(0.22, 0.05, 0.3)][i]
	var skin: String = ["#4a2c1a r0.6", "#5a3a22 r0.6", "#33261e r0.6"][i]
	var brass := "lib_brass_loose"
	var pieces: Array[Array] = [
		[Ironwork.box(Vector3(size.x, 0.009, size.z), 0.003, skin), Vector3(0, 0.0045, 0)], [Ironwork.box(Vector3(size.x, 0.009, size.z), 0.003, skin), Vector3(0, size.y - 0.0045, 0)],
		[Ironwork.box(Vector3(0.012, size.y, size.z), 0.005, skin), Vector3(-size.x / 2.0, size.y / 2.0, 0)], [Ironwork.box(Vector3(size.x - 0.014, size.y - 0.016, size.z - 0.016), 0.0, "#cdbd96 r0.95"), Vector3(0, size.y / 2.0, 0)],
		[Ironwork.box(Vector3(size.x * 0.62, 0.0012, size.z * 0.68), 0.0, skin.replace("r0.6", "r0.42")), Vector3(0, size.y + 0.0002, 0)],
		[Ironwork.box(Vector3(0.05, 0.003, 0.03), 0.0, brass), Vector3(0, size.y + 0.001, size.z / 2.0 - 0.02)]]
	for band: float in [-0.34, -0.12, 0.12, 0.34]:
		pieces.append([Ironwork.rod(Vector3(-size.x / 2.0 - 0.005, 0.004, band * size.z), Vector3(-size.x / 2.0 - 0.005, size.y - 0.004, band * size.z), 0.005, skin), Vector3.ZERO])
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			pieces.append([Shapes.sphere(Vector3(0.022, 0.012, 0.022), Blocks.material(brass), 12), Vector3(x * (size.x / 2.0 - 0.022), size.y, z * (size.z / 2.0 - 0.022))])
	for z: float in [-0.24, 0.24]: # Clasps
		pieces.append([Ironwork.box(Vector3(0.006, size.y * 0.9, 0.022), 0.002, brass), Vector3(size.x / 2.0 + 0.001, size.y / 2.0, z * size.z)])
	var body := MeshInstance3D.new()
	body.mesh = Ironwork.join(pieces)
	body.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	root.add_child(body)
	var title := Label3D.new()
	title.text = _name_of(i)
	title.font = Lettering.font("serif_bold")
	title.font_size = 48
	title.outline_size = 0
	title.pixel_size = 0.00036
	title.width = size.x * 0.56 / title.pixel_size
	title.autowrap_mode = TextServer.AUTOWRAP_WORD
	title.modulate = Color("c9a55a")
	title.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, size.y + 0.0016, -size.z * 0.1))
	title.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	title.visibility_range_end = 5.0
	root.add_child(title)
	return root


func is_down(i: int) -> bool:
	return _which == i


func _touch(player: Player, i: int) -> void:
	if _which == i:
		put_back(player)
		return
	if _which >= 0:
		put_back(player)
	_which = i
	_held = Held.new(StringName("chained:" + BOOKS[i]), _name_of(i) + ", on a chain", Vector3(0.28, 0.07, 0.36))
	_held.verb = "Read"
	_held.add_child(_book(i))
	_held.pose = Transform3D(Basis.from_euler(Vector3(deg_to_rad(48), deg_to_rad(-10), 0)), Vector3(0.18, -0.32, -0.56))
	_held.on_use = func(reader: Player) -> void:
		if _entry(i).is_empty():
			Captions.say(self, "The clasps have rusted shut.", 2.5)
		else:
			LibReader.open(reader, BOOKS[i])
	Hands.of(player).take(_held)
	_bodies[i].visible = false
	_holds[i].prompt = "Lay it back"
	sound("lib_rare_chain", _bodies[i].position, -6.0)
	set_process(true)


## Lays the book back on the desk, wherever it was.
func put_back(player: Player = null) -> void:
	if _which < 0:
		return
	var i := _which
	_which = -1
	set_process(false)
	if is_instance_valid(_held):
		if player != null and Hands.of(player).item == _held:
			Hands.of(player).discard()
		else:
			var lying := _held.get_parent() as Hands.Dropped
			if lying != null:
				lying.queue_free()
			_held.queue_free()
	_held = null
	_bodies[i].visible = true
	_holds[i].prompt = _prompt(i)
	_hang(i, Vector3(PLACES[i], 0.99, 0.245), 1.0)
	sound("lib_rare_chain", _bodies[i].position, -9.0, 0.85)


## Only while a book is off the desk.
func _process(_delta: float) -> void:
	if not is_instance_valid(_held) or not _held.is_inside_tree():
		put_back()
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var end := to_local(_held.global_transform * Vector3(0, 0.0, 0.17))
	var far := end.distance_to(Vector3(clampf(end.x, -0.85, 0.85), ROD.y, ROD.z))
	if far > LONG + 0.35 or (Hands.of(player).item != _held and far > 1.0):
		put_back(player)
		Captions.say(self, "The chain is exactly as long as it needs to be. The book goes home.", 3.5)
		return
	_hang(_which, end, clampf(1.0 - far / LONG, 0.0, 1.0))


## Lays the links from the rod to a point, with as much sag as there is chain left.
func _hang(i: int, end: Vector3, _slack: float) -> void:
	var from := Vector3(clampf(end.x if i == _which else PLACES[i], -0.85, 0.85), ROD.y, ROD.z)
	var straight := from.distance_to(end)
	var length := LONG if i == _which else 0.75
	var sag := sqrt(maxf(length * length - straight * straight, 0.0)) * 0.46
	sag = minf(sag, minf(from.y, end.y) + absf(from.y - end.y) * 0.5 - 0.02)
	var links := _chains[i].multimesh
	var used := mini(LINKS, 22 if i != _which else LINKS)
	links.visible_instance_count = used
	var before := from
	for k: int in used:
		var t := (k + 0.5) / used
		var at := from.lerp(end, t) - Vector3.UP * sag * 4.0 * t * (1.0 - t)
		var next := (k + 1.0) / used
		var after := from.lerp(end, next) - Vector3.UP * sag * 4.0 * next * (1.0 - next)
		var way := (after - before).normalized()
		before = after
		var side := way.cross(Vector3.BACK if absf(way.z) < 0.9 else Vector3.RIGHT).normalized()
		var up := side.cross(way)
		if k % 2 == 1:
			var other := side
			side = up
			up = -other
		var stretch := maxf(straight, length) / used / 0.019
		links.set_instance_transform(k, Transform3D(Basis(way * clampf(stretch, 1.0, 2.1), up, side), at))


func _exit_tree() -> void:
	set_process(false)
