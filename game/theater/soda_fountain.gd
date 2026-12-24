class_name SodaFountain
extends Prop
## Four taps, a stack of cups and an ice well. Each pour fills half a cup, so
## two flavors can go in one.

const FLAVORS: Array[Dictionary] = [
	{"name": "Oxblood Cherry", "short": "OXBLOOD\nCHERRY", "color": Color(0.42, 0.02, 0.05), "taste": "Black cherry, and something like old velvet."},
	{"name": "Lunar Lime", "short": "LUNAR\nLIME", "color": Color(0.45, 0.62, 0.16), "taste": "Sharp and cold. Your ears pop."},
	{"name": "Balcony Cola", "short": "BALCONY\nCOLA", "color": Color(0.13, 0.045, 0.02), "taste": "Cola, from somewhere high up."},
	{"name": "Static", "short": "STATIC", "color": Color(0.72, 0.76, 0.78), "taste": "It tastes like a television left on in another room."},
]
const POUR := 2.4 # Seconds.
const GAP := 0.27
const TRAY := Vector3(0.12, 1.075, 0.16)
const SIPS := 4

var _taps: Array[Interactable] = []
var _levers: Array[Node3D] = []
var _streams: Array[MeshInstance3D] = []
var _pouring := -1
var _left := 0.0
var _cup: Held # The one under a tap.
var _cup_handle: Interactable
var _cups: Interactable
var _ice: Interactable
var _flow: AudioStreamPlayer3D


func _ready() -> void:
	words("SODA", 0.15, Vector3(0.12, 1.79, 0.112), Color(1.0, 0.86, 0.58), "deco")
	words("2 POURS TO A CUP", 0.03, Vector3(0.12, 1.665, 0.112), Color(0.95, 0.86, 0.66), "deco")
	for i: int in FLAVORS.size():
		var x := tap_x(i)
		var paint := "#%s r0.25" % (FLAVORS[i].color as Color).lightened(0.12).to_html(false)
		cylinder(0.055, 0.02, Vector3(x, 1.52, 0.118), "brass").rotation.x = PI / 2.0
		cylinder(0.048, 0.022, Vector3(x, 1.52, 0.12), paint).rotation.x = PI / 2.0
		words(FLAVORS[i].short, 0.018, Vector3(x, 1.52, 0.1325), Color(1.0, 0.96, 0.86) if i != 3 else Color(0.1, 0.1, 0.12), "round")
		tube([Vector3(x, 1.4, 0.1), Vector3(x, 1.405, 0.16), Vector3(x, 1.37, 0.18), Vector3(x, 1.33, 0.18)], 0.013, "chrome")
		var lever := pivot(Vector3(x, 1.41, 0.15))
		tube([Vector3.ZERO, Vector3(0, 0.05, 0.03)], 0.006, "chrome", lever)
		ball(0.016, Vector3(0, 0.056, 0.034), paint, lever)
		_levers.append(lever)
		var stream := cylinder(0.0055, 0.22, Vector3(x, 1.22, 0.18), "#%s r0.1 a0.8" % (FLAVORS[i].color as Color).to_html(false))
		stream.hide()
		_streams.append(stream)
		_taps.append(handle("", Vector3(GAP * 0.92, 0.3, 0.16), Vector3(x, 1.47, 0.2), _pour.bind(i)))
	_cup_handle = handle("", Vector3(0.12, 0.2, 0.12), TRAY, _take_cup)
	_cup_handle.enabled = false
	for stack: int in 2:
		for i: int in 7:
			_cup_shell(self, Vector3(-0.6 + stack * 0.11, 1.05 + i * 0.017, -0.2), i == 6)
	_cups = handle("Take a cup", Vector3(0.26, 0.3, 0.16), Vector3(-0.55, 1.18, -0.2), func(player: Player) -> void:
		sound("crunch", Vector3(-0.55, 1.1, 0.2), -18.0, 1.8)
		Hands.of(player).take(cup()))
	_ice = handle("Add ice", Vector3(0.3, 0.16, 0.24), Vector3(-0.55, 1.08, 0.08), _add_ice)
	var chance := RandomNumberGenerator.new()
	chance.seed = 3
	for i: int in 34:
		var cube := rounded(Vector3.ONE * 0.026, 0.005, Vector3(-0.55 + chance.randf_range(-0.11, 0.11), 1.045 + chance.randf() * 0.022, 0.08 + chance.randf_range(-0.075, 0.075)), "#d6ecf5 r0.08 a0.62")
		cube.rotation = Vector3(chance.randf(), chance.randf(), chance.randf()) * TAU
	_flow = loop("loop_pour", TRAY, -8.0, 7.0)
	lamp(Vector3(0.12, 1.6, 0.42), Color(1.0, 0.8, 0.5), 0.35, 1.6)
	Blocks.light_from_probes(self)


