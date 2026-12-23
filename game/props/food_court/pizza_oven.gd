extends Prop
## Top a pizza on the board, slide it in the oven, and take it out in time.

const TOPPINGS: Array[Array] = [["Sauce", "#b83018"], ["Cheese", "#f4dc90"], ["Pepperoni", "#a02818"], ["Mushroom", "#c8b49a"], ["Olives", "#1c1a1c"], ["Basil", "#3c8a30"]]
const READY := 24.0
const BURNT := 46.0

var _station: PropStation
var _oven: Interactable
var _pizza: Held
var _door: Node3D
var _inside: Held
var _cooked := 0.0
var _glow: OmniLight3D


func _ready() -> void:
	_station = station("Make a pizza", "[1] Sauce  [2] Cheese  [3] Pepperoni  [4] Mushroom  [5] Olives  [6] Basil     [Esc]  Pick it up",
			Vector3(0.9, 0.35, 0.6), Vector3(-0.85, 1.05, 0.05), Vector3(-0.85, 1.62, 0.5), Vector3(-0.85, 0.92, 0.02))
	_station.began.connect(_start)
	_station.finished.connect(_stop)
	_station.pressed.connect(_on_pressed)
	_oven = handle("Oven", Vector3(0.9, 0.4, 0.1), Vector3(0.6, 1.17, 0.42), _use_oven)
	_glow = lamp(Vector3(0.6, 1.2, 0.1), Color("ff7a30"), 0.7, 1.6)
	_door = pivot(Vector3(0.6, 1.0, 0.39))
	box(Vector3(0.84, 0.3, 0.025), Vector3(0, 0.15, 0), "#30343a r0.4 m0.6", _door)
	box(Vector3(0.6, 0.12, 0.004), Vector3(0, 0.17, 0.014), "#ff9040 r0.2 g1.4", _door)
	box(Vector3(0.6, 0.02, 0.02), Vector3(0, 0.275, 0.04), "chrome", _door)


func _start() -> void:
	_pizza = Held.new(&"pizza", "Raw pizza", Vector3(0.32, 0.04, 0.32))
	_pizza.pose = Transform3D(Basis(Vector3.RIGHT, 0.1), Vector3(0, -0.34, -0.5))
	_pizza.data = {"toppings": [], "cooked": 0.0, "slices": 8}
	lathe([Vector2(0, 0), Vector2(0.14, 0), Vector2(0.155, 0.006), Vector2(0.155, 0.016), Vector2(0.142, 0.022), Vector2(0.13, 0.012), Vector2(0, 0.01)], Vector3.ZERO, "#f0e0b8 r0.9", _pizza).name = "Dough"
	_pizza.position = Vector3(-0.85, 0.925, 0.05)
	add_child(_pizza)
	sound("splat", _pizza.position, -8.0)


func _on_pressed(event: InputEvent) -> void:
	var which := Captions.picked(event)
	if which < 0 or which >= TOPPINGS.size() or _pizza == null or which in _pizza.data.toppings:
		return
	_pizza.data.toppings.append(which)
	sound("splat", _pizza.position, -14.0, 1.4)
	var tint := String(TOPPINGS[which][1])
	var height := 0.011 + 0.002 * (_pizza.data.toppings as Array).size()
	if which <= 1:
		cylinder(0.133 - which * 0.004, 0.003, Vector3(0, height, 0), tint + " r0.4", _pizza)
		return
	var count: int = [0, 0, 13, 18, 26, 9][which]
	for i: int in count:
		var way := i * 2.4 + which
		var at := Vector3(cos(way), 0, sin(way)) * sqrt((i + 0.5) / count) * 0.118 + Vector3.UP * (height + 0.002)
		match which:
			2: cylinder(0.016, 0.004, at, tint + " r0.35", _pizza)
			3: part(Shapes.sphere(Vector3(0.026, 0.006, 0.018), Blocks.material(tint), 8), at, _pizza).rotation.y = way
			4: cylinder(0.006, 0.005, at, tint + " r0.25", _pizza)
			5: part(Shapes.sphere(Vector3(0.03, 0.004, 0.016), Blocks.material(tint), 8), at, _pizza).rotation.y = way * 2.0


func _stop() -> void:
	if _pizza != null and is_inside_tree():
		var pizza := _pizza
		_pizza = null
		Hands.of(get_tree().get_first_node_in_group(&"player") as Player).take(pizza)
		Captions.say(self, "It wants the oven.")


func _use_oven(player: Player) -> void:
	var hands := Hands.of(player)
	if _inside != null:
		_swing_door()
		var pizza := _inside
		_inside = null
		remove_child(pizza)
		pizza.data.cooked = _cooked
		pizza.title = "Pizza" if _cooked >= READY and _cooked < BURNT else "Burnt pizza" if _cooked >= BURNT else "Doughy pizza"
		pizza.id = &"cooked_pizza"
		pizza.verb = "Eat a slice"
		pizza.on_use = func(by: Player) -> void: _eat(pizza, by)
		hands.take(pizza)
		Captions.say(self, {"Pizza": "Perfect. The whole floor smells of it.", "Burnt pizza": "Black at the edges. Black in the middle.", "Doughy pizza": "It could have used longer."}[pizza.title])
	elif hands.item != null and hands.item.id == &"pizza":
		_swing_door()
		_inside = hands.give()
		_cooked = 0.0
		add_child(_inside)
		_inside.transform = Transform3D(Basis.IDENTITY, Vector3(0.6, 1.02, 0.05))
	else:
		_swing_door()
		Captions.say(self, "Hot, and waiting for a pizza.")


func _swing_door() -> void:
	sound("breaker", _door.position, -8.0, 0.8)
	var tween := create_tween()
	tween.tween_property(_door, "rotation:x", 1.35, 0.3).set_trans(Tween.TRANS_SINE)
	tween.tween_interval(0.5)
	tween.tween_property(_door, "rotation:x", 0.0, 0.35).set_trans(Tween.TRANS_SINE)


func _eat(pizza: Held, player: Player) -> void:
	pizza.data.slices -= 1
	Sounds.play(player.camera, "bite", Vector3(0, -0.1, -0.3), -8.0)
	pizza.scale = Vector3.ONE * (0.55 + 0.45 * pizza.data.slices / 8.0)
	if pizza.data.slices <= 0:
		Hands.of(player).discard()


func _process(delta: float) -> void:
	_glow.light_energy = 0.7 + 0.08 * sin(Time.get_ticks_msec() * 0.011) + 0.05 * sin(Time.get_ticks_msec() * 0.027)
	if _inside == null:
		_oven.prompt = "Slide the pizza in" if Hands.has(self, "pizza") else "Open the oven"
		return
	_cooked += delta
	_oven.prompt = "Take the pizza out" if _cooked < BURNT else "Rescue the pizza"
	var dough := _inside.get_node(^"Dough") as MeshInstance3D
	var brown := Color("f0e0b8").lerp(Color("c88038"), clampf(_cooked / READY, 0, 1)).lerp(Color("181210"), clampf((_cooked - READY) / (BURNT - READY), 0, 1))
	var crust := StandardMaterial3D.new()
	crust.albedo_color = brown
	crust.roughness = 0.8
	dough.material_override = crust
	if _cooked - delta < READY and _cooked >= READY:
		sound("order_bell", Vector3(0.6, 1.3, 0.4), -6.0)
