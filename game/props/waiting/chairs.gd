extends Prop
## Five molded chairs on a steel beam. They come in two colors, and over the
## years somebody has had to replace a few.

const ORANGE := Color("c9743a")
const TEAL := Color("3c8482")
const PITCH := 0.58

@export var seed := 0


func _ready() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 7400 + seed * 13
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = WaitingKit.model("seats/shell", "shell")
	many.instance_count = 5
	var teal := dice.randf() < 0.34
	for i: int in 5:
		var tilt := Basis.from_euler(Vector3(dice.randf_range(-0.012, 0.012), dice.randf_range(-0.02, 0.02), 0))
		many.set_instance_transform(i, Transform3D(tilt, Vector3((i - 2) * PITCH, 0, 0)))
		var tint := TEAL if teal != (dice.randf() < 0.1) else ORANGE
		if seed == 19 and i == 3: # Not from the same year.
			tint = Color("d8cdb0")
		many.set_instance_color(i, (tint * dice.randf_range(0.9, 1.04)).srgb_to_linear())
	var node := MultiMeshInstance3D.new()
	node.name = "Shells"
	node.multimesh = many
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)
	for child: Node in get_children():
		var seat := child as Seat
		if seat != null:
			seat.used.connect(_on_sat.bind(seat))


func _on_sat(_player: Player, seat: Seat) -> void:
	sound("creak", seat.position, -18.0, randf_range(1.1, 1.3))
	var bureau := WaitingBureau.of(self)
	if bureau != null:
		bureau.memory["seat"] = [global_position.x + (global_basis * seat.position).x, global_position.z + (global_basis * seat.position).z]
		bureau.memory["sat"] = int(bureau.memory.get("sat", 0)) + 1