static func tap_x(i: int) -> float:
	return 0.12 + (i - 1.5) * GAP


func _process(delta: float) -> void:
	var carried := Hands.carried(self)
	var has_cup := carried != null and carried.id == &"cup"
	for i: int in _taps.size():
		_taps[i].prompt = "Pour " + FLAVORS[i].name if has_cup or _cup != null else String(FLAVORS[i].name)
	if _pouring < 0:
		return
	_left -= delta
	var now: float = _cup.data.before + 0.5 * (1.0 - _left / POUR)
	_cup.data.full = minf(now, 1.0)
	var amount: float = 1.0 - _cup.data.before / _cup.data.full
	_cup.data.color = (_cup.data.mixed as Color).lerp(FLAVORS[_pouring].color, amount)
	show_drink(_cup)
	if _left <= 0.0:
		_stop()


func _pour(player: Player, i: int) -> void:
	if _pouring >= 0:
		return
	if _cup == null:
		if not Hands.has(self, "cup"):
			Captions.say(self, "You need a cup.")
			return
		_cup = Hands.of(player).give()
		add_child(_cup)
		_cup.transform = Transform3D.IDENTITY
	if _cup.data.full > 0.95:
		Captions.say(self, "The cup is full.")
		_put_cup(i)
		return
	_put_cup(i)
	_pouring = i
	_left = POUR
	_cup.data.before = _cup.data.full
	_cup.data.mixed = _cup.data.color
	var flavors: Array = _cup.data.flavors
	if not flavors.has(i):
		flavors.append(i)
	_streams[i].show()
	_flow.play()
	sound("switch", Vector3(tap_x(i), 1.4, 0.18), -14.0, 1.3)
	create_tween().tween_property(_levers[i], "rotation:x", 0.75, 0.12)
	_cup_handle.enabled = false


func _put_cup(i: int) -> void:
	_cup.position = Vector3(tap_x(i), 1.075, 0.18)
	_cup_handle.position = _cup.position + Vector3.UP * 0.08
	_cup_handle.enabled = true
	_cup_handle.prompt = "Take the cup"


func _stop() -> void:
	create_tween().tween_property(_levers[_pouring], "rotation:x", 0.0, 0.2)
	_streams[_pouring].hide()
	_flow.stop()
	sound("fizz", _cup.position, -8.0)
	_pouring = -1
	name_cup(_cup)
	_cup_handle.enabled = true
	_cup_handle.prompt = "Take your " + _cup.title.to_lower()


func _take_cup(player: Player) -> void:
	if _cup == null or _pouring >= 0:
		return
	remove_child(_cup)
	Hands.of(player).take(_cup)
	_cup = null
	_cup_handle.enabled = false
	fact("soda_poured")


func _add_ice(_player: Player) -> void:
	var item := Hands.carried(self)
	if item == null or item.id != &"cup":
		Captions.say(self, "You need a cup.")
	elif item.data.ice:
		Captions.say(self, "That is plenty of ice.")
	else:
		item.data.ice = true
		sound("ice", Vector3(-0.55, 1.08, 0.08), -5.0)
		show_drink(item)


