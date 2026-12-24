class_name LullHallExchange
extends Prop
## The board behind the hostess stand: a lamp for each table's telephone. It also puts calls
## through to the player now and then, and carries the hall's one live table light to whichever
## lit lamp is nearest.

const GROUP := &"jazz_hall_exchange"
const CALLERS: Array[String] = ["call_hat", "call_bar", "call_dolly", "call_gus", "call_slow"]
const QUIET_SECONDS := 150.0
const NEAR := 2.4
const LIGHT := 0.9

var _lamps: Array[MeshInstance3D] = []
var _tables: Array[LullHallTable] = []
var _light: OmniLight3D
var _at: LullHallTable
var _greeted := false
var _until_call := QUIET_SECONDS * 0.4
var _heard: Array[String] = []


static func of(node: Node) -> LullHallExchange:
	return node.get_tree().get_first_node_in_group(GROUP) as LullHallExchange if node.is_inside_tree() else null


func _ready() -> void:
	add_to_group(GROUP)
	for i: int in 12:
		@warning_ignore("integer_division")
		var at := Vector3(-0.2 + (i % 6) * 0.08, 0.28 - (i / 6) * 0.14, 0.06)
		part(LullHallPrint.sheet(str(i + 1), Vector2(0.044, 0.044), [Transform3D.IDENTITY], true), at + Vector3(0, -0.05, 0))
		_lamps.append(part(BarMesh.shared("jazz_hall_board_lamp", func() -> Mesh: return Shapes.sphere(Vector3(0.026, 0.026, 0.016), Blocks.material(LullHallTable.JEWEL_OFF), 10)), at))
	_light = lamp(Vector3.ZERO, Color("ffa884"), 0.0, 2.6)
	_light.top_level = true
	_light.visible = false
	var watch := Timer.new()
	watch.wait_time = 0.25
	watch.autostart = true
	watch.timeout.connect(_look.bind(0.25))
	add_child(watch)
	FloorManager.when_complete(func() -> void:
		for node: Node in get_tree().get_nodes_in_group(LullHallTable.GROUP):
			_tables.append(node as LullHallTable))


## True the first time somebody picks up, when the operator explains herself.
func greet() -> bool:
	var first := not _greeted
	_greeted = true
	return first


func show_call(number: int, on: bool) -> void:
	_lamps[number - 1].material_override = Blocks.material(LullHallTable.JEWEL_ON) if on else null


## Rings the table nearest the player, with a caller they haven't heard yet.
func call_player() -> void:
	var nearest := _nearest(false)
	if nearest == null:
		return
	var club := Lull.of(self)
	if club != null and club.hiding:
		nearest.ring("call_raid")
		return
	if _heard.size() >= CALLERS.size():
		_heard.clear()
	var line: String = CALLERS.filter(func(one: String) -> bool: return not _heard.has(one)).pick_random()
	_heard.append(line)
	nearest.ring(line, 6)


func _look(delta: float) -> void:
	var player := _player()
	if player == null:
		return
	var nearest := _nearest(true)
	if nearest != _at:
		_at = nearest
		var tween := create_tween()
		if _light.visible:
			tween.tween_property(_light, "light_energy", 0.0, 0.15)
		if nearest == null:
			tween.tween_callback(_light.hide)
		else:
			tween.tween_callback(func() -> void:
				_light.global_position = nearest.to_global(LullHallTable.LAMP_AT + Vector3(0, 0.16, 0))
				_light.visible = true)
			tween.tween_property(_light, "light_energy", LIGHT, 0.25)
	_until_call -= delta
	if _until_call > 0.0 or player.station != null:
		return
	var close := _nearest(false)
	if close != null and close.global_position.distance_to(player.global_position) < NEAR:
		_until_call = QUIET_SECONDS * randf_range(0.8, 1.6)
		call_player()


func _nearest(only_lit: bool) -> LullHallTable:
	var player := _player()
	var best: LullHallTable = null
	var least := 9.0
	for table: LullHallTable in _tables:
		if player == null or (only_lit and not table.shines()):
			continue
		var far := table.global_position.distance_to(player.global_position)
		if far < least:
			least = far
			best = table
	return best


func _player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player
