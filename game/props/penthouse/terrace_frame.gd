extends PenthouseTerraceProp
## An empty frame on the studio wall, for a canvas from the easel. The origin is
## at the middle of the frame's back and it faces +Z.

@export var number := 1

var canvas: PenthouseCanvas

var _board: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	words("No. %d" % number, 0.02, Vector3(0, -0.335, 0.039), Color("2a2010"), "deco")
	_handle = handle("", Vector3(0.94, 0.74, 0.07), Vector3(0, 0, 0.025), func(player: Player) -> void: _use(player))
	_describe()


func capture() -> Variant:
	return canvas.pack() if canvas != null else ""


func restore(state: Variant) -> void:
	_hang(String(state))


func _use(player: Player) -> void:
	var held := Hands.carried(self)
	var brought := held != null and held.id == &"painting"
	if not brought and canvas == null:
		Captions.say(self, "Four good frames, and nothing in them.")
		return
	var image: String = held.data.image if brought else ""
	if brought:
		Hands.of(player).discard()
	if canvas != null:
		Hands.of(player).take(canvas.held())
	_hang(image)
	sound("click", Vector3.ZERO, -8.0, 0.55)
	if brought:
		fact("terrace_hung")


func _hang(image: String) -> void:
	if _board != null:
		_board.queue_free()
		_board = null
	canvas = PenthouseCanvas.new(image) if not image.is_empty() else null
	if canvas != null:
		_board = canvas.board()
		_board.position.z = 0.03
		add_child(_board)
	_describe()


func _describe() -> void:
	var brought := is_inside_tree() and Hands.has(self, "painting")
	if canvas != null:
		_handle.prompt = "Change the painting" if brought else "Take the painting down"
	else:
		_handle.prompt = "Hang the painting" if brought else "Look at the empty frame"


func _process(_delta: float) -> void:
	if near(3.5):
		_describe()
