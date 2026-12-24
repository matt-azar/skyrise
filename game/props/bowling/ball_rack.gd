class_name BowlingBallRack
extends Prop
## Three shelves of house balls. Take one, or put one back in any gap.

const PLACES := 15

var balls: Array[int] = []

var _shown: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	for i: int in PLACES:
		balls.append(0)
		_shown.append(null)
		_handles.append(handle("", Vector3.ONE * 0.21, _place(i), _use.bind(i)))
		_set_ball(i, _usual(i))


## The heavy ones are at the bottom. One place is always empty.
static func _usual(i: int) -> int:
	return [8, 8, 10, 10, 8, 12, 12, 14, 0, 12, 16, 14, 16, 16, 14][i]


func capture() -> Variant:
	return balls


func restore(state: Variant) -> void:
	var saved := BowlingScore.whole(state)
	for i: int in mini(saved.size(), PLACES):
		_set_ball(i, saved[i])


func _place(i: int) -> Vector3:
	var shelf := i / 5
	return Vector3((i % 5 - 2) * 0.262, 1.02 - shelf * 0.35, -0.02 + shelf * 0.035)


func _set_ball(i: int, pounds: int) -> void:
	balls[i] = pounds
	if _shown[i] != null:
		_shown[i].queue_free()
		_shown[i] = null
	_handles[i].prompt = "Take the %d lb ball" % pounds if pounds > 0 else "Put the ball back"
	if pounds > 0:
		var skin := BowlingBall.look(pounds)
		skin.position = _place(i)
		skin.rotation = Vector3(0.7 + 0.5 * sin(i * 2.3), 0.5 * cos(i * 1.7), 0.4 * sin(i * 5.1))
		add_child(skin)
		_shown[i] = skin


func _use(player: Player, i: int) -> void:
	var hands := Hands.of(player)
	var held := BowlingBall.weight(hands.item)
	var here := balls[i]
	if held == 0 and here == 0:
		return
	if held > 0:
		hands.discard()
	_set_ball(i, held)
	if here > 0:
		hands.take(BowlingBall.new(here))
	sound("bowling_clack", _place(i), -9.0, randf_range(0.9, 1.1))
