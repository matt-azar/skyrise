extends HauntedProp
## The room at the end of the long walk. On the table is the corridor, 1 to 19,
## with its lamps lit, and whoever is in it.

const SCALE := 1.0 / 19.0
const TABLE := Vector3(0, 0.862, -2.1)
const KEEPSAKE := Vector3(-1.05, 0.98, -3.12)

var _you: Node3D
var _chair: Node3D
var _book: Label3D
var _station: PropStation
var _taken := false
var _number: Node3D
var _signed := false


func _ready() -> void:
	_build_model()
	_station = station("Look closer", "", Vector3(2.1, 0.22, 0.24), TABLE + Vector3(0, 0.09, 0), TABLE + Vector3(-0.98, 0.095, 0), TABLE + Vector3(0, 0.07, 0))
	_station.field_of_view = 62.0
	var hung := (load("res://game/props/generated/haunted_corridor_picture.tscn") as PackedScene).instantiate() as HauntedWalkPicture
	hung.work = "walk_0"
	hung.position = Vector3(0, 1.75, -3.53)
	add_child(hung)
	_book = words("", 0.032, Vector3(-1.3, 1.02, -3.2), Color("#25304a"), "hand")
	rounded(Vector3(0.46, 0.02, 0.32), 0.004, Vector3(-1.3, 0.985, -3.2), "#efe6cf r0.9").rotation.x = 0.245
	_book.rotation.x = -PI / 2.0 + 0.245
	_book.position = Vector3(-1.3, 1.0, -3.2)
	_book.line_spacing = -10.0
	handle("Sign the book", Vector3(0.6, 0.2, 0.4), Vector3(-1.3, 1.02, -3.2), _on_signed)
	_number = brass_five()
	_number.position = Vector3(-0.45, 0.86, -1.93)
	_number.rotation.x = -PI / 2.0 + 0.1
	add_child(_number)
	handle("Take the number off the door", Vector3(0.14, 0.08, 0.14), _number.position, _on_taken)
	lamp(Vector3(0.9, 2.1, -1.4), Color("#ffb469"), 1.2, 5.0)
	for x: float in [-1.4, 1.4]:
		var bracket := (load("res://game/props/generated/haunted_house_bracket.tscn") as PackedScene).instantiate() as Node3D
		bracket.position = Vector3(signf(x) * 1.69, 1.8, -1.6)
		bracket.rotation.y = -signf(x) * PI / 2.0
		add_child(bracket)
	visibility_changed.connect(_write)
	_write()
	Blocks.light_from_probes(self)


## The number 5, which is on no door in the corridor.
static func brass_five() -> Node3D:
	var made := Node3D.new()
	Blocks.add_mesh(made, "Plate", Blocks.rounded_mesh(Vector3(0.09, 0.11, 0.008), 0.003, "haunted_brass"), Vector3(0, 0, 0.004))
	var label := Label3D.new()
	label.text = "5"
	label.font = Lettering.font("serif_bold")
	label.font_size = 64
	label.pixel_size = 0.085 / 64.0
	label.outline_size = 0
	label.modulate = Color("#1a120a")
	label.position.z = 0.0095
	made.add_child(label)
	return made


func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	# The player is in here, and so in the model of here, and so on.
	var floor_ := get_parent().get_parent() as Node3D
	var here := floor_.to_local(player.global_position)
	_you.position = Vector3(here.x * SCALE, 0.0, clampf((here.z + 6.25) * SCALE, -0.052, 0.052))
	_you.rotation.y = player.yaw
	if _chair != null:
		for node: Node in get_parent().get_parent().get_children():
			if node is HauntedWheelchair:
				_chair.position.x = (node as Node3D).position.x * SCALE
				break


