extends Prop
## A gray block that stands for something, with a paper tag tied to it by those who
## made it and were not sure.

const STRING := "#cfc8b6 r0.9"
const PAPER := "#ece6d6 r0.9"
const SIZE := Vector2(0.2, 0.15)
const RING_NEAR := 3.2
const RING_AGAIN := 90.0

@export var tag := ""
## Said when it is used. Empty if there is nothing to use.
@export var say := ""
@export var prompt := ""
@export var tag_at := Vector3(0, 1, 0.4)
@export var tag_yaw := 0.0
## "lie" is a bed and "ring" is a telephone.
@export var acts := ""

var rung := false

var _since_ring := 0.0


func _ready() -> void:
	if not tag.is_empty():
		_tie_tag()
	if acts == "lie":
		var station := WhiteRoomCopy.lying(self, "Station", Vector3(0, 0.55, 0), 0.0, Vector2(2.0, 2.0), 0.7)
		station.began.connect(func() -> void: Captions.say(self, say, 4.0))
	elif not say.is_empty():
		var bounds := _bounds()
		handle(prompt if not prompt.is_empty() else "Knock on it", bounds.size + Vector3.ONE * 0.02, bounds.get_center(), _answer)
	set_process(acts == "ring")


func _answer(_player: Player) -> void:
	if acts == "ring":
		sound("white_room_attempts_knock", _bounds().get_center(), -8.0, 1.5)
		_since_ring = 0.0
		rung = true
	else:
		sound("white_room_attempts_knock", _bounds().get_center(), -4.0, randf_range(0.85, 1.1))
	Captions.say(self, say)
	fact("white_room_block")


## It rings once, for whoever comes near, and is then satisfied for a while.
func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return
	if rung:
		_since_ring += delta
		rung = _since_ring < RING_AGAIN or player.global_position.distance_to(global_position) < RING_NEAR * 2.0
	elif player.global_position.distance_to(global_position) < RING_NEAR:
		rung = true
		_since_ring = 0.0
		sound("white_room_attempts_ring", Vector3(0, 0.1, 0), -3.0)


func _bounds() -> AABB:
	var all := AABB()
	for node: Node in get_children():
		var shape := node as CollisionShape3D
		if shape == null:
			continue
		var size := (shape.shape as BoxShape3D).size
		var one := AABB(shape.position - size / 2.0, size)
		all = one if all.size == Vector3.ZERO else all.merge(one)
	return all


func _tie_tag() -> void:
	var hung := pivot(tag_at)
	hung.rotation = Vector3(-0.06, deg_to_rad(tag_yaw), 0.05)
	box(Vector3(SIZE.x, SIZE.y, 0.002), Vector3(0, -SIZE.y / 2.0 - 0.04, 0.004), PAPER, hung)
	tube([Vector3(0, 0, -0.02), Vector3(0.004, -0.012, 0.005), Vector3(0, -0.05, 0.008)], 0.0018, STRING, hung)
	var lines := tag.split("\n")
	var height := minf(0.052, 0.19 / lines.size())
	var ink := words(tag, height * 0.78, Vector3(0, -SIZE.y / 2.0 - 0.043, 0.0065), Color("26304a"), "hand", hung)
	ink.line_spacing = -14.0
	ink.shaded = true
	ink.visibility_range_end = 9.0
	handle("Read the tag", Vector3(SIZE.x + 0.04, SIZE.y + 0.06, 0.04), Vector3(0, -SIZE.y / 2.0 - 0.03, 0.02), func(_player: Player) -> void:
		Captions.say(self, tag.replace("\n", " "))
		fact("white_room_tag"), hung)
