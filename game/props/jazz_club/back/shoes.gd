class_name LullBackShoes
extends LullBackProp
## The shoe bench: tap shoes to put on, and a kit to shine whatever is worn. While the tap
## shoes are on, every step taps, anywhere on the floor, louder on wood than on carpet.

const GROUP := &"lull_back_shoes"
const LOUD: Dictionary[String, float] = {"board": 1.0, "wood": -3.0, "stone": -5.0, "carpet": -19.0}
const STONE: Array[String] = ["plant_checker", "deep_flags", "haunted_cobbles"]
const SHINES: Array[String] = ["Brush, brush, cloth.", "You can make out the bulb in the left toe.", "You can read the bulb in the left toe. It says 60 watts.", "Any more and people will see them before they see you."]
const PAIR := Vector3(-0.36, 0.45, 0.02)

var worn := false
var shines := 0
var steps := 0 # For tests: how many steps have tapped.

var _pair: Node3D
var _take: Interactable
var _player: Player
var _rooms: Array = []
var _brush: Node3D
var _busy := false


static func near(node: Node) -> LullBackShoes:
	return node.get_tree().get_first_node_in_group(GROUP) as LullBackShoes if node.is_inside_tree() else null


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	remember()
	_rooms = Building.read_json(Lull.FLOOR).rooms
	_pair = pivot(PAIR)
	for side: float in [-1.0, 1.0]:
		var shoe := part(shoe_mesh(), Vector3(side * 0.07, 0.004, 0), _pair)
		shoe.rotation.y = side * -0.12
		shoe.scale.x = side
	_take = handle("", Vector3(0.34, 0.2, 0.32), PAIR + Vector3(0, 0.07, 0), func(player: Player) -> void: wear(not worn, player))
	var kit := BowlingAssembly.new() # A bootblack's box, tins and a brush.
	kit.box(Vector3(0.3, 0.16, 0.2), Vector3(0.42, 0.53, 0), "#5a3a22 r0.6")
	kit.box(Vector3(0.32, 0.02, 0.22), Vector3(0.42, 0.62, 0), "#6b4629 r0.55")
	kit.prism(PackedVector2Array([Vector2(-0.045, 0), Vector2(0.045, 0), Vector2(0.036, 0.13), Vector2(-0.036, 0.13)]), 0.02, Vector3(0.42, 0.63, 0), "#6b4629 r0.55")
	kit.rounded(Vector3(0.1, 0.02, 0.24), 0.009, Vector3(0.42, 0.765, 0.01), "#4a2f1c r0.4")
	for i: int in 3:
		kit.cylinder(0.034, 0.022, Vector3(0.18 + 0.02 * i, 0.462 + 0.0225 * i, 0.06 - 0.045 * i * 0.3), ["#7a2a22 r0.35 m0.3", "#1a1a1e r0.35 m0.3", "#c9a24a r0.35 m0.5"][i], Vector3.ZERO, 18)
	put(kit)
	_brush = pivot(Vector3(0.62, 0.45, 0.06))
	var bristle := BowlingAssembly.new()
	bristle.rounded(Vector3(0.055, 0.024, 0.16), 0.01, Vector3(0, 0.034, 0), "#a5713e r0.45")
	bristle.box(Vector3(0.045, 0.024, 0.145), Vector3(0, 0.012, 0), "#1c1613 r1")
	put(bristle, _brush)
	handle("Shine your shoes", Vector3(0.62, 0.34, 0.32), Vector3(0.44, 0.61, 0), _shine)
	_show()


## A black patent tap shoe, toe toward -Z, with its bow and plates.
static func shoe_mesh() -> Mesh:
	return BarMesh.shared("lull back tap shoe", func() -> Mesh:
		var made := BowlingAssembly.new()
		var paint := "#0c0b0e r0.12"
		made.ball(Vector3(0.094, 0.066, 0.17), Vector3(0.002, 0.036, -0.075), paint, Vector3.ZERO, 18)
		made.ball(Vector3(0.078, 0.1, 0.17), Vector3(0, 0.046, 0.055), paint, Vector3.ZERO, 18)
		made.lathe([Vector2(0.036, 0.04), Vector2(0.038, 0.075), Vector2(0.034, 0.092), Vector2(0.03, 0.09), Vector2(0.03, 0.06)], Vector3(0, 0, 0.062), paint, Vector3.ZERO, 18)
		made.ball(Vector3(0.056, 0.008, 0.09), Vector3(0, 0.082, 0.058), "#3a2018 r0.9", Vector3.ZERO, 12)
		made.rounded(Vector3(0.084, 0.012, 0.26), 0.005, Vector3(0, 0.0085, -0.005), "#1a1412 r0.6")
		made.rounded(Vector3(0.07, 0.022, 0.07), 0.006, Vector3(0, 0.012, 0.085), "#1a1412 r0.6")
		made.rounded(Vector3(0.066, 0.004, 0.066), 0.0018, Vector3(0, 0.0015, -0.095), "#cfd2d4 r0.25 m1")
		made.rounded(Vector3(0.062, 0.004, 0.05), 0.0018, Vector3(0, 0.0015, 0.09), "#cfd2d4 r0.25 m1")
		for side: float in [-1.0, 1.0]: # A ribbon tied in a bow.
			made.ball(Vector3(0.04, 0.008, 0.024), Vector3(side * 0.02, 0.079, -0.012), "#18203f r0.4", Vector3(24, side * 24, 0), 10)
		made.ball(Vector3(0.012, 0.012, 0.012), Vector3(0, 0.081, -0.012), "#18203f r0.4", Vector3.ZERO, 8)
		return made.build())