func _build_model() -> void:
	var model := pivot(TABLE)
	var long := 40.0 * SCALE
	var wide := 2.5 * SCALE
	var tall := 2.8 * SCALE
	box(Vector3(long, 0.004, wide), Vector3(0, -0.002, 0), "#3a2616 r0.6", model)
	box(Vector3(long - 0.03, 0.001, 0.064), Vector3(0, 0.0005, 0), "#5a1f38 r0.95", model)
	for side: float in [-1.0, 1.0]:
		var z := side * (wide / 2.0 + 0.002)
		box(Vector3(long, tall, 0.004), Vector3(0, tall / 2.0, z), "#4d5a44 r0.9", model)
		box(Vector3(long, tall * 0.36, 0.006), Vector3(0, tall * 0.18, z), "#3a2616 r0.6", model)
		box(Vector3(long, 0.004, 0.008), Vector3(0, tall, z), "#3a2616 r0.6", model)
	for x: float in [-15.0, -5.0, 5.0, 16.4]:
		box(Vector3(0.05, 0.113, 0.003), Vector3(x * SCALE, 0.0565, -wide / 2.0 + 0.0015), "#1c100a r0.5", model)
	for x: float in [-14.0, -10.0, 14.0]:
		box(Vector3(0.05, 0.113, 0.003), Vector3(x * SCALE, 0.0565, wide / 2.0 - 0.0015), "#1c100a r0.5", model)
	for x: float in [-15.0, -10.0, -5.0, 0.0, 5.0, 10.0, 15.0]:
		var side := 1.0 if absi(roundi(x)) % 10 == 5 else -1.0
		HauntedFlame.add_to(model, Vector3(x * SCALE, 0.1, side * (wide / 2.0 - 0.011)), 0.2)
	for x: float in [-12.0, -8.0, -2.0, 2.0, 8.0, 14.2]:
		box(Vector3(0.026, 0.034, 0.002), Vector3(x * SCALE, 0.09, -wide / 2.0 + 0.001), "#8a6a2c r0.4", model)
	box(Vector3(0.002, 0.1, 0.06), Vector3(-long / 2.0, 0.07, 0), "#5a78a8 g0.8", model)
	box(Vector3(0.002, 0.1, 0.06), Vector3(long / 2.0, 0.07, 0), "#5a78a8 g0.8", model)
	_you = pivot(Vector3.ZERO, model)
	lathe([Vector2(0.011, 0), Vector2(0.009, 0.035), Vector2(0.013, 0.066), Vector2(0.004, 0.076), Vector2(0, 0.077)], Vector3.ZERO, "#e8e0cc r0.6", _you)
	ball(0.0065, Vector3(0, 0.084, 0), "#e8e0cc r0.6", _you)
	_chair = pivot(Vector3(0, 0, -0.02), model)
	box(Vector3(0.028, 0.004, 0.026), Vector3(0, 0.026, 0), "#141216 r0.5", _chair)
	box(Vector3(0.004, 0.03, 0.026), Vector3(-0.014, 0.04, 0), "#141216 r0.5", _chair)
	for side: float in [-1.0, 1.0]:
		cylinder(0.015, 0.002, Vector3(-0.003, 0.015, side * 0.016), "#4a4a4e r0.4 m1", _chair).rotation.x = PI / 2.0


func _write() -> void:
	if not is_visible_in_tree():
		return
	_signed = false
	_book.text = "Those who walked to the end\nI. Merrow, 1884 (ran)\nS. Merrow, 1891\nMr. Crouch, 1903\nIvy, 1926, twice"


func _on_signed(_player: Player) -> void:
	if _signed:
		Captions.say(self, "You are in the book.")
		return
	_signed = true
	sound("pen_scratch", Vector3(-1.3, 1.0, -3.2), -6.0)
	var house := HauntedHouse.of(self)
	var walks := int(house.memory.get("corridor_walks", 1)) if house != null else 1
	_book.text += "\nYou, %d meters%s" % [roundi(HauntedLongWalk.LENGTH), "" if walks < 2 else ", walk no. %d" % walks]
	Captions.say(self, "The ink was already wet.")


func _on_taken(player: Player) -> void:
	if _taken:
		Captions.say(self, "There is a small clean patch where it was.")
		return
	_taken = true
	_number.visible = false
	sound("haunted_shutter", _number.position, -8.0)
	var held := Held.new(&"brass_five", "Brass number 5", Vector3(0.09, 0.11, 0.02))
	held.add_child(brass_five())
	held.pose = Transform3D(Basis.from_euler(Vector3(-0.2, -0.3, 0)), Vector3(0.18, -0.2, -0.42))
	held.verb = "Read the back"
	held.on_use = func(_by: Player) -> void: Captions.say(held, "On the back, in pencil: \"Any door will do.\"")
	Hands.of(player).take(held)
