extends Prop
## Steps full of plush animals. Whenever nobody is looking at them they all turn
## to face the player. They have never been seen to do it.

const Kit := preload("res://game/props/mall/east15/kit.gd")
const Plush := preload("res://game/props/mall/east15/plush.gd")

const ACROSS := 7
const STEPS := 4
const STEP := Vector2(0.26, 0.3) # Back and up.
const LOW := 0.32
const FRONT := 0.32
const WIDE := 2.4

var turns := 0 # How often they have moved, for tests.

var _many: Dictionary[String, MultiMesh] = {}
var _spots: Array[Array] = [] # Kind, number in its MultiMesh, place, yaw.
var _gone: Dictionary[int, bool] = {}
var _clock := 0.0


func _ready() -> void:
	Kit.gather(self)
	var counts: Dictionary[String, int] = {}
	for i: int in ACROSS * STEPS:
		var kind := Plush.KINDS[(i * 5 + i / ACROSS) % Plush.KINDS.size()]
		var row := i / ACROSS
		var x := (i % ACROSS - (ACROSS - 1) / 2.0) * WIDE / ACROSS + (0.05 if row % 2 else -0.05)
		_spots.append([kind, counts.get(kind, 0), Vector3(x, LOW + row * STEP.y, FRONT - row * STEP.x), 0.0])
		counts[kind] = counts.get(kind, 0) + 1
	for kind: String in counts:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = Plush.mesh(kind)
		many.instance_count = counts[kind]
		var shown := MultiMeshInstance3D.new()
		shown.multimesh = many
		shown.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		add_child(shown)
		_many[kind] = many
	for i: int in _spots.size():
		_spots[i][3] = sin(i * 12.9) * 0.35
		_place(i)
	handle("Take one", Vector3(WIDE, 1.5, 0.05), Vector3(0, 0.95, FRONT + 0.16), _take)


func _place(i: int) -> void:
	var spot := _spots[i]
	var big := 0.001 if _gone.has(i) else 1.05 + 0.1 * sin(i * 3.7)
	_many[spot[0]].set_instance_transform(spot[1], Transform3D(Basis(Vector3.UP, spot[3]).scaled(Vector3.ONE * big), spot[2]))


func _process(delta: float) -> void:
	_clock += delta
	if _clock < 0.2:
		return
	_clock = 0.0
	if Kit.near(self, 16.0) and not is_seen():
		face_player()


func is_seen() -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return true
	for x: float in [-1.3, -0.45, 0.45, 1.3]:
		for y: float in [0.3, 1.0, 1.65]:
			if camera.is_position_in_frustum(to_global(Vector3(x, y, 0.1))):
				return true
	return false


func face_player() -> void:
	var player := Kit.player(self)
	var eye := to_local(player.camera.global_position)
	var moved := false
	for i: int in _spots.size():
		var at: Vector3 = _spots[i][2]
		var yaw := atan2(eye.x - at.x, eye.z - at.z)
		if absf(angle_difference(yaw, _spots[i][3])) > 0.03:
			_spots[i][3] = yaw
			moved = true
			_place(i)
	if moved:
		turns += 1


func _take(player: Player) -> void:
	var back := Hands.of(player).item
	if back != null and String(back.id).begins_with("plush:"):
		var kind := String(back.id).get_slice(":", 1)
		for i: int in _gone.keys():
			if _spots[i][0] == kind:
				_gone.erase(i)
				_place(i)
				Hands.of(player).discard()
				sound("mall_toys_squeak", _spots[i][2], -16.0, 1.3)
				Captions.say(self, "The others make room.")
				return
	var from := to_local(player.camera.global_position)
	var way := (global_basis.inverse() * -player.camera.global_basis.z).normalized()
	var best := -1
	var nearest := INF
	for i: int in _spots.size():
		var middle: Vector3 = _spots[i][2] + Vector3.UP * 0.15
		var away := (middle - from).cross(way).length()
		if not _gone.has(i) and away < nearest:
			nearest = away
			best = i
	if best < 0:
		Captions.say(self, "You have all of them.")
		return
	_gone[best] = true
	_place(best)
	Hands.of(player).take(Plush.held(_spots[best][0]))
