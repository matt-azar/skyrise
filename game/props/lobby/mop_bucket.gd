extends Prop
## A wringer bucket and its mop. Take the mop, dip it, and mop the floor.

const STROKES := 5
const DRY_SECONDS := 22.0

var _mop: Node3D
var _sheen: FloorSheen
var _water: MeshInstance3D


func _ready() -> void:
	part(Shapes.lathe(PackedVector2Array([Vector2(0.13, 0.08), Vector2(0.17, 0.1), Vector2(0.2, 0.38), Vector2(0.21, 0.385), Vector2(0.21, 0.4), Vector2(0.19, 0.4), Vector2(0.16, 0.11), Vector2(0, 0.11)]),
			Blocks.material("#c89a20 r0.45"), 24, Vector2(1.0, 1.25)), Vector3.ZERO)
	for x: float in [-0.1, 0.1]:
		for z: float in [-0.13, 0.13]:
			cylinder(0.03, 0.022, Vector3(x, 0.03, z), Lobby.BLACK).rotation.z = PI / 2.0
			cylinder(0.008, 0.05, Vector3(x, 0.07, z), Lobby.STEEL)
	rounded(Vector3(0.3, 0.12, 0.16), 0.015, Vector3(0, 0.44, -0.13), Lobby.STEEL) # Wringer.
	tube([Vector3(0.15, 0.46, -0.13), Vector3(0.19, 0.55, -0.13), Vector3(0.19, 0.78, -0.18)], 0.009, Lobby.STEEL)
	Lobby.merge(self)
	_water = part(Shapes.lathe(PackedVector2Array([Vector2(0.175, 0), Vector2(0, 0.001)]), Blocks.material("#4a5a58 r0.03"), 20, Vector2(1.0, 1.25)), Vector3(0, 0.3, 0))
	_mop = pivot(Vector3(-0.02, 0.2, 0.06))
	_mop.rotation = Vector3(-0.16, 0, 0.1)
	_mop_parts(_mop)
	handle("Use mop and bucket", Vector3(0.48, 0.75, 0.56), Vector3(0, 0.38, 0), _use)
	handle("Use mop and bucket", Vector3(0.14, 0.8, 0.14), Vector3(-0.1, 1.1, -0.06), _use)


func _mop_parts(parent: Node3D) -> void:
	cylinder(0.0125, 1.25, Vector3(0, 0.75, 0), "#a07c4c r0.6", parent)
	rounded(Vector3(0.13, 0.05, 0.03), 0.01, Vector3(0, 0.14, 0), Lobby.STEEL, parent)
	for i: int in 14:
		var way := Vector3(sin(i * 2.4), 0, cos(i * 2.4))
		var x := i % 7 - 3
		tube([Vector3(x * 0.016, 0.14, 0), Vector3(x * 0.018, 0.08, 0) + way * 0.03, Vector3(x * 0.02, 0.005, 0) + way * (0.07 + 0.01 * (i % 3))], 0.0085, "#d4cdb8 r1", parent)
	Lobby.merge(parent)


## Takes the mop, wets it when it is dry, or puts it back.
func _use(player: Player) -> void:
	var hands := Hands.of(player)
	if hands.item != null and hands.item.id == &"mop":
		if int(hands.item.data.wet) < STROKES:
			hands.item.data.wet = STROKES
			sound("mop_dip", Vector3(0, 0.3, 0), -5.0)
			Captions.say(self, "The mop is wet.")
			var dunk := create_tween()
			dunk.tween_property(_water, "position:y", 0.315, 0.15)
			dunk.tween_property(_water, "position:y", 0.3, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		else:
			hands.discard()
			_mop.show()
			sound("mop_dip", Vector3(0, 0.3, 0), -12.0, 0.8)
		return
	if not _mop.visible: # Left lying somewhere.
		Captions.say(self, "The mop is not in the bucket.")
		return
	_mop.hide()
	sound("mop_dip", Vector3(0, 0.3, 0), -10.0, 1.2)
	var held := Held.new(&"mop", "Mop", Vector3(0.14, 0.12, 0.14))
	_mop_parts(held)
	held.data["wet"] = STROKES
	held.verb = "Mop"
	held.pose = Transform3D(Basis.from_euler(Vector3(1.05, 0.22, 0.0)), Vector3(0.04, -0.82, -1.3))
	held.mass = 1.2
	held.on_use = _stroke.bind(held)
	hands.take(held)


func _stroke(by: Player, held: Held) -> void:
	if held.data.get("busy", false):
		return
	if int(held.data.wet) <= 0:
		Captions.say(by, "The mop is dry. Dip it in the bucket.")
		return
	held.data["busy"] = true
	Sounds.play(by, "mop_swish", Vector3.ZERO, -4.0, randf_range(0.92, 1.08))
	if _is_floor(by, by.global_position + Basis(Vector3.UP, by.yaw) * Vector3(0, 0, -1.15)):
		held.data.wet = int(held.data.wet) - 1
		if _sheen == null:
			_sheen = FloorSheen.on_floor(self, Color(0.42, 0.45, 0.47), DRY_SECONDS, 0.6)
		for i: int in 7: # An arc, as an arm swings.
			var way := Basis(Vector3.UP, by.yaw + lerpf(-0.42, 0.42, i / 6.0)) * Vector3.FORWARD
			_sheen.add(by.global_position + way * 0.95 + Vector3.UP * 0.005, by.global_position + way * 1.35 + Vector3.UP * 0.005, i > 0, minf(minf(i, 6 - i) / 1.5, 1.0))
	var rest := held.rotation.y
	var swing := held.create_tween().set_trans(Tween.TRANS_SINE)
	swing.tween_property(held, "rotation:y", rest + 0.35, 0.16)
	swing.tween_property(held, "rotation:y", rest - 0.35, 0.36)
	swing.tween_property(held, "rotation:y", rest, 0.18)
	swing.tween_callback(func() -> void: held.data.erase("busy"))


func _is_floor(by: Player, at: Vector3) -> bool:
	var chest := by.global_position + Vector3.UP * 0.9
	var hit := by.get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(chest, at + (at - chest) * 0.1, 1, [by.get_rid()]))
	return not hit.is_empty() and (hit.normal as Vector3).y > 0.9 and absf(hit.position.y - by.global_position.y) < 0.08
