extends Prop
## The keepers' table: a log book and a game of checkers. The player
## moves the pieces of both sides.

const SQUARE := 0.04
const TOP := 0.774
## One whole game, each move as [from, to, taken]. Squares count from the far left.
const GAME: Array[Array] = [
	[42, 35, -1], [21, 30, -1], [46, 39, -1], [14, 21, -1], [40, 33, -1], [17, 24, -1], [49, 42, -1], [19, 28, -1],
	[55, 46, -1], [10, 17, -1], [33, 26, -1], [7, 14, -1], [58, 49, -1], [3, 10, -1], [62, 55, -1], [10, 19, -1],
	[42, 33, -1], [24, 42, 33], [51, 33, 42], [28, 42, 35], [49, 35, 42], [19, 28, -1], [46, 37, -1], [28, 42, 35],
	[37, 28, -1], [17, 35, 26], [44, 26, 35], [21, 35, 28],
]
const LIGHT := Color("e7d9b4")
const DARK := Color("7a2320")

## How many moves have been made.
var played := 0

## Square to true for the light pieces.
var _pieces: Dictionary[int, bool] = {}
var _men: MultiMeshInstance3D
var _board: Interactable


func _ready() -> void:
	remember()
	var squares: Array[Array] = []
	for i: int in 64:
		if (i / 8 + i % 8) % 2 == 1:
			squares.append([Blocks.box_mesh(Vector3(SQUARE, 0.002, SQUARE), "#2b1a10 r0.4"), _place(i) - Vector3(0, 0.0015, 0)])
	part(KeepersKit.join(squares), Vector3.ZERO)
	part(Blocks.box_mesh(Vector3(SQUARE * 8, 0.002, SQUARE * 8), "#b98d58 r0.45"), Vector3(0, TOP - 0.0019, 0))
	var man := KeepersKit.lathe([Vector2(0, 0), Vector2(0.0155, 0), Vector2(0.0165, 0.002), Vector2(0.0165, 0.007), Vector2(0.015, 0.009), Vector2(0.012, 0.0085), Vector2(0.011, 0.0075), Vector2(0, 0.0075)], "#ffffff r0.35", 20)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.32
	man.surface_set_material(0, paint)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = man
	many.instance_count = 24
	_men = MultiMeshInstance3D.new()
	_men.multimesh = many
	_men.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(_men)
	_board = handle("Make a move", Vector3(0.36, 0.06, 0.36), Vector3(0, TOP + 0.02, 0), func(_player: Player) -> void: play_one())
	_board.name = "Checkers"
	var log_book := Document.new()
	log_book.name = "Log"
	log_book.text = "aquarium_keepers/log"
	log_book.position = Vector3(0.34, 0.76, 0.2)
	log_book.rotation.y = -0.5
	add_child(log_book)
	var note := Document.new()
	note.name = "Handover"
	note.text = "aquarium_keepers/handover"
	note.position = Vector3(-0.32, 0.758, -0.2)
	note.rotation.y = 0.35
	add_child(note)
	_set_up()


## Makes the next move of the game, or sets up again after the last one.
func play_one() -> void:
	if played >= GAME.size():
		played = 0
		_set_up()
		_board.prompt = "Make a move"
		return
	_apply(played)
	played += 1
	_show()
	sound("click", Vector3(0, TOP, 0), -8.0, 0.7)
	fact("aquarium_checkers_moved")
	if played == GAME.size():
		Captions.say(self, "The game is over.")
		_board.prompt = "Set up the pieces"


func capture() -> Variant:
	return played


func restore(state: Variant) -> void:
	played = clampi(int(state), 0, GAME.size())
	_set_up()
	_board.prompt = "Set up the pieces" if played == GAME.size() else "Make a move"


func _set_up() -> void:
	_pieces.clear()
	for i: int in 64:
		if (i / 8 + i % 8) % 2 == 1 and (i < 24 or i >= 40):
			_pieces[i] = i >= 40
	for i: int in played:
		_apply(i)
	_show()


func _apply(number: int) -> void:
	var move := GAME[number]
	_pieces[int(move[1])] = _pieces[int(move[0])]
	_pieces.erase(int(move[0]))
	if int(move[2]) >= 0:
		_pieces.erase(int(move[2]))


func _show() -> void:
	var many := _men.multimesh
	var shown := 0
	var taken: Array[int] = [0, 0]
	for square: int in _pieces:
		_set_man(many, shown, _place(square), _pieces[square])
		taken[1 if _pieces[square] else 0] += 1
		shown += 1
	# Taken pieces stand in a stack beside the board.
	for side: int in 2:
		for i: int in 12 - taken[side]:
			_set_man(many, shown, Vector3(-0.21 if side == 1 else 0.21, TOP - 0.017 + i * 0.0088, -0.12 if side == 1 else 0.12), side == 1)
			shown += 1


func _set_man(many: MultiMesh, index: int, at: Vector3, mine: bool) -> void:
	var turn := Basis(Vector3.UP, index * 1.9)
	many.set_instance_transform(index, Transform3D(turn, at + Vector3(sin(index * 5.1), 0, cos(index * 3.7)) * 0.0015))
	many.set_instance_color(index, LIGHT if mine else DARK)


func _place(square: int) -> Vector3:
	return Vector3((square % 8 - 3.5) * SQUARE, TOP, (square / 8 - 3.5) * SQUARE)
