class_name MobyTownIcicle
extends Prop
## Icicles low enough to break off. The origin is where they hang from.

const LONG: Array[float] = [0.17, 0.27, 0.22, 0.13]
const BACK_SECONDS := 90.0

var _ice: Array[MeshInstance3D] = []
var _handle: Interactable


func _ready() -> void:
	for i: int in LONG.size():
		_ice.append(part(_mesh(LONG[i]), Vector3((i - 1.5) * 0.055, 0, 0.01 * (i % 2))))
	_handle = handle("Break off an icicle", Vector3(0.28, 0.32, 0.1), Vector3(0, -0.15, 0), _take)
	Blocks.light_from_probes(self)


func _mesh(long: float) -> Mesh:
	return Shapes.lathe(PackedVector2Array([Vector2(0, -long), Vector2(0.006, -long * 0.6), Vector2(0.014, 0), Vector2(0, 0)]), Blocks.material("#a9bfca r0.1"), 7)


func _take(player: Player) -> void:
	var one := _ice.filter(func(ice: MeshInstance3D) -> bool: return ice.visible)
	if one.is_empty():
		return
	var ice: MeshInstance3D = one.back()
	ice.hide()
	_handle.enabled = one.size() > 1
	sound("moby_town_snap", ice.position, -5.0, randf_range(0.95, 1.1))
	var held := Held.new(&"icicle", "Icicle", Vector3(0.04, 0.04, 0.2))
	var shown := MeshInstance3D.new()
	shown.mesh = ice.mesh
	shown.rotation = Vector3(deg_to_rad(200), 0, deg_to_rad(18))
	held.add_child(shown)
	held.pose = Transform3D(Basis.IDENTITY, Vector3(0.17, -0.24, -0.42))
	PierFood.edible(held, "Suck on it", 4, "moby_town_sip", func(left: int) -> void:
		shown.scale = Vector3.ONE * (0.4 + left * 0.15)
		Captions.say(self, ["", "Most of the icicle has melted.", "It tastes a little of the roof.", "It is very cold."][left]))
	Hands.of(player).take(held)
	get_tree().create_timer(BACK_SECONDS, false).timeout.connect(func() -> void:
		if is_instance_valid(ice):
			ice.show()
			_handle.enabled = true)
