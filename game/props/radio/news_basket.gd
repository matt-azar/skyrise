extends Prop
## An open wastebasket. It takes whatever is thrown in and gives back rejected news.

var _handle: Interactable
var _balls: Array[MeshInstance3D] = []
var _next := 0


func _ready() -> void:
	for i: int in 6:
		var way := i * 2.4
		var wad := part(Shapes.sphere(Vector3(0.085, 0.07, 0.078), Blocks.material(RadioNews.PAPER), 7),
				Vector3(cos(way) * 0.06, 0.2 + 0.018 * i, sin(way) * 0.06))
		wad.rotation = Vector3(way, way * 1.7, 0)
		_balls.append(wad)
	_handle = handle("", Vector3(0.3, 0.36, 0.3), Vector3(0, 0.18, 0), _use)


func _use(player: Player) -> void:
	var hands := Hands.of(player)
	if hands.item != null:
		hands.discard()
		sound("page", Vector3(0, 0.3, 0), -4.0, 0.7)
		_balls[randi() % 6].rotate_y(1.0)
		return
	var lines: Array = RadioNews.data().rejected
	sound("page", Vector3(0, 0.3, 0), -4.0, 1.2)
	hands.take(RadioNews.page("page:rejected", "Crumpled page", "", String(lines[_next % lines.size()]), "NOT USED"))
	_next += 1


func _process(_delta: float) -> void:
	var held := Hands.carried(self)
	var prompt := "Take out a crumpled page" if held == null else "Throw away " + held.title.to_lower()
	if prompt != _handle.prompt:
		_handle.prompt = prompt
