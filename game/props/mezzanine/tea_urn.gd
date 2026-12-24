extends Prop
## A brass urn that is always hot, a rack of cups, and croissants under glass.

const POT := Vector3(-0.32, 0, 0)
const CUPS := Vector3(0.1, 0, 0.04)
const PLATE := Vector3(0.52, 0, 0)
const MODEL := "res://art/models/croissant/croissant.gltf"

var is_open := false

var _dome: Node3D
var _lid: Interactable
var _pastry: Interactable
var _stream: MeshInstance3D
var _tap: Interactable


func _ready() -> void:
	remember()
	_stream = cylinder(0.004, 0.13, POT + Vector3(0, 0.135, 0.19), "#8a4a1c r0.1 a0.75")
	_stream.hide()
	_tap = handle("Fill the cup", Vector3(0.24, 0.5, 0.36), POT + Vector3(0, 0.26, 0.04), _pour)
	for i: int in 6:
		_cup(self, 0.0).position = CUPS + Vector3((i % 3 - 1) * 0.095, 0.002, (i / 3) * 0.1 - 0.05)
	handle("Take a cup", Vector3(0.3, 0.12, 0.24), CUPS + Vector3(0, 0.05, 0), func(player: Player) -> void:
		var cup := Held.new(&"tea_cup", "Empty cup", Vector3(0.09, 0.07, 0.08))
		_cup(cup, 0.0)
		cup.data["sips"] = 0
		cup.on_use = _sip
		cup.pose = Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.19, -0.23, -0.42))
		sound("mezzanine/dome", CUPS, -14.0, 1.5)
		Hands.of(player).take(cup)).name = "Cups"
	_dome = pivot(PLATE + Vector3(0, 0.05, 0))
	lathe([Vector2(0.125, 0), Vector2(0.125, 0.08), Vector2(0.11, 0.125), Vector2(0.07, 0.155), Vector2(0, 0.165)], Vector3.ZERO, "#dcecf0 r0.04 a0.18", _dome)
	ball(0.014, Vector3(0, 0.178, 0), "#a9854a r0.32 m1", _dome)
	for i: int in 3:
		_croissant(self, PLATE + Vector3(cos(i * 2.1) * 0.05, 0.05, sin(i * 2.1) * 0.05), i * 2.1)
	_pastry = handle("Take a croissant", Vector3(0.24, 0.1, 0.24), PLATE + Vector3(0, 0.09, 0), func(player: Player) -> void:
		var food := Held.new(&"croissant", "Croissant", Vector3(0.12, 0.05, 0.08))
		_croissant(food, Vector3.ZERO, 0.6)
		food.verb = "Eat"
		food.data["bites"] = 3
		food.on_use = _bite
		Hands.of(player).take(food))
	_lid = handle("", Vector3(0.27, 0.2, 0.27), Vector3(0, 0.09, 0), func(_player: Player) -> void:
		_lift(not is_open), _dome)
	_lift(false, true)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_lift(bool(state), true)


func _process(_delta: float) -> void:
	var held := Hands.carried(self)
	_tap.prompt = "Fill the cup" if held != null and held.id == &"tea_cup" else "Tea urn. Take a cup first."


func _lift(now: bool, instant := false) -> void:
	is_open = now
	_lid.prompt = "Put the dome back" if now else "Lift the glass dome"
	_pastry.enabled = now
	var to := PLATE + (Vector3(0.29, 0, 0.02) if now else Vector3(0, 0.05, 0))
	if instant:
		_dome.position = to
		return
	sound("mezzanine/dome", _dome.position, -8.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_dome, "position", (_dome.position + to) / 2.0 + Vector3.UP * 0.2, 0.25)
	tween.tween_property(_dome, "position", to, 0.25)


func _pour(player: Player) -> void:
	var held := Hands.carried(self)
	if held == null or held.id != &"tea_cup" or _stream.visible:
		return
	Hands.of(player).give()
	add_child(held)
	held.transform = Transform3D(Basis.IDENTITY, POT + Vector3(0, 0.002, 0.19))
	_stream.show()
	sound("mezzanine/pour", POT + Vector3(0, 0.1, 0.19), -4.0)
	var tea := held.get_node(^"Tea") as Node3D
	tea.show()
	tea.position.y = 0.012
	var tween := create_tween()
	tween.tween_property(tea, "position:y", 0.053, 1.6)
	await tween.finished
	_stream.hide()
	held.data["sips"] = 4
	held.title = "Cup of tea"
	held.verb = "Sip"
	Hands.of(player).take(held)


func _sip(player: Player) -> void:
	var cup := Hands.of(player).item
	if int(cup.data.sips) <= 0:
		return
	cup.data["sips"] = int(cup.data.sips) - 1
	Sounds.play(player.camera, "slurp", Vector3(0, -0.1, -0.2), -14.0, 1.2)
	var drink := cup.create_tween().set_trans(Tween.TRANS_SINE)
	var tea := cup.get_node(^"Tea") as Node3D
	drink.tween_property(tea, "position:y", 0.012 + 0.01 * int(cup.data.sips), 0.4)
	if int(cup.data.sips) == 0:
		tea.hide()
		cup.title = "Empty cup"
		cup.verb = ""
		Captions.say(self, "Somebody knew how you take it.")
	Hands.of(player).describe()


func _bite(player: Player) -> void:
	var food := Hands.of(player).item
	food.data["bites"] = int(food.data.bites) - 1
	Sounds.play(player.camera, "bite", Vector3(0, -0.1, -0.2), -10.0)
	if int(food.data.bites) <= 0:
		Hands.of(player).discard()
		Captions.say(self, "Still warm.")
		return
	(food.get_child(0) as Node3D).scale *= Vector3(0.72, 1, 1)


func _croissant(parent: Node3D, at: Vector3, turn: float) -> Node3D:
	var made := (load(MODEL) as PackedScene).instantiate() as Node3D
	made.position = at
	made.rotation.y = turn
	parent.add_child(made)
	return made


func _cup(parent: Node3D, fill: float) -> Node3D:
	var cup := pivot(Vector3.ZERO, parent) if parent == self else parent
	lathe([Vector2(0, 0), Vector2(0.022, 0), Vector2(0.024, 0.005), Vector2(0.038, 0.035), Vector2(0.041, 0.062), Vector2(0.038, 0.062), Vector2(0.034, 0.034), Vector2(0.02, 0.009), Vector2(0, 0.008)], Vector3.ZERO, "#e9e3d2 r0.25", cup)
	cylinder(0.0412, 0.003, Vector3(0, 0.055, 0), "#1f4a38 r0.3", cup).scale = Vector3(1.0, 1, 1.0)
	tube([Vector3(0.036, 0.05, 0), Vector3(0.056, 0.047, 0), Vector3(0.056, 0.026, 0), Vector3(0.034, 0.02, 0)], 0.004, "#e9e3d2 r0.25", cup)
	var tea := cylinder(0.034, 0.001, Vector3(0, 0.012 + fill, 0), "#6a3010 r0.08", cup)
	tea.name = "Tea"
	tea.hide()
	return cup
