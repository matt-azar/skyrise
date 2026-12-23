extends Prop
## A garden hose on the wall. Take the nozzle, press F to spray, and hang it up
## again. The origin is on the wall, at the bracket.
##
## Things in the group "greenhouse_thirsty" that the water lands near get a call
## to their `water(player)`, if they have one.

const ID := &"greenhouse_hose"
const THIRSTY := &"greenhouse_thirsty"
const REACH := 10.0
const THROW := 3.4
const SPLASH := 0.8

var _handle: Interactable
var _nozzle: Held
var _spray: GPUParticles3D
var _hiss: AudioStreamPlayer3D
var _line: MeshInstance3D
var _reel: Node3D
var _taker: Player
var _on := false
var _since := 0.0
var _drawn_to := Vector3.INF


func _ready() -> void:
	_reel = Ironwork.model_in(self).find_child("garden_hose", true, false) as Node3D
	_handle = handle("Take the hose", Vector3(0.5, 0.58, 0.28), Vector3(0, -0.02, 0.14), func(player: Player) -> void:
		if _taker == null:
			_take(player)
		else:
			_hang_up())
	set_process(false)


func is_spraying() -> bool:
	return _on


func _take(player: Player) -> void:
	_taker = player
	_handle.prompt = "Hang up the hose"
	_nozzle = Held.new(ID, "Hose", Vector3(0.05, 0.05, 0.22))
	_nozzle.verb = "Spray"
	_nozzle.on_use = _toggle
	_nozzle.pose = Transform3D(Basis.from_euler(Vector3(0.12, 0.12, 0)), Vector3(0.21, -0.2, -0.42))
	var barrel := Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3.ZERO)
	var pieces: Array[Array] = [
		[Ironwork.spun([Vector2(0, -0.09), Vector2(0.014, -0.09), Vector2(0.016, -0.03), Vector2(0.02, -0.028), Vector2(0.02, 0.01), Vector2(0.013, 0.02), Vector2(0.011, 0.09), Vector2(0.017, 0.1), Vector2(0.017, 0.112), Vector2(0.008, 0.112), Vector2(0, 0.1)], Ironwork.BRASS), barrel],
		[Ironwork.rod(Vector3(0, 0, 0.08), Vector3(0.05, -0.16, 0.5), 0.012, "#2f5a30 r0.5"), Vector3.ZERO],
	]
	var body := MeshInstance3D.new()
	body.mesh = Ironwork.join(pieces, "hose nozzle")
	body.position.y = 0.025
	_nozzle.add_child(body)
	_spray = Ironwork.puffs(_nozzle, Vector3(0, 0.025, -0.13), 110, 0.55, 0.035, Color(0.82, 0.93, 1.0, 0.5))
	var how := _spray.process_material as ParticleProcessMaterial
	how.direction = Vector3(0, 0.12, -1)
	how.spread = 5.0
	how.initial_velocity_min = 5.5
	how.initial_velocity_max = 7.0
	_hiss = loop("loop_greenhouse_hose", Vector3.ZERO, -10.0, 12.0, _nozzle)
	Hands.of(player).take(_nozzle)
	sound("greenhouse_words_drawer", Vector3.ZERO, -14.0, 1.4)
	_reel.scale = Vector3(0.9, 0.9, 0.9)
	_line = part(ArrayMesh.new(), Vector3.ZERO)
	set_process(true)


func _toggle(_player: Player) -> void:
	_on = not _on
	_spray.emitting = _on
	_nozzle.verb = "Stop" if _on else "Spray"
	Hands.of(_taker).describe()
	if _on:
		_hiss.play()
	else:
		_hiss.stop()


## Puts the nozzle back, wherever it was left.
func _hang_up() -> void:
	set_process(false)
	_on = false
	if is_instance_valid(_nozzle):
		if is_instance_valid(_taker) and Hands.of(_taker).item == _nozzle:
			Hands.of(_taker).discard()
		else:
			var lying := _nozzle.get_parent()
			(lying if lying is Hands.Dropped else _nozzle).queue_free()
	_nozzle = null
	_taker = null
	_reel.scale = Vector3.ONE
	if _line != null:
		_line.queue_free()
		_line = null
	_drawn_to = Vector3.INF
	_handle.prompt = "Take the hose"
	sound("greenhouse_words_drawer", Vector3.ZERO, -14.0, 1.2)


func _process(delta: float) -> void:
	if not is_instance_valid(_nozzle) or not is_instance_valid(_taker):
		_hang_up()
		return
	if Hands.of(_taker).item != _nozzle: # Put down: it reels itself in.
		_hang_up()
		return
	var from := _taker.global_position
	if from.distance_to(global_position) > REACH:
		Captions.say(_taker, "The hose goes no farther. It goes home.")
		_hang_up()
		return
	if from.distance_to(_drawn_to) > 0.12:
		_drawn_to = from
		_draw_line(from)
	_since += delta
	if _on and _since > 0.4:
		_since = 0.0
		_wet()


## The hose along the ground, from the wall to the player's feet.
func _draw_line(feet: Vector3) -> void:
	var goal := to_local(feet)
	var ground := goal.y + 0.014
	var path := PackedVector3Array([Vector3(0.05, -0.2, 0.12), Vector3(0.06, (ground - 0.2) * 0.6, 0.16), Vector3(0.05, ground, 0.24)])
	var start := path[2]
	var away := Vector3(goal.x, ground, goal.z) - start
	var side := away.cross(Vector3.UP).normalized()
	for i: int in range(1, 11):
		var share := i / 10.0
		path.append(start + away * share + side * sin(share * TAU) * minf(away.length() * 0.1, 0.4))
	_line.mesh = Shapes.tube(path, 0.012, Blocks.material("#2f5a30 r0.5"), 6)


func _wet() -> void:
	var camera := _taker.camera
	var way := -camera.global_basis.z
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, camera.global_position + way * THROW, 1, [_taker.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var at: Vector3 = hit.position if not hit.is_empty() else camera.global_position + way * THROW
	for plant: Node in get_tree().get_nodes_in_group(THIRSTY):
		var spot := plant as Node3D
		if spot == null or spot.global_position.distance_to(at) > SPLASH + 0.3:
			continue
		if spot.has_method(&"water"):
			spot.call(&"water", _taker)
		elif spot.has_meta(GreenhouseCan.THIRSTY):
			(spot.get_meta(GreenhouseCan.THIRSTY) as Callable).call(_taker)


func _exit_tree() -> void:
	if _taker != null and is_instance_valid(_nozzle) and _nozzle.is_inside_tree():
		Hands.of(_taker).discard()
