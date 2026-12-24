class_name LibWallsGas
extends Prop
## Lights the gas brackets one by one ahead of whoever walks between the walls.
## However many burn, only the two nearest have a real light.

const AHEAD := 2.7
const BEHIND := 7.0
const LAMPS := 2

var _brackets: Array[LibWallsBracket] = []
var _lamps: Array[OmniLight3D] = []
var _on: Array[LibWallsBracket] = [null, null]


func _ready() -> void:
	for i: int in LAMPS:
		var made := lamp(Vector3.ZERO, Color("ffb565"), 0.0, 4.6)
		made.top_level = true
		made.hide()
		_lamps.append(made)
	FloorManager.when_complete(func() -> void:
		for node: Node in get_tree().get_nodes_in_group(LibWallsBracket.GROUP):
			_brackets.append(node as LibWallsBracket))
	var clock := Timer.new()
	clock.wait_time = 0.2
	clock.autostart = true
	clock.timeout.connect(_look)
	add_child(clock)
	set_process(false)


func _look() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or _brackets.is_empty():
		return
	var inside := LibWallsPassage.is_between(player.global_position, global_position.y)
	set_process(inside)
	if not inside:
		for i: int in LAMPS:
			_lamps[i].hide()
			_on[i] = null
	var at := player.global_position + Vector3.UP * 1.4
	var near: Array[LibWallsBracket] = []
	for bracket: LibWallsBracket in _brackets:
		var away := bracket.global_position.distance_to(at)
		if inside and away < AHEAD and not bracket.is_refused:
			if not bracket.lit and _can_see(at, bracket):
				bracket.light(true)
		elif away > BEHIND or not inside:
			bracket.is_refused = false
			if bracket.lit and (away > BEHIND * 1.6 or not _is_watched(bracket)):
				bracket.light(false)
		if bracket.lit and inside:
			near.append(bracket)
	near.sort_custom(func(a: LibWallsBracket, b: LibWallsBracket) -> bool: return a.global_position.distance_squared_to(at) < b.global_position.distance_squared_to(at))
	near.resize(mini(near.size(), LAMPS))
	for i: int in LAMPS: # Keep a lamp where it is while its bracket still counts.
		if _on[i] not in near:
			_on[i] = null
	for bracket: LibWallsBracket in near:
		if bracket not in _on:
			var free := _on.find(null)
			_on[free] = bracket
			_lamps[free].global_position = bracket.light_at()
			_lamps[free].light_energy = 0.0


func _process(delta: float) -> void:
	var time := Time.get_ticks_msec() / 1000.0
	for i: int in LAMPS:
		var wanted := 0.0 if _on[i] == null else 0.85 + 0.05 * sin(time * 11.0 + i * 2.0) + 0.03 * sin(time * 23.0 + i)
		_lamps[i].light_energy = move_toward(_lamps[i].light_energy, wanted, delta * 2.2)
		_lamps[i].visible = _lamps[i].light_energy > 0.01


## A bracket round the corner waits until the player gets there.
func _can_see(from: Vector3, bracket: LibWallsBracket) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, bracket.light_at(), 1)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	query.exclude = [player.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _is_watched(bracket: LibWallsBracket) -> bool:
	var library := Lanthorn.of(self)
	return library != null and library.is_watched(bracket.light_at())