# The cup --------------------------------------------------------------------

static func cup() -> Held:
	var item := Held.new(&"cup", "Paper cup", Vector3(0.09, 0.14, 0.09))
	item.mass = 0.05
	item.data = {"full": 0.0, "color": Color.BLACK, "ice": false, "flavors": []}
	item.pose = Transform3D(Basis.from_euler(Vector3(deg_to_rad(36), deg_to_rad(-12), 0)), Vector3(0.17, -0.25, -0.4))
	_cup_shell(item, Vector3.ZERO, true)
	var drink := Blocks.add_mesh(item, "Drink", Blocks.cylinder_mesh(Vector3(1, 0.002, 1), "metal"), Vector3.ZERO)
	drink.mesh.material = StandardMaterial3D.new()
	(drink.mesh.material as StandardMaterial3D).roughness = 0.08
	var ice := Node3D.new()
	ice.name = "Ice"
	item.add_child(ice)
	for i: int in 5:
		var cube := Blocks.add_mesh(ice, "Cube", Blocks.rounded_mesh(Vector3.ONE * 0.021, 0.004, "#d6ecf5 r0.08 a0.62"),
				Vector3(sin(i * 2.5) * 0.017, 0.001 * i, cos(i * 2.5) * 0.017))
		cube.rotation = Vector3(i, i * 2.1, i * 0.7)
	show_drink(item)
	return item


static func show_drink(item: Held) -> void:
	var full: float = item.data.full
	var drink := item.get_node(^"Drink") as MeshInstance3D
	var ice := item.get_node(^"Ice") as Node3D
	drink.visible = full > 0.02
	drink.position.y = lerpf(0.012, 0.122, sqrt(full))
	var wide := lerpf(0.055, 0.079, sqrt(full))
	drink.scale = Vector3(wide, 1, wide)
	(drink.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color = item.data.color
	ice.visible = item.data.ice
	ice.position.y = maxf(drink.position.y, 0.02)


static func name_cup(item: Held) -> void:
	var flavors: Array = item.data.flavors
	item.title = String(FLAVORS[flavors[0]].name) if flavors.size() == 1 else "House mix"
	item.verb = "Drink"
	item.on_use = _drink.bind(item)
	item.data.sip = float(item.data.full) / SIPS


static func _drink(player: Player, item: Held) -> void:
	item.data.full = maxf(float(item.data.full) - float(item.data.sip), 0.0)
	Sounds.play(item, "ice" if item.data.ice else "fizz", Vector3.ZERO, -14.0, 1.2)
	show_drink(item)
	var flavors: Array = item.data.flavors
	if not item.data.get("tasted", false):
		item.data.tasted = true
		Captions.say(player, FLAVORS[flavors[0]].taste if flavors.size() == 1 else "All of them at once. It works, somehow.")
	if item.data.full < 0.02:
		item.data.full = 0.0
		item.data.flavors = []
		item.data.tasted = false
		item.title = "Paper cup"
		item.verb = ""
		item.on_use = Callable()
	Hands.of(player).describe()


static func _cup_shell(parent: Node3D, at: Vector3, whole: bool) -> void:
	var outside := PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.03, 0.0), Vector2(0.0415, 0.128), Vector2(0.0435, 0.13), Vector2(0.0425, 0.134), Vector2(0.0405, 0.131), Vector2(0.0292, 0.004), Vector2(0, 0.004)])
	var shell := Blocks.add_mesh(parent, "Shell", Shapes.lathe(outside, Blocks.material("#f0e4c9 r0.75"), 24), at)
	shell.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	if whole:
		var band := PackedVector2Array([Vector2(0.0338, 0.038), Vector2(0.0385, 0.09)])
		Blocks.add_mesh(parent, "Band", Shapes.lathe(band, Blocks.material("#7c1218 r0.6"), 24), at)
