class_name GymBallRack
extends Prop
## A wheeled rack of basketballs. E takes one, or puts one back.

const PLACES := 8
const TIERS: Array[float] = [0.42, 0.86] ## Where the balls' middles are.

var count := PLACES

var _balls: Array[MeshInstance3D] = []


func _ready() -> void:
	remember()
	add_to_group(&"gym_court_rack")
	for i: int in PLACES:
		var ball := GymBall.look()
		ball.position = _place(i)
		ball.basis = Basis.from_euler(Vector3(i * 1.7, i * 2.9, i * 0.6))
		add_child(ball)
		_balls.append(ball)
	handle("Take a ball", Vector3(1.24, 0.95, 0.5), Vector3(0, 0.62, 0), _use)
	_show()


func _place(i: int) -> Vector3:
	return Vector3(-0.42 + (i % 4) * 0.28, TIERS[1 - i / 4], 0)


func _use(player: Player) -> void:
	var court := GymCourt.of(self)
	if Hands.has(self, "basketball"):
		Hands.of(player).discard()
		put_back()
	elif count > 0 and court != null:
		lend()
		court.give(player)


func lend() -> bool:
	if count == 0:
		return false
	count -= 1
	_show()
	return true


func put_back() -> void:
	count = mini(count + 1, PLACES)
	sound("gym_court_kick", Vector3(0, 0.7, 0), -14.0)
	_show()


func _show() -> void:
	for i: int in PLACES:
		_balls[i].visible = i < count


func capture() -> Variant:
	return count


## A ball carried off the floor finds its way back here.
func restore(state: Variant) -> void:
	count = clampi(int(state) + 1, 3, PLACES)
	_show()
