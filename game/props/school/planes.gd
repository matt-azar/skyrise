extends Prop
## A stack of worksheets for folding into paper airplanes. A plane that lands
## and is not watched turns up beside the stack again.

const TRIM := 4.4 # Meters a second.
const GLIDE := 7.0

var best := 0.0

var _plane: Node3D
var _way := Vector3.ZERO
var _speed := 0.0
var _at := Vector3.ZERO
var _from := Vector3.ZERO
var _flying := false
var _landed := 0.0
var _lean := 0.0
var _home: Node3D


func _ready() -> void:
	remember()
	for i: int in 4:
		box(Vector3(0.21, 0.006, 0.27), Vector3(0, 0.003 + i * 0.006, 0), "#f3efe2 r0.9" if i % 2 else "#e9e2ee r0.9").rotation.y = sin(i * 4.0) * 0.12
	_home = pivot(Vector3(0.24, 0.035, 0.03))
	_home.rotation.y = 0.5
	part(SchoolPlane.mesh(), Vector3.ZERO, _home)
	_home.visible = false
	handle("Fold a paper airplane", Vector3(0.24, 0.1, 0.3), Vector3(0, 0.04, 0), func(player: Player) -> void: fold(player))
	handle("Take it back", Vector3(0.2, 0.1, 0.2), Vector3(0.24, 0.05, 0.03), func(player: Player) -> void:
		if _home.visible:
			_home.visible = false
			fold(player))


func capture() -> Variant:
	return best


func restore(state: Variant) -> void:
	best = float(state)


func fold(player: Player) -> void:
	var made := Held.new(&"school_plane", "Paper airplane", Vector3(0.1, 0.04, 0.2))
	Blocks.add_mesh(made, "Mesh", SchoolPlane.mesh(), Vector3(0, 0.03, 0))
	made.verb = "Throw"
	made.own_throw = true
	made.pose.origin = Vector3(0.17, -0.2, -0.45)
	made.on_use = throw
	Hands.of(player).take(made)
	sound("school_fold", Vector3.ZERO, -8.0)


func throw(player: Player) -> void:
	Hands.of(player).discard()
	if _plane == null:
		_plane = Node3D.new()
		_plane.top_level = true
		add_child(_plane)
		part(SchoolPlane.mesh(), Vector3.ZERO, _plane)
	var eye := player.camera.global_transform
	_at = eye * Vector3(0.1, -0.08, -0.45)
	_way = -eye.basis.z
	_from = _at
	_speed = 7.5
	_lean = randf_range(-0.12, 0.12)
	_flying = true
	_plane.visible = true
	_home.visible = false
	set_physics_process(true)
	Sounds.play(player, "school_throw", Vector3(0, 1.4, 0), -8.0)
	fact("school_plane")


func is_flying() -> bool:
	return _flying


func _physics_process(delta: float) -> void:
	if _plane == null or not _plane.visible:
		return
	if not _flying:
		_landed += delta
		if _landed > 4.0 and not SchoolKit.is_watched(self, _plane.global_position) and not SchoolKit.is_watched(self, _home.global_position):
			_plane.visible = false
			_home.visible = true
		return
	# Too fast it rises, too slow it dips, and it always leans a little.
	var climb := asin(clampf(_way.y, -1.0, 1.0))
	var heading := atan2(_way.x, _way.z)
	var lift := pow(_speed / TRIM, 2.0) * 9.8
	_speed = maxf(_speed - (9.8 * sin(climb) + lift / GLIDE) * delta, 0.8)
	climb = clampf(climb + (lift - 9.8 * cos(climb)) / _speed * delta * 0.55, -1.0, 0.9)
	heading += _lean * delta
	_way = Vector3(sin(heading) * cos(climb), sin(climb), cos(heading) * cos(climb))
	var next := _at + _way * _speed * delta
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(_at, next + _way * 0.08, 1))
	if not hit.is_empty():
		if (hit.normal as Vector3).y > 0.7:
			_land(hit.position)
			return
		_way = (_way.bounce(hit.normal) * 0.3 + Vector3.DOWN).normalized()
		_speed = 1.2
		next = _at
	_at = next
	_plane.global_transform = Transform3D(Basis.looking_at(_way, Vector3.UP.rotated(_way, -_lean * 3.0) if absf(_way.y) < 0.98 else Vector3.RIGHT), _at)


func _land(where: Vector3) -> void:
	_flying = false
	_landed = 0.0
	_way.y = 0.0
	_plane.global_transform = Transform3D(Basis.looking_at(_way.normalized() if _way.length() > 0.01 else Vector3.FORWARD), where + Vector3.UP * 0.03)
	var far := Vector2(where.x - _from.x, where.z - _from.z).length()
	var best_feet := roundi(best * 3.281)
	var record := "" if best <= 0.0 else " That is your best." if far > best else " Your best is %d feet." % best_feet
	Captions.say(self, "It flew %d feet.%s" % [roundi(far * 3.281), record])
	best = maxf(best, far)
