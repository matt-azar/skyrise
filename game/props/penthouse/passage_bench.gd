extends Prop
## A bench whose seat lifts. There is an umbrella in it.

var is_open := false

var _lid: Node3D
var _lifter: Interactable
var _umbrella: Node3D
var _take: Interactable


func _ready() -> void:
	remember()
	_lid = pivot(Vector3(0, 0.42, -0.2))
	rounded(Vector3(1.36, 0.03, 0.44), 0.01, Vector3(0, 0.015, 0.22), "pent_walnut", _lid)
	for i: int in 3:
		rounded(Vector3(0.44, 0.06, 0.41), 0.025, Vector3((i - 1) * 0.448, 0.055, 0.215), "pent_velvet", _lid)
	rounded(Vector3(0.16, 0.022, 0.02), 0.008, Vector3(0, 0.014, 0.445), "pent_brass", _lid)
	_lifter = handle("", Vector3(0.5, 0.09, 0.08), Vector3(0, 0.02, 0.45), func(_player: Player) -> void: _swing(not is_open), _lid)
	_umbrella = pivot(Vector3(0, 0.12, 0.02))
	_umbrella.rotation = Vector3(0, 0.12, PI / 2.0)
	Umbrella.shape(_umbrella, false)
	_take = handle("Take the umbrella", Vector3(0.95, 0.12, 0.2), Vector3(0, 0.36, 0.02), _on_take)
	_swing(false, true)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_swing(bool(state), true)


func _swing(now: bool, instant := false) -> void:
	is_open = now
	_lifter.prompt = "Close the bench" if now else "Lift the seat"
	_take.enabled = now and _umbrella.visible
	for seat: Node in find_children("*", "Seat", false, false):
		(seat as Seat).enabled = not now
	var turn := -1.35 if now else 0.0
	if instant:
		_lid.rotation.x = turn
		return
	sound("door_open" if now else "door_close", Vector3(0, 0.4, 0), -14.0, 1.5)
	create_tween().tween_property(_lid, "rotation:x", turn, 0.55).set_trans(Tween.TRANS_SINE)


func _on_take(player: Player) -> void:
	_umbrella.hide()
	_take.enabled = false
	Hands.of(player).take(Umbrella.new())


## Opens indoors, whatever people say about that.
class Umbrella extends Held:
	var _folded := Transform3D(Basis(Vector3(0.12, 0.98, -0.15).normalized(), 0.4) * Basis(Vector3.RIGHT, -0.5), Vector3(0.24, -0.45, -0.55))
	var _raised := Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(0.2, -0.42, -0.34))

	var _open := false

	func _init() -> void:
		super(&"umbrella", "Umbrella", Vector3(0.1, 0.9, 0.1))
		verb = "Open"
		pose = _folded
		on_use = _toggle
		shape(self, false)

	func _toggle(player: Player) -> void:
		_open = not _open
		for part: Node in get_children():
			part.queue_free()
		shape(self, _open)
		Blocks.light_from_probes(self)
		pose = _raised if _open else _folded
		transform = pose
		verb = "Close" if _open else "Open"
		Sounds.play(self, "penthouse_library_umbrella", Vector3.ZERO, -6.0, 1.0 if _open else 1.2)
		Hands.of(player).describe()

	static func shape(parent: Node3D, open: bool) -> void:
		var pole := "pent_brass"
		_add(parent, Shapes.tube(PackedVector3Array([Vector3(0, 0.02, 0.05), Vector3(0, 0.0, 0.03), Vector3(0, 0.005, 0.008), Vector3(0, 0.04, 0), Vector3(0, 0.16, 0)]), 0.011, Blocks.material("pent_walnut")))
		_add(parent, Shapes.tube(PackedVector3Array([Vector3(0, 0.15, 0), Vector3(0, 0.88, 0)]), 0.005, Blocks.material(pole)))
		var cloth := StandardMaterial3D.new()
		cloth.albedo_color = Color("16201f")
		cloth.roughness = 0.8
		cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
		var outline := PackedVector2Array([Vector2(0.52, 0.6), Vector2(0.46, 0.7), Vector2(0.32, 0.79), Vector2(0.16, 0.84), Vector2(0.006, 0.86)]) if open \
				else PackedVector2Array([Vector2(0.008, 0.2), Vector2(0.028, 0.26), Vector2(0.036, 0.45), Vector2(0.022, 0.7), Vector2(0.006, 0.84)])
		_add(parent, Shapes.lathe(outline, cloth, 8))

	static func _add(parent: Node3D, mesh: Mesh) -> void:
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		parent.add_child(node)