func wear(now: bool, player: Player = null) -> void:
	worn = now
	if player == null:
		player = get_tree().get_first_node_in_group(&"player") as Player
	_player = player
	sound("jazz_back_tap_heel_1", PAIR, -10.0)
	say("They fit. They fit everybody." if now else "Quiet again. It takes a moment to trust it.")
	_show()


func _show() -> void:
	_pair.visible = not worn
	_take.prompt = "Take off the tap shoes" if worn else "Put on the tap shoes"
	if _player == null and is_inside_tree():
		_player = get_tree().get_first_node_in_group(&"player") as Player
	if _player == null:
		return
	if worn and not _player.stepped.is_connected(_on_stepped):
		_player.stepped.connect(_on_stepped)
	elif not worn and _player.stepped.is_connected(_on_stepped):
		_player.stepped.disconnect(_on_stepped)


func _exit_tree() -> void:
	if is_instance_valid(_player) and _player.stepped.is_connected(_on_stepped):
		_player.stepped.disconnect(_on_stepped)


## What is underfoot: "board", "wood", "stone" or "carpet".
func underfoot(at: Vector3) -> String:
	var home := get_parent() as Node3D
	var here := home.to_local(at)
	for node: Node in get_tree().get_nodes_in_group(LullBackTap.GROUP):
		var spot := (node as Node3D).to_local(at)
		if absf(spot.x) < 1.3 and absf(spot.z) < 0.95:
			return "board"
	if here.y > 0.45: # The stage.
		return "board"
	if here.y > 0.15: # The booths' tier.
		return "carpet"
	for room: Dictionary in _rooms:
		if Rect2(room.rect[0], room.rect[1], room.rect[2] - room.rect[0], room.rect[3] - room.rect[1]).has_point(Vector2(here.x, here.z)):
			if room.floor in Ambience.SOFT_FLOORS:
				return "carpet"
			return "stone" if room.floor in STONE else "wood"
	return "stone"


func _on_stepped(speed: float) -> void:
	steps += 1
	var on := underfoot(_player.global_position)
	var loud := LOUD[on] - remap(clampf(speed, 1.0, 5.2), 1.0, 5.2, 8.0, 0.0)
	hit("heel", loud)
	await after(clampf(0.16 / maxf(speed, 1.0), 0.035, 0.11))
	if worn and is_instance_valid(_player):
		hit("toe", loud - 5.0)


## One tap under the player's feet: "heel", "toe", "stamp", "brush" or "slide".
func hit(kind: String, loud := 0.0) -> void:
	var count: int = {"heel": 4, "toe": 4, "stamp": 2, "brush": 3, "slide": 0}[kind]
	var id := "jazz_back_tap_" + kind + ("_%d" % (randi() % count) if count > 0 else "")
	Sounds.play(_player if is_instance_valid(_player) else self, id, Vector3.ZERO, loud, randf_range(0.97, 1.03))


func _shine(_by: Player) -> void:
	if _busy:
		return
	_busy = true
	for i: int in 6:
		var tween := create_tween()
		tween.tween_property(_brush, "position", Vector3(0.42 + (0.05 if i % 2 == 0 else -0.05), 0.775, 0.02), 0.13)
		sound("jazz_back_polish", Vector3(0.42, 0.7, 0), -10.0, randf_range(0.9, 1.1))
		await tween.finished
	create_tween().tween_property(_brush, "position", Vector3(0.62, 0.45, 0.06), 0.3)
	say(SHINES[mini(shines, SHINES.size() - 1)])
	shines += 1
	_busy = false


func capture() -> Dictionary:
	return {"worn": worn, "shines": shines}


func restore(state: Dictionary) -> void:
	worn = bool(state.get("worn", false))
	shines = int(state.get("shines", 0))
	_show()
