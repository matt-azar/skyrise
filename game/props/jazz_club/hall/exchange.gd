class_name LullHallExchange
extends Prop
## The board behind the hostess stand: a lamp for each table's telephone. It keeps
## the calls that wait for the player, and carries the hall's one live table light to whichever
## lit lamp is nearest.

const GROUP := &"jazz_hall_exchange"
const CALLERS: Array[String] = ["call_bar", "call_dolly", "call_gus"]
const RAID := "call_raid"
const WARNING := 5.0 # Seconds from the lever to the call about it, when the lights are up.
const EARSHOT := 14.0 # The lever is at the bar, some way from the tables.
const LIGHT := 0.9

var _lamps: Array[MeshInstance3D] = []
var _tables: Array[LullHallTable] = []
var _light: OmniLight3D
var _at: LullHallTable
var _greeted := false
var _apart: Dictionary = {} # Stands in for the club's memory where there is no club.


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
	watch.timeout.connect(_look)
	add_child(watch)
	FloorManager.when_complete(func() -> void:
		for node: Node in get_tree().get_nodes_in_group(LullHallTable.GROUP):
			_tables.append(node as LullHallTable))
	var club := Lull.of(self)
	if club != null:
		club.raided.connect(func(hiding: bool) -> void:
			if hiding and club._throwing: # Not when a save is loaded.
				get_tree().create_timer(WARNING, false).timeout.connect(_warn))


## True the first time somebody picks up, when the operator explains herself.
func greet() -> bool:
	var first := not _greeted
	_greeted = true
	return first


func show_call(number: int, on: bool) -> void:
	_lamps[number - 1].material_override = Blocks.material(LullHallTable.JEWEL_ON) if on else null


## Who waits on the line for whoever picks up, or "". Each says it once.
func next_caller(hiding: bool) -> String:
	var heard := _heard()
	var waits: Array[String] = CALLERS
	if hiding:
		waits = [RAID]
	for line: String in waits:
		if not heard.has(line):
			heard.append(line)
			return line
	return ""


func note_heard(line: String) -> void:
	if not _heard().has(line):
		_heard().append(line)


func _heard() -> Array:
	var club := Lull.of(self)
	var memory := club.memory if club != null else _apart
	if not memory.has("hall_calls"):
		memory["hall_calls"] = []
	return memory["hall_calls"]


## The first time the player hides the club, the nearest telephone rings.
func _warn() -> void:
	var club := Lull.of(self)
	var nearest := _nearest(false, EARSHOT)
	if club == null or not club.hiding or nearest == null or _heard().has(RAID) or club.memory.has("hall_raid_rang"):
		return
	club.memory["hall_raid_rang"] = true
	nearest.ring(RAID)


func _look() -> void:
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


func _nearest(only_lit: bool, within := 9.0) -> LullHallTable:
	var player := _player()
	var best: LullHallTable = null
	var least := within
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
