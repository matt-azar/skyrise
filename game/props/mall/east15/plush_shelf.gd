extends Prop
## Steps full of plush animals. Each can be taken and put back.

const Kit := preload("res://game/props/mall/east15/kit.gd")
const Plush := preload("res://game/props/mall/east15/plush.gd")

const ACROSS := 7
const STEPS := 4
const STEP := Vector2(0.26, 0.3) # Back and up.
const LOW := 0.32
const FRONT := 0.32
const WIDE := 2.4

var _many: Dictionary[String, MultiMesh] = {}
var _spots: Array[Array] = [] # Kind, number in its MultiMesh, place, yaw.
var _gone: Dictionary[int, bool] = {}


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
		Captions.say(self, "There are none left.")
		return
	_gone[best] = true
	_place(best)
	Hands.of(player).take(Plush.held(_spots[best][0]))
