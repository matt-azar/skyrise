extends Prop
## Shallow trays of ground to walk on for the microphone overhead. A step inside
## one sounds of what is in it.

const WIDE := 0.92
const DEEP := 1.15
const GAP := 0.98
const TRAYS: Array[Dictionary] = [
	{"id": "gravel", "sound": "tv_foley_gravel", "title": "gravel", "bed": "#6b675e r0.95"},
	{"id": "plank", "sound": "tv_foley_plank", "title": "boards", "bed": "#2a1c12 r0.9"},
	{"id": "marble", "sound": "tv_foley_marble", "title": "marble", "bed": "travertine"},
	{"id": "leaves", "sound": "tv_foley_leaves", "title": "dry leaves", "bed": "#4a3520 r0.95"},
]

## The tray stepped in last, for tests.
var stepped_in := ""

var _player: Player


func _ready() -> void:
	for i: int in TRAYS.size():
		var tray := TRAYS[i]
		var x := _x(i)
		box(Vector3(WIDE, 0.012, DEEP), Vector3(x, 0.006, 0), tray.bed)
		for side: float in [-1.0, 1.0]:
			rounded(Vector3(WIDE + 0.03, 0.034, 0.03), 0.01, Vector3(x, 0.017, side * DEEP / 2.0), "wood")
			rounded(Vector3(0.03, 0.034, DEEP), 0.01, Vector3(x + side * WIDE / 2.0, 0.017, 0), "wood")
		_fill(tray.id, x)
		handle("Tap the " + String(tray.title), Vector3(WIDE, 0.06, DEEP), Vector3(x, 0.03, 0), func(_by: Player) -> void:
			sound(tray.sound, Vector3(x, 0.05, 0), -8.0, randf_range(0.92, 1.1)))
	_player = get_tree().get_first_node_in_group(&"player") as Player
	if _player != null:
		_player.stepped.connect(_on_stepped)


func _x(tray: int) -> float:
	return (tray - (TRAYS.size() - 1) / 2.0) * GAP


func _on_stepped(speed: float) -> void:
	var at := to_local(_player.global_position)
	if absf(at.z) > DEEP / 2.0 or absf(at.y) > 0.5:
		return
	for i: int in TRAYS.size():
		if absf(at.x - _x(i)) < WIDE / 2.0:
			stepped_in = TRAYS[i].id
			sound(TRAYS[i].sound, Vector3(at.x, 0.05, at.z), remap(clampf(speed, 1.0, 5.2), 1.0, 5.2, -8.0, 0.0), randf_range(0.92, 1.1))


func _fill(id: String, x: float) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 45
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 0.9
	match id:
		"gravel":
			many.mesh = Shapes.sphere(Vector3(0.034, 0.02, 0.028), paint, 7)
			many.instance_count = 560
		"leaves":
			many.mesh = Shapes.sphere(Vector3(0.05, 0.004, 0.085), paint, 6)
			many.instance_count = 190
		"plank":
			for i: int in 5:
				rounded(Vector3(WIDE - 0.05, 0.022, DEEP / 5.0 - 0.015), 0.004, Vector3(x, 0.02, (i - 2) * (DEEP / 5.0 - 0.006)), "wood")
			return
		"marble":
			for i: int in 4:
				rounded(Vector3(WIDE / 2.0 - 0.022, 0.016, DEEP / 2.0 - 0.022), 0.003, Vector3(x + (i % 2 - 0.5) * (WIDE / 2.0 - 0.012), 0.017, (i / 2 - 0.5) * (DEEP / 2.0 - 0.012)), ["marble_black", "travertine", "travertine", "marble_black"][i])
			return
	for i: int in many.instance_count:
		var at := Vector3(x + dice.randf_range(-0.43, 0.43), 0.014 + dice.randf() * 0.01, dice.randf_range(-0.54, 0.54))
		var turn := Basis.from_euler(Vector3(dice.randf_range(-0.35, 0.35), dice.randf() * TAU, dice.randf_range(-0.35, 0.35)))
		many.set_instance_transform(i, Transform3D(turn.scaled(Vector3.ONE * dice.randf_range(0.65, 1.25)), at))
		var tint := Color("#8d887c").lerp(Color("#5b5850"), dice.randf()) if id == "gravel" else [Color("#a8622a"), Color("#c79a3a"), Color("#7a4a24"), Color("#8a3a1e")][dice.randi() % 4] as Color
		many.set_instance_color(i, tint)
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
