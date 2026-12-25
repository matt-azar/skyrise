extends Prop
## Five steel balls in a row. However many go in come out on the other side. Each use
## pulls back one more, up to four.

const COUNT := 5
const LONG := 0.17
const TOP := 0.225
const SIZE := 0.017
const BEAT := 7.59 # From the length: the square root of 9.81 over it.

var pulled := 0

var _balls: Array[Node3D] = []
var _since := -1.0
var _was := 1.0
var _use: Interactable


func _ready() -> void:
	for i: int in COUNT:
		var hang := pivot(Vector3((i - 2) * SIZE * 2.0, TOP, 0))
		ball(SIZE, Vector3(0, -LONG, 0), "#b9bcbd r0.08 m1", hang)
		for side: float in [-1.0, 1.0]:
			tube([Vector3(0, -LONG + SIZE * 0.8, 0), Vector3(0, 0, side * 0.055)] as Array[Vector3], 0.0006, "#d8d2c0 r0.8", hang)
		_balls.append(hang)
	_use = handle("Pull back one ball", Vector3(0.26, 0.24, 0.16), Vector3(0, 0.13, 0), func(_by: Player) -> void:
		pulled = pulled % 4 + 1
		_use.prompt = "Pull back %s" % ["one ball", "two balls", "three balls", "four balls"][pulled % 4]
		_since = 0.0
		_was = 1.0
		set_process(true))
	set_process(false)


func _process(delta: float) -> void:
	_since += delta
	var wide := 0.62 * exp(-_since / 14.0)
	var part_of := cos(BEAT * _since)
	for i: int in COUNT:
		var out := 0.0
		if part_of > 0.0 and i < pulled:
			out = -part_of
		elif part_of < 0.0 and i >= COUNT - pulled:
			out = -part_of
		_balls[i].rotation.z = out * wide
	if signf(part_of) != signf(_was):
		sound("lab_physics_tick", Vector3(0, 0.05, 0), linear_to_db(wide) - 4.0, randf_range(0.97, 1.03))
	_was = part_of
	if wide < 0.012 or not LabPhysicsKit.is_near(self, 8.0):
		for hang: Node3D in _balls:
			hang.rotation.z = 0.0
		set_process(false)
