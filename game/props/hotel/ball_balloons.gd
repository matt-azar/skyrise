class_name HotelBallBalloons
extends Prop
## Balloons left from the party. The ones on the floor roll away from feet, and
## any of them can be popped. New ones turn up when nobody has looked for a while.

const COLORS: Array[String] = ["#c8a04a r0.25 m0.3", "#8a1c2a r0.2", "#1f5a46 r0.2", "#ece2cc r0.2"]

@export var on_floor := 6
@export var on_ceiling := 7
@export var reach_x := 3.0 ## Half the space they keep to.
@export var reach_z := 2.0
@export var ceiling := 3.7

var reach := Vector2.ZERO

var _all: Array[Node3D] = []
var _speeds: Array[Vector3] = []
var _clock := 0.0


func _ready() -> void:
	reach = Vector2(reach_x, reach_z)
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(name)
	for i: int in on_floor + on_ceiling:
		var high := i >= on_floor
		var size := dice.randf_range(0.13, 0.17)
		var at := Vector3(dice.randf_range(-reach.x, reach.x), ceiling - size * 1.15 if high else size * 1.1, dice.randf_range(-reach.y, reach.y))
		var balloon := pivot(at)
		var paint := COLORS[dice.randi() % COLORS.size()]
		lathe([Vector2(0.0001, -size * 1.25), Vector2(size * 0.12, -size * 1.2), Vector2(size * 0.5, -size * 0.85), Vector2(size * 0.9, -size * 0.3), Vector2(size, size * 0.15), Vector2(size * 0.8, size * 0.7), Vector2(size * 0.4, size), Vector2(0.0001, size * 1.08)], Vector3.ZERO, paint, balloon)
		if high:
			var curl: Array[Vector3] = []
			for j: int in 12:
				curl.append(Vector3(sin(j * 0.9) * 0.02, -size * 1.2 - j * 0.1, cos(j * 0.9) * 0.02))
			tube(curl, 0.0022, "#d8c088 r0.4", balloon)
		else:
			balloon.rotation = Vector3(dice.randf_range(0.8, 1.8), dice.randf() * TAU, 0)
		balloon.set_meta(&"size", size)
		handle("Pop the balloon", Vector3.ONE * size * 1.9 + (Vector3(0, 0.9, 0) if high else Vector3.ZERO), Vector3(0, -0.45 if high else 0.0, 0), func(_player: Player) -> void: pop(i), balloon)
		_all.append(balloon)
		_speeds.append(Vector3.ZERO)


func left() -> int:
	return _all.filter(func(balloon: Node3D) -> bool: return balloon.visible).size()


func pop(which: int) -> void:
	var balloon := _all[which]
	if not balloon.visible:
		return
	balloon.visible = false
	for handle_: Node in balloon.find_children("*", "Interactable", true, false):
		(handle_ as Interactable).collision_layer = 0
	sound("hotel_balloon_pop", balloon.position, 0.0, randf_range(0.9, 1.15))
	for i: int in 5: # Scraps.
		var scrap := box(Vector3(0.03, 0.002, 0.02), balloon.position, "#8a1c2a r0.3")
		var fall := create_tween()
		fall.tween_property(scrap, "position", Vector3(balloon.position.x + randf_range(-0.4, 0.4), 0.004, balloon.position.z + randf_range(-0.4, 0.4)), 0.5 + randf() * 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.tween_interval(20.0)
		fall.tween_callback(scrap.queue_free)
	get_tree().create_timer(120.0, false).timeout.connect(_come_back.bind(which))


func _come_back(which: int) -> void:
	var hotel := Hotel.of(self)
	if hotel != null and hotel.is_watched(_all[which].global_position):
		get_tree().create_timer(10.0, false).timeout.connect(_come_back.bind(which))
		return
	_all[which].visible = true
	for handle_: Node in _all[which].find_children("*", "Interactable", true, false):
		(handle_ as Interactable).collision_layer = Interactable.LAYER


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var feet := to_local(player.global_position)
	if feet.length() > 13.0 or absf(feet.y) > 1.5:
		return
	_clock += delta
	for i: int in _all.size():
		var balloon := _all[i]
		if not balloon.visible:
			continue
		var size: float = balloon.get_meta(&"size")
		if i >= on_floor:
			balloon.position.y = ceiling - size * 1.12 - 0.012 * (1.0 + sin(_clock * 0.8 + i))
			balloon.rotation.x = sin(_clock * 0.5 + i * 2.0) * 0.05
			continue
		var away := Vector3(balloon.position.x - feet.x, 0, balloon.position.z - feet.z)
		if away.length() < 0.55:
			_speeds[i] += away.normalized() * (0.55 - away.length()) * 22.0 * delta + Vector3(0, delta * 3.0, 0)
		_speeds[i] += Vector3(sin(_clock * 0.3 + i), 0, cos(_clock * 0.23 + i * 2.0)) * 0.03 * delta
		_speeds[i].y -= 0.9 * delta
		_speeds[i] *= exp(-1.1 * delta)
		balloon.position += _speeds[i] * delta
		balloon.rotate(Vector3(_speeds[i].z, 0, -_speeds[i].x).normalized() if _speeds[i].length() > 0.01 else Vector3.UP, Vector2(_speeds[i].x, _speeds[i].z).length() * delta * 4.0)
		if balloon.position.y < size * 1.05:
			balloon.position.y = size * 1.05
			_speeds[i].y = absf(_speeds[i].y) * 0.5
		for axis: int in [0, 2]:
			var most := reach.x if axis == 0 else reach.y
			if absf(balloon.position[axis]) > most:
				balloon.position[axis] = signf(balloon.position[axis]) * most
				_speeds[i][axis] *= -0.6
