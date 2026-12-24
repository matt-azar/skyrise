class_name LullHallSign
extends Prop
## The club's name over the stage, in copper and neon on a board that turns over in a raid.

var _board: Node3D


func _ready() -> void:
	_board = pivot(Vector3.ZERO)
	box(Vector3(4.5, 0.58, 0.05), Vector3.ZERO, "jazz_lacquer", _board)
	for y: float in [-0.275, 0.275]:
		box(Vector3(4.52, 0.02, 0.07), Vector3(0, y, 0), "#c77a55 r0.3 m0.9", _board)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.02, 0.57, 0.07), Vector3(side * 2.25, 0, 0), "#c77a55 r0.3 m0.9", _board)
		box(Vector3(0.1, 0.1, 0.16), Vector3(side * 2.32, 0, 0), "#c77a55 r0.3 m0.9", _board)
	box(Vector3(4.44, 0.5, 0.004), Vector3(0, 0, -0.027), "#dcd2b6 r0.8", _board)
	BarMesh.merge(_board)
	_letters("THE LULL", 0.66, 0.02, "#ff7a52 g3.2", Vector3(0, 0, 0.034), 1.4)
	_letters("THE LULL", 0.66, 0.05, "#c77a55 r0.25 m0.9", Vector3(0, 0, 0.06), 0.0)
	var back := _letters("READING CIRCLE", 0.4, 0.012, "#46604c r0.6", Vector3(0, 0.05, -0.034), 0.0)
	back.rotation = Vector3(PI, 0, 0) # Upright once the board has turned over.
	var under := _letters("AND LADIES’ IMPROVEMENT SOCIETY", 0.12, 0.01, "#46604c r0.6", Vector3(0, -0.02, -0.034), 0.0)
	under.position.y = 0.0
	under.rotation = Vector3(PI, 0, 0)
	back.position.y = -0.06
	under.position.y = 0.165
	var club := Lull.of(self)
	if club != null:
		club.raided.connect(turn_over)


## Shows the respectable side. The lights are out when this comes, so it happens at once.
func turn_over(hiding: bool) -> void:
	_board.rotation.x = PI if hiding else 0.0
	sound("jazz_hall_flip", Vector3.ZERO, -4.0)


func _letters(text: String, height: float, deep: float, material: String, at: Vector3, bold: float) -> MeshInstance3D:
	var face := FontVariation.new()
	face.base_font = Lettering.font("deco")
	face.spacing_glyph = 5
	face.variation_embolden = bold
	var made := TextMesh.new()
	made.text = text
	made.font = face
	made.font_size = 64
	made.pixel_size = height / 64.0
	made.depth = deep
	made.curve_step = 2.0
	made.material = Blocks.material(material)
	return part(made, at, _board)
