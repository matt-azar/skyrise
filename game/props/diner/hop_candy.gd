class_name DinerHopCandy
extends Prop
## The snack bar's glass case of candy. All of it can be eaten.

const CANDY: Array[Dictionary] = [
	{"id": "sky_bits", "name": "Sky Bits", "kind": "SOUR SUGAR STARS", "paint": "#1c3f7a", "ink": "#f3cf6b", "font": "round", "taste": "Sour, then sweet, then gone."},
	{"id": "red_eights", "name": "Red Eights", "kind": "HOT CINNAMON", "paint": "#c4202b", "ink": "#f1e7d0", "font": "sign", "taste": "Hot. You were warned on the box."},
	{"id": "matinee", "name": "Matinee", "kind": "CARAMELS IN CHOCOLATE", "paint": "#4a2416", "ink": "#f0c890", "font": "script", "taste": "Chewy. Good for a double feature."},
	{"id": "aqua_mints", "name": "Aqua Mints", "kind": "COOL AS THE POOL", "paint": "#3fb5ac", "ink": "#f4f1e8", "font": "round", "taste": "Like opening a window."},
	{"id": "nutty_buddies", "name": "Peanut Row", "kind": "ROASTED AND SALTED", "paint": "#f3cf6b", "ink": "#8a2a1c", "font": "bold", "taste": "Salt first. Then all the rest of them."},
]
const PIECES := 6
const BOX := Vector3(0.13, 0.085, 0.026)
const STEP := 0.22
const SHELVES: Array[float] = [0.665, 0.885]


func _ready() -> void:
	for i: int in CANDY.size():
		# The printed fronts, and plain boxes in a row behind each.
		_row(_box(CANDY[i]), i, 0, 1)
		_row(Blocks.box_mesh(BOX, String(CANDY[i].paint) + " r0.42"), i, 1, 4)
		handle("Take a box of " + String(CANDY[i].name), Vector3(0.2, 0.17, 0.06), Vector3((posmod(i + 2, 5) - 2) * STEP, 0.95, 0.2), _take.bind(i))
		handle("Take a box of " + String(CANDY[i].name), Vector3(0.2, 0.17, 0.06), Vector3((i - 2) * STEP, 0.73, 0.2), _take.bind(i))


## `count` boxes of one kind on each shelf, from the `first` behind the glass back.
func _row(mesh: Mesh, i: int, first: int, count: int) -> void:
	var many := MultiMeshInstance3D.new()
	many.multimesh = MultiMesh.new()
	many.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	many.multimesh.mesh = mesh
	many.multimesh.instance_count = count * SHELVES.size()
	many.visibility_range_end = 10.0
	many.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(many)
	var lean := Basis(Vector3.RIGHT, -0.16)
	var middle := lean * Vector3(0, BOX.y / 2.0, 0) if first > 0 else Vector3.ZERO
	for shelf: int in SHELVES.size():
		for j: int in count:
			var at := Vector3((posmod(i + shelf * 2, CANDY.size()) - 2) * STEP, SHELVES[shelf], 0.1 - 0.05 * (first + j))
			many.multimesh.set_instance_transform(shelf * count + j, Transform3D(lean, at + middle))


func _take(player: Player, i: int) -> void:
	sound("crunch", Vector3(0, 0.9, 0.2), -20.0, 1.7)
	Hands.of(player).take(candy(i))


static func candy(i: int) -> Held:
	var about := CANDY[i]
	var item := Held.new(StringName("candy:" + String(about.id)), about.name, BOX)
	item.verb = "Eat one"
	item.mass = 0.08
	item.data = {"left": PIECES}
	item.pose = Transform3D(Basis.from_euler(Vector3(-0.35, -0.28, 0.07)), Vector3(0.17, -0.2, -0.38))
	var node := MeshInstance3D.new()
	node.mesh = _box(about)
	item.add_child(node)
	item.on_use = func(player: Player) -> void:
		if int(item.data.left) == PIECES:
			Captions.say(player, about.taste)
		item.data.left = int(item.data.left) - 1
		Sounds.play(item, "crunch", Vector3.ZERO, -11.0, randf_range(1.15, 1.35))
		if int(item.data.left) <= 0:
			item.id = &"empty:box"
			item.title = "Empty candy box"
			item.verb = ""
			item.on_use = Callable()
		Hands.of(player).describe()
	return item


## A printed box standing on its long edge, facing +Z.
static func _box(about: Dictionary) -> Mesh:
	var made := BowlingAssembly.new()
	var ink := String(about.ink) + " r0.5"
	made.box(BOX, Vector3(0, BOX.y / 2.0, 0), String(about.paint) + " r0.42")
	for y: float in [0.007, 0.078]:
		made.box(Vector3(BOX.x - 0.008, 0.003, 0.0008), Vector3(0, y, BOX.z / 2.0), ink)
	made.text(about.name, 0.027, Vector3(0, 0.048, BOX.z / 2.0 + 0.0006), ink, about.font)
	made.text(about.kind, 0.0082, Vector3(0, 0.02, BOX.z / 2.0 + 0.0006), ink, "sign")
	return made.build()
