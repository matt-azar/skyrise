class_name ConcessionCounter
extends Prop
## A glass case of candy with a till on it. Everything in the case can be eaten.

const CANDY: Array[Dictionary] = [
	{"id": "moonlets", "name": "Moonlets", "kind": "MALTED BALLS", "paint": "#1c2a52", "ink": Color(0.98, 0.9, 0.62), "font": "round", "taste": "Malted milk. They have a dark side."},
	{"id": "usher_drops", "name": "Usher Drops", "kind": "LICORICE", "paint": "#141012", "ink": Color(0.86, 0.63, 0.27), "font": "deco", "taste": "Licorice. This way, please."},
	{"id": "velveteens", "name": "Velveteens", "kind": "CHOCOLATE CHERRIES", "paint": "#7c1218", "ink": Color(0.98, 0.9, 0.78), "font": "script", "taste": "Soft all the way through."},
	{"id": "reel_taffy", "name": "Reel Taffy", "kind": "40 FEET IN EVERY BOX", "paint": "#d3892b", "ink": Color(0.2, 0.05, 0.04), "font": "serif_bold", "taste": "It keeps coming out of the box."},
	{"id": "quiet_mints", "name": "Quiet Mints", "kind": "UNWRAP BEFORE THE PICTURE", "paint": "#d9e3d2", "ink": Color(0.1, 0.27, 0.22), "font": "sign_light", "taste": "You can't hear yourself chew."},
]
const PIECES := 6
const BOX := Vector3(0.15, 0.09, 0.03)
const SHELF := 0.8 # Height of the shelf the boxes to take stand on.
const PRICES: Array[String] = ["NO SALE", "10¢", "25¢", "NO SALE", "$144"]

var _drawer: Node3D
var _drawer_shut := 0.0
var _open := false
var _sales := 0
var _flags: Array[Label3D] = []


func _ready() -> void:
	for i: int in CANDY.size():
		var x := (i - 2) * 0.42
		for back: int in 3: # A short row of each, one behind another.
			for up: int in 2:
				_box(self, CANDY[i], Transform3D(Basis.from_euler(Vector3(-0.12, 0, 0)), Vector3(x, SHELF + up * 0.092, 0.2 - back * 0.055)), back == 0)
		for side: int in 2: # And flat ones on the shelf below.
			_box(self, CANDY[(i + 2 + side) % CANDY.size()], Transform3D(Basis.from_euler(Vector3(-0.5, 0, 0)), Vector3(x - 0.09 + side * 0.18, 0.5, 0.18)), true)
		handle("Take a box of " + String(CANDY[i].name), Vector3(0.38, 0.3, 0.1), Vector3(x, 0.89, 0.34), _take.bind(i))
	for node: Node in find_children("*", "GeometryInstance3D", true, false):
		if node.owner == null: # The candy, too small to make out from the far end.
			(node as GeometryInstance3D).visibility_range_end = 10.0
	var till := (load("res://art/models/CashRegister_01/CashRegister_01.gltf") as PackedScene).instantiate() as Node3D
	till.position = Vector3(-0.86, 1.12, -0.06)
	till.rotation.y = PI # Keys and drawer toward whoever works here.
	till.scale = Vector3.ONE * 0.8
	add_child(till)
	_drawer = till.get_node(^"CashRegister_011_drawer") as Node3D
	_drawer_shut = _drawer.position.z
	handle("Ring up a sale", Vector3(0.46, 0.5, 0.42), Vector3(-0.95, 1.36, -0.04), func(_by: Player) -> void: _ring_up())
	Blocks.add_shape(self, "TillShape", Vector3(0.44, 0.48, 0.34), Vector3(-0.92, 1.36, -0.06))
	for back: bool in [false, true]: # The price shows in the window on each side.
		var flag := words("", 0.03, Vector3(-0.875, 1.59, 0.063 if back else -0.049), Color(1.0, 0.93, 0.74), "serif_bold")
		flag.rotation.y = 0.0 if back else PI
		_flags.append(flag)
	lamp(Vector3(0, 0.99, 0.28), Color(1.0, 0.83, 0.56), 0.55, 1.7)
	Blocks.light_from_probes(self)


func _ring_up() -> void:
	_open = not _open
	if _open:
		for flag: Label3D in _flags:
			flag.text = PRICES[_sales % PRICES.size()]
		_sales += 1
		sound("foley_ratchet", Vector3(-0.95, 1.3, 0), -16.0, 1.9)
		sound("foley_bell", Vector3(-0.95, 1.4, 0), -8.0, 1.5)
	else:
		sound("film_can", Vector3(-0.95, 1.2, 0), -10.0, 0.8)
	create_tween().tween_property(_drawer, "position:z", _drawer_shut + (0.2 if _open else 0.0), 0.22).set_trans(Tween.TRANS_QUAD)


func _take(player: Player, i: int) -> void:
	sound("crunch", Vector3(0, 0.9, 0.3), -20.0, 1.7)
	Hands.of(player).take(candy(i))


static func candy(i: int) -> Held:
	var item := Held.new(StringName("candy:" + String(CANDY[i].id)), CANDY[i].name, BOX)
	item.verb = "Eat one"
	item.mass = 0.08
	item.data = {"left": PIECES}
	item.pose = Transform3D(Basis.from_euler(Vector3(deg_to_rad(-20), deg_to_rad(-16), deg_to_rad(4))), Vector3(0.17, -0.2, -0.38))
	_box(item, CANDY[i], Transform3D.IDENTITY, true)
	item.on_use = _eat.bind(item, i)
	return item


static func _eat(player: Player, item: Held, i: int) -> void:
	if item.data.left == PIECES:
		Captions.say(player, CANDY[i].taste)
	item.data.left -= 1
	if String(CANDY[i].id) != "quiet_mints":
		Sounds.play(item, "crunch", Vector3.ZERO, -11.0, randf_range(1.15, 1.35))
	if item.data.left == 0:
		item.id = &"empty:box"
		item.title = "Empty candy box"
		item.verb = ""
		item.on_use = Callable()
	Hands.of(player).describe()


## A printed box standing on its long edge, facing +z.
static func _box(parent: Node3D, kind: Dictionary, at: Transform3D, labeled: bool) -> void:
	var root := Node3D.new()
	root.transform = at
	parent.add_child(root)
	Blocks.add_mesh(root, "Box", Blocks.box_mesh(BOX, String(kind.paint) + " r0.45"), Vector3.UP * BOX.y / 2.0)
	if not labeled:
		return
	var stripe := "#%s r0.5" % (kind.ink as Color).to_html(false)
	for y: float in [0.009, 0.081]:
		Blocks.add_mesh(root, "Stripe", Blocks.box_mesh(Vector3(BOX.x - 0.012, 0.0022, 0.0006), stripe), Vector3(0, y, BOX.z / 2.0))
	_label(root, kind.name, 0.027 if kind.font != "deco" and kind.font != "serif_bold" else 0.022, 0.05, kind.font, kind.ink)
	_label(root, kind.kind, 0.0085, 0.022, "sign", kind.ink)


static func _label(root: Node3D, text: String, height: float, y: float, font: String, ink: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = Lettering.font(font)
	label.font_size = 64
	label.pixel_size = height / 64.0
	label.modulate = ink
	label.outline_size = 0
	label.shaded = true
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	label.position = Vector3(0, y, BOX.z / 2.0 + 0.0006)
	root.add_child(label)
