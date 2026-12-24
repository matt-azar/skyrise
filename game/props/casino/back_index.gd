extends Prop
## A wall of index cards over the watch desk: everything the Eye ever noticed. All of the
## cards are one mesh, and reading takes one down at random until each has been read.

const ACROSS := 26
const DOWN := 13
const SAYS: Array[String] = [
	"\"Man in brown hat. Loses politely. Watch him.\"", "\"Table six: the felt is worn in the shape of a hand.\"", "\"Honeymooners. Won forty, tipped fifty.\"",
	"\"Lady, seat 4, talks to her cards. They seem to listen.\"", "\"Somebody has been feeding the ficus.\"", "\"Twins at craps. Or one man, hurrying.\"",
	"\"Nobody at roulette for two hours. Red came up nine times.\"", "\"Waiter carries an empty tray, very well.\"", "\"Gentleman asked the time. Was told there wasn't any.\"",
	"\"Seat kept empty at blackjack. Do not ask who for. (Ivy.)\"", "\"Dropped chip, pool deck. Leave it. Somebody will want something to do.\"", "\"G.M. on the floor at some hour, looking at the ceiling. At us?\"",
	"\"Sixes H. is back. New dice, same rabbit.\"", "\"Opal R. finished the scarf. It is for the Eye. It fits.\"",
]

var _order: Array[int] = []


func _ready() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = 62
	var cards := MultiMeshInstance3D.new()
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = _card()
	many.instance_count = ACROSS * DOWN
	for i: int in ACROSS * DOWN:
		var at := Vector3((i % ACROSS - (ACROSS - 1) / 2.0) * 0.131 + luck.randf_range(-0.012, 0.012), 0.84 + (i / ACROSS) * 0.124 + luck.randf_range(-0.01, 0.01), 0.034 + (i % 3) * 0.0012)
		many.set_instance_transform(i, Transform3D(Basis(Vector3.BACK, luck.randf_range(-0.07, 0.07)), at))
		many.set_instance_color(i, [Color("f0e6cb"), Color("e6d8b2"), Color("cfe0d6"), Color("eec9ae")][0 if luck.randf() < 0.55 else luck.randi_range(1, 3)])
	cards.multimesh = many
	cards.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(cards)
	# A red thread between the ones somebody thought went together.
	tube([Vector3(-1.2, 1.9, 0.045), Vector3(-0.35, 1.25, 0.045), Vector3(0.5, 2.05, 0.045), Vector3(1.3, 1.4, 0.045), Vector3(-0.35, 1.25, 0.045)], 0.0025, "#b0302a r0.8")
	handle("Read a card", Vector3(3.4, 1.6, 0.06), Vector3(0, 1.58, 0.04), func(_player: Player) -> void:
		if _order.is_empty():
			_order.assign(range(SAYS.size()))
			_order.shuffle()
		sound("casino_back_paper", Vector3(0, 1.5, 0.05), -12.0)
		Captions.say(self, SAYS[_order.pop_back()], 5.0))


func _card() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var paper := StandardMaterial3D.new()
	paper.vertex_color_use_as_albedo = true
	paper.vertex_color_is_srgb = true
	paper.roughness = 0.85
	tool.set_material(paper)
	_quad(tool, Vector2.ZERO, Vector2(0.115, 0.08), 0.0, Color.WHITE)
	_quad(tool, Vector2(0, 0.027), Vector2(0.1, 0.0022), 0.0006, Color("c86a5a"))
	for i: int in 3:
		_quad(tool, Vector2(-0.01 + i * 0.006 - 0.004, 0.012 - i * 0.015), Vector2(0.078 - i * 0.016, 0.0045), 0.0006, Color("5a6478"))
	_quad(tool, Vector2(0, 0.035), Vector2(0.007, 0.007), 0.003, Color("a8322c"))
	return tool.commit()


func _quad(tool: SurfaceTool, at: Vector2, size: Vector2, z: float, color: Color) -> void:
	for corner: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)] as Array[Vector2]:
		tool.set_color(color)
		tool.set_normal(Vector3.BACK)
		tool.add_vertex(Vector3(at.x + corner.x * size.x / 2.0, at.y + corner.y * size.y / 2.0, z))
