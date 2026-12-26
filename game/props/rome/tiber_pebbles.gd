extends Prop
## A heap of flat pebbles. One in the hand is thrown with F, and thrown low and level it skips.

const THROW := 9.5

var best := 0

var _flying: Array[Dictionary] = []


func _ready() -> void:
	handle("Take a flat pebble", Vector3(0.7, 0.35, 0.6), Vector3(0, 0.12, 0), _take)
	set_physics_process(false)
	remember()


func _take(player: Player) -> void:
	var held := Held.new(&"rome_tiber_pebble", "Pebble", Vector3(0.07, 0.025, 0.06))
	held.verb = "Throw it, low and level"
	held.own_throw = true
	held.mass = 0.1
	held.pose = Transform3D(Basis.IDENTITY, Vector3(0.18, -0.17, -0.38))
	_stone(held).position.y = 0.012
	held.on_use = _throw
	Hands.of(player).take(held)
	sound("rome_tiber_peg", Vector3.ZERO, -12.0, 1.4)


func _stone(parent: Node3D) -> MeshInstance3D:
	var made := ball(0.034, Vector3.ZERO, "#6f7378 r0.45", parent)
	made.scale = Vector3(1.0, 0.36, 0.82)
	return made


func _throw(player: Player) -> void:
	Hands.of(player).discard()
	var stone := _stone(self)
	stone.top_level = true
	stone.global_position = player.camera.global_position - player.camera.global_basis.z * 0.4 + Vector3.DOWN * 0.7 # Sidearm
	var speed := -player.camera.global_basis.z * THROW + Vector3.UP * 0.4
	_flying.append({"stone": stone, "speed": speed, "skips": 0, "time": 0.0})
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	var river := RomeTiberRiver.of(self)
	for flight: Dictionary in _flying.duplicate():
		var stone := flight.stone as MeshInstance3D
		var speed := flight.speed as Vector3
		speed.y -= 9.8 * delta
		var from := stone.global_position
		var to := from + speed * delta
		stone.rotate_y(delta * 20.0)
		flight.time = float(flight.time) + delta
		if river != null and to.y < river.surface() and river.is_water(to):
			var steep := -speed.y / maxf(Vector2(speed.x, speed.z).length(), 0.1)
			river.ring(to, 0.9)
			Sounds.play(river, "rome_tiber_plink", river.to_local(to), -2.0, randf_range(0.85, 1.2))
			if steep < 0.62 and Vector2(speed.x, speed.z).length() > 1.4:
				flight.skips = int(flight.skips) + 1
				speed = Vector3(speed.x * 0.68, minf(-speed.y * 0.55, 1.5), speed.z * 0.68)
				to.y = river.surface() + 0.01
			else:
				_sink(flight)
				continue
		elif float(flight.time) > 4.0 or _hits(from, to):
			_sink(flight)
			continue
		flight.speed = speed
		stone.global_position = to
	if _flying.is_empty():
		set_physics_process(false)


func _hits(from: Vector3, to: Vector3) -> bool:
	return not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1)).is_empty()


func _sink(flight: Dictionary) -> void:
	(flight.stone as Node).queue_free()
	_flying.erase(flight)
	var skips := int(flight.skips)
	if skips == 0:
		return
	var words := "%d skip%s." % [skips, "" if skips == 1 else "s"]
	if skips > best:
		best = skips
		words += " Your best." if skips > 1 else ""
	Captions.say(self, words)


func capture() -> Dictionary:
	return {"best": best}


func restore(state: Dictionary) -> void:
	best = int(state.get("best", best))
