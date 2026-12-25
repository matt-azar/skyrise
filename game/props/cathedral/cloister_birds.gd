class_name CathedralCloisterBirds
extends Prop
## Three small birds. They keep their distance, unless there are crumbs. The origin is the well's foot.

const PERCHES: Array[Vector3] = [Vector3(0, 2.37, -0.5), Vector3(0, 2.37, 0.35), Vector3(-1.55, 3.29, 1.6), Vector3(1.6, 3.27, -1.2), Vector3(0.7, 3.24, -6.0), Vector3(-1.55, 3.29, 4.2), Vector3(0.55, 0.05, -3.0), Vector3(-0.7, 0.05, -4.7), Vector3(1.6, 3.27, 3.3)]
const SHY := 2.4

var _birds: Array[Bird] = []
var _sing := 3.0


class Bird extends Node3D:
	var still: MeshInstance3D
	var wings: MeshInstance3D
	var perch := 0
	var wait := 1.0
	var flying := false
	var eating := 0.0


func _ready() -> void:
	add_to_group(&"cathedral_birds")
	for i: int in 3:
		var bird := Bird.new()
		add_child(bird)
		bird.still = CathedralCloister.grow(bird, "bird")
		bird.wings = CathedralCloister.grow(bird, "bird_flying")
		bird.wings.hide()
		bird.perch = [0, 3, 6][i]
		bird.position = PERCHES[bird.perch]
		bird.rotation.y = i * 2.0
		bird.wait = 1.0 + i
		_birds.append(bird)


## Scatters crumbs at a point in the world. The birds come down to it.
func feed(at: Vector3) -> void:
	var here := to_local(at)
	for i: int in _birds.size():
		var a := i * 2.2
		_fly(_birds[i], here + Vector3(cos(a), 0, sin(a)) * 0.22, 0.4 + i * 0.35)
		_birds[i].eating = 9.0
		_birds[i].perch = -1


func _process(delta: float) -> void:
	if not CathedralCloister.near(self, 11.0):
		return
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	var feet := to_local(player.global_position)
	_sing -= delta
	if _sing < 0.0:
		_sing = randf_range(4.0, 11.0)
		sound("cathedral_cloister_chirp_%d" % randi_range(0, 2), _birds[randi() % 3].position, -13.0, randf_range(0.94, 1.08))
	for bird: Bird in _birds:
		if bird.flying:
			bird.wings.scale = Vector3(1, 1.0 + 2.2 * sin(Time.get_ticks_msec() * 0.045), 1)
			continue
		bird.wait -= delta
		if bird.eating > 0.0:
			bird.eating -= delta
			bird.still.rotation.x = maxf(sin(bird.eating * 7.0), 0.0) * 0.7
			if bird.eating <= 0.0:
				bird.still.rotation.x = 0.0
				_away(bird, feet)
		elif Vector2(bird.position.x - feet.x, bird.position.z - feet.z).length() < SHY and bird.position.y - feet.y < 2.0:
			_away(bird, feet)
		elif bird.wait < 0.0: # Hop round, or go somewhere else.
			bird.wait = randf_range(1.5, 5.0)
			if randf() < 0.2:
				_away(bird, feet)
			else:
				var hop := bird.create_tween()
				hop.tween_property(bird.still, ^"position:y", 0.035, 0.07)
				hop.parallel().tween_property(bird, ^"rotation:y", bird.rotation.y + randf_range(-1.2, 1.2), 0.14)
				hop.tween_property(bird.still, ^"position:y", 0.0, 0.07)


func _away(bird: Bird, feet: Vector3) -> void:
	var taken: Array = _birds.map(func(other: Bird) -> int: return other.perch)
	var free: Array = range(PERCHES.size()).filter(func(i: int) -> bool:
		return not taken.has(i) and (PERCHES[i].y > 1.0 or Vector2(PERCHES[i].x - feet.x, PERCHES[i].z - feet.z).length() > SHY + 0.8))
	if free.is_empty():
		return
	bird.perch = free.pick_random()
	_fly(bird, PERCHES[bird.perch], 0.0)


func _fly(bird: Bird, to: Vector3, after: float) -> void:
	bird.flying = true
	await get_tree().create_timer(after + 0.01, false).timeout
	bird.still.hide()
	bird.still.rotation.x = 0.0
	bird.wings.show()
	sound("cathedral_cloister_flutter", bird.position, -12.0, randf_range(0.9, 1.15))
	var from := bird.position
	var way := to - from
	bird.rotation.y = atan2(way.x, way.z)
	var over := maxf(from.y, to.y) + 0.35
	var trip := bird.create_tween()
	trip.tween_method(func(t: float) -> void:
		var flat := from.lerp(to, t)
		flat.y = lerpf(lerpf(from.y, over, t), lerpf(over, to.y, t), t)
		bird.position = flat, 0.0, 1.0, clampf(way.length() / 3.2, 0.5, 2.0)).set_trans(Tween.TRANS_SINE)
	await trip.finished
	bird.wings.hide()
	bird.still.show()
	bird.flying = false
	bird.wait = randf_range(1.0, 3.0)
