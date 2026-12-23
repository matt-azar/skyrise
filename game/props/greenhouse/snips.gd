class_name GreenhouseSnips
extends GreenhouseToolPlace
## Flower snips on a small board, in front of their own painted shadow.

const STEEL := "#b9bec2 r0.25 m0.9"
const GRIP := "#3f6b5c r0.45 m0.35"


func _ready() -> void:
	keep(make(), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 1.36, 0.036)), Vector3(0.2, 0.28, 0.08), Vector3(0, 1.36, 0.06))


## The blades point along -Z and lie flat.
static func make() -> Held:
	var snips := Held.new(&"greenhouse_snips", "Snips", Vector3(0.09, 0.02, 0.2))
	snips.verb = "Snip"
	snips.pose = Transform3D(Basis.from_euler(Vector3(0.25, 0.35, 0.3)), Vector3(0.17, -0.2, -0.42))
	snips.on_use = func(player: Player) -> void:
		var target := player.target
		if target != null and target.get_parent() is GreenhousePlot and (target.get_parent() as GreenhousePlot).stage >= GreenhouseBotany.FLOWERING:
			target.use(player)
		else:
			snip(snips)
	for side: float in [-1.0, 1.0]:
		var half := Node3D.new()
		half.name = "Left" if side < 0.0 else "Right"
		half.position = Vector3(0, 0.008 + side * 0.0015, -0.012)
		half.rotation.y = side * 0.16
		snips.add_child(half)
		var blade := MeshInstance3D.new()
		blade.mesh = Shapes.prism(PackedVector2Array([Vector2(side * -0.006, -0.012), Vector2(side * 0.009, -0.012), Vector2(side * 0.01, 0.028), Vector2(side * 0.006, 0.06), Vector2(side * -0.0025, 0.088), Vector2(side * -0.004, 0.04)]), 0.0026, Blocks.material(STEEL))
		blade.rotation.x = -PI / 2.0
		half.add_child(blade)
		var loop_path := PackedVector3Array([Vector3(0, 0, 0.004)])
		for i: int in 15:
			var angle := -PI / 2.0 + side * TAU * i / 14.0
			loop_path.append(Vector3(-side * 0.024 + cos(angle) * 0.0185, 0, 0.068 + sin(angle) * 0.034))
		var grip := MeshInstance3D.new()
		grip.mesh = Shapes.tube(loop_path, 0.0046, Blocks.material(GRIP), 8)
		half.add_child(grip)
	var pin := MeshInstance3D.new()
	pin.mesh = Blocks.cylinder_mesh(Vector3(0.011, 0.01, 0.011), "#b8924a r0.3 m0.9")
	pin.position = Vector3(0, 0.0085, -0.012)
	snips.add_child(pin)
	return snips


static func snip(snips: Held) -> void:
	if not snips.is_inside_tree():
		return
	Sounds.play(snips, "greenhouse_snip", Vector3.ZERO, -8.0, randf_range(0.95, 1.08))
	for side: float in [-1.0, 1.0]:
		var half := snips.get_node("Left" if side < 0.0 else "Right") as Node3D
		var move := snips.create_tween()
		move.tween_property(half, "rotation:y", side * 0.34, 0.07)
		move.tween_property(half, "rotation:y", side * -0.02, 0.06)
		move.tween_property(half, "rotation:y", side * 0.16, 0.2)
