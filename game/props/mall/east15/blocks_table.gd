extends Prop
## Five letter blocks. Turn each to another letter. Some words do something.

const Kit := preload("res://game/props/mall/east15/kit.gd")

const FACES: Array[String] = ["HTPCSE", "ERIALM", "LANEPU", "LINDET", "ONYPRA"]
const SIZE := 0.115
const LINES: Dictionary[String, String] = {
	"HELLO": "Nobody answers. One of the blocks is warm.",
	"TRAIN": "It heard you.",
	"PIANO": "Something large clears its throat.",
	"CANDY": "Next door. Follow your nose, then your better judgment.",
	"SLEEP": "The store is open all night. It always has been.",
	"EMPTY": "Yes.",
	"PAPER": "Gumption has bags of it.",
}

@export var top := 0.52

var showing: Array[int] = [5, 4, 5, 0, 3]

var _blocks: Array[Node3D] = []
var _said := ""


func _ready() -> void:
	Kit.gather(self)
	remember()
	var tints: Array[String] = ["#d8443c", "#f0b040", "#1f8a86", "#3a5fb0", "#d86c9c"]
	for i: int in 5:
		var block := pivot(Vector3((i - 2) * (SIZE + 0.03), top + SIZE / 2.0, 0.02 * sin(i * 5.0)))
		block.rotation.y = sin(i * 9.0) * 0.12
		var turner := pivot(Vector3.ZERO, block)
		var kit := Kit.new()
		kit.soft(Vector3.ONE * SIZE, 0.01, Transform3D.IDENTITY, "#ecd0a0")
		kit.box(Vector3.ONE * SIZE * 0.8 + Vector3(0, 0, SIZE * 0.215), Transform3D.IDENTITY, tints[i])
		kit.box(Vector3.ONE * SIZE * 0.68 + Vector3(0, 0, SIZE * 0.345), Transform3D.IDENTITY, "#fbf0dc")
		part(kit.mesh(0.6), Vector3.ZERO, turner)
		var letter := words("", SIZE * 0.72, Vector3(0, 0, SIZE * 0.525), Color(tints[i]), "round", turner)
		letter.name = "Letter"
		letter.double_sided = false
		_blocks.append(turner)
		handle("Turn the block", Vector3(SIZE, SIZE + 0.04, SIZE + 0.04), block.position, func(_player: Player) -> void: turn(i))
	_show()


func capture() -> Variant:
	return showing


func restore(state: Variant) -> void:
	for i: int in 5:
		showing[i] = int(state[i])
	_show()


func word() -> String:
	var letters := ""
	for i: int in 5:
		letters += FACES[i][showing[i]]
	return letters


func turn(i: int) -> void:
	showing[i] = (showing[i] + 1) % FACES[i].length()
	sound("mall_toys_tap", _blocks[i].global_position - global_position, -10.0, 1.3 + i * 0.1)
	var tween := create_tween()
	tween.tween_property(_blocks[i], "rotation:x", PI / 2.0, 0.09)
	tween.tween_callback(_show)
	tween.tween_property(_blocks[i], "rotation:x", 0.0, 0.12).from(-PI / 2.0)
	var spelled := word()
	if LINES.has(spelled) and spelled != _said:
		_said = spelled
		Facts.put("mall_toys.spelled." + spelled.to_lower())
		tween.tween_callback(_react.bind(spelled))


func _react(spelled: String) -> void:
	sound("mall_toys_bell", Vector3(0, 0.7, 0), -10.0, 1.5)
	Captions.say(self, LINES[spelled], 4.5)
	if spelled == "TRAIN":
		get_tree().call_group(&"mall_toys_train", &"salute")
	elif spelled == "PIANO":
		sound("mall_toys_key", Vector3(0, 0.5, -6.0), 4.0, 0.5)


func _show() -> void:
	for i: int in 5:
		(_blocks[i].get_node(^"Letter") as Label3D).text = FACES[i][showing[i]]
