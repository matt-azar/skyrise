class_name DeepPebbles
extends Prop
## A heap of flat stones to skip across the water. F throws: flat and level goes
## farthest. The best run is chalked on the slate behind the heap.

const ID := &"deep_stone"
const SPEED := 11.0

var best := 0
var _slate: Label3D


func _ready() -> void:
	remember()
	for i: int in 22:
		var turn := i * 2.4
		var out := sqrt(i / 22.0) * 0.32
		var stone := part(Shapes.sphere(Vector3(0.13, 0.035, 0.1), Blocks.material("#3d4142 r0.45" if i % 3 else "#55534c r0.5"), 9),
				Vector3(cos(turn) * out, 0.02 + 0.1 * (1.0 - out / 0.32), sin(turn) * out))
		stone.rotation = Vector3(sin(turn) * 0.3, turn, cos(turn) * 0.3)
	handle("Take a flat stone", Vector3(0.8, 0.35, 0.8), Vector3(0, 0.15, 0), _on_used)
	box(Vector3(0.5, 0.36, 0.02), Vector3(0, 0.62, -0.42), "#1d2422 r0.7")
	box(Vector3(0.56, 0.42, 0.012), Vector3(0, 0.62, -0.43), "deep_wood_own")
	_slate = words("", 0.07, Vector3(0, 0.62, -0.405), Color("d9d8cc"), "hand")
	_show()


func _on_used(player: Player) -> void:
	var item := Held.new(ID, "Flat stone", Vector3(0.1, 0.03, 0.08))
	item.verb = "Skip it"
	item.own_throw = true
	var mesh := MeshInstance3D.new()
	mesh.mesh = Shapes.sphere(Vector3(0.1, 0.028, 0.08), Blocks.material("#3d4142 r0.45"), 10)
	mesh.position.y = 0.014
	item.add_child(mesh)
	item.on_use = _throw
	Hands.of(player).take(item)
	sound("deep_tap", Vector3.ZERO, -12.0)


func _throw(player: Player) -> void:
	Hands.of(player).discard()
	var stone := Skipper.new()
	stone.home = self
	var way := -player.camera.global_basis.z
	stone.velocity = way * SPEED + Vector3.UP * 0.4
	FloorManager.containing(self).floor_root.add_child(stone)
	stone.global_position = player.camera.global_position + way * 0.4 - Vector3.UP * 0.25
	Sounds.play(player, "deep_throw", Vector3.UP, -14.0)


func landed(skips: int) -> void:
	if not is_inside_tree():
		return
	if skips > best:
		best = skips
		_show()
		Captions.say(self, "%d skips, your best so far." % skips if skips > 1 else "1 skip.")
	else:
		Captions.say(self, "%d skip%s." % [skips, "" if skips == 1 else "s"] if skips > 0 else "It sank. Throw it flatter.")
	DeepWaters.of(self).note("skips", best)


func _show() -> void:
	_slate.text = "FLAT ONES\nbest: %d\nH.: 14" % best


func capture() -> Dictionary:
	return {"best": best}


func restore(state: Dictionary) -> void:
	best = int(state.best)
	_show()


class Skipper extends Node3D:
	var velocity := Vector3.ZERO
	var home: DeepPebbles
	var skips := 0
	var _age := 0.0

	func _ready() -> void:
		var mesh := MeshInstance3D.new()
		mesh.mesh = Shapes.sphere(Vector3(0.1, 0.028, 0.08), Blocks.material("#3d4142 r0.45"), 8)
		mesh.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		add_child(mesh)

	func _physics_process(delta: float) -> void:
		_age += delta
		rotation.y += delta * 22.0
		velocity.y -= 9.8 * delta
		var next := global_position + velocity * delta
		var waters := DeepWaters.of(self)
		var level := waters.global_position.y + waters.level_at(Vector2(next.x, next.z))
		if velocity.y < 0.0 and not is_nan(level) and next.y <= level and global_position.y > level - 0.05:
			waters.ripple(Vector2(next.x, next.z), 1.1)
			var flat := Vector2(velocity.x, velocity.z).length()
			if flat > 2.4 and -velocity.y < flat * 0.75:
				skips += 1
				Sounds.play(waters, "deep_skip", waters.to_local(next), -6.0, 0.9 + skips * 0.05)
				var kept := 0.93 + velocity.y / flat * 0.3 # A steep stone loses more.
				velocity = Vector3(velocity.x * kept, maxf(-velocity.y * 0.62, 1.0), velocity.z * kept)
				next.y = level + 0.01
			else:
				Sounds.play(waters, "deep_plop", waters.to_local(next), -6.0)
				_end()
				return
		else:
			var query := PhysicsRayQueryParameters3D.create(global_position, next, 1)
			var hit := get_world_3d().direct_space_state.intersect_ray(query)
			if not hit.is_empty():
				Sounds.play(waters, "deep_tap", waters.to_local(hit.position), -4.0)
				velocity = velocity.bounce(hit.normal) * 0.4
				next = hit.position + hit.normal * 0.03
				if velocity.length() < 0.8:
					_end()
					return
		global_position = next
		if _age > 8.0:
			_end()

	func _end() -> void:
		set_physics_process(false)
		if is_instance_valid(home):
			home.landed(skips)
		create_tween().tween_callback(queue_free).set_delay(0.1)
