extends Prop
## A cork board of finished labels, pinned up to dry.

@export var count := 8


func _ready() -> void:
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = load(LullCellarWine.SHEET) as Texture2D
	paper.roughness = 0.9
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pins := BowlingAssembly.new()
	for i: int in count:
		var cell := Vector2(i % LullCellarWine.COLUMNS, i / LullCellarWine.COLUMNS)
		var at := Vector3((cell.x - 1.5) * 0.215 + sin(i * 2.7) * 0.012, 0.13 - cell.y * 0.255 + cos(i * 1.9) * 0.01, 0.006 + i * 0.0002)
		var turn := Basis(Vector3.BACK, sin(i * 3.3) * 0.07)
		for corner: int in [0, 1, 2, 0, 2, 3]:
			var uv: Vector2 = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)][corner]
			tool.set_normal(Vector3.BACK)
			tool.set_uv((cell + uv) / Vector2(LullCellarWine.COLUMNS, LullCellarWine.ROWS))
			tool.add_vertex(at + turn * Vector3((uv.x - 0.5) * 0.176, (0.5 - uv.y) * 0.22, 0))
		pins.ball(Vector3.ONE * 0.011, at + turn * Vector3(0, 0.1, 0.004), ["#b8432c r0.3", "#b8924e r0.3 m0.8"][i % 2], Vector3.ZERO, 7)
	tool.set_material(paper)
	part(tool.commit(), Vector3.ZERO)
	part(pins.build(), Vector3.ZERO)
	handle("Look at the labels", Vector3(0.95, 0.6, 0.06), Vector3(0, 0, 0.02), func(_by: Player) -> void:
		Captions.say(self, ["Eight wines, seven of them invented on this bench. One is real, and nobody remembers which.", "The ink on 1893 is still tacky.", "Somebody has corrected the French in pencil."].pick_random()))
