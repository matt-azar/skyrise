class_name RestCellarRack
extends Prop
## A riddling rack: two leaning boards of champagne, necks down. The bottles are given an
## eighth of a turn, once each visit. One is always an eighth ahead.

const COLUMNS := 6
const ROWS := 7
const LEAN := deg_to_rad(24.0)
const READY := 8

@export var ahead := 16

var turns := 0 ## How many eighths they have had.

var _bottles: Array[MultiMeshInstance3D] = []
var _marks: Array[MultiMeshInstance3D] = []
var _shown := 0.0
var _turned := false # This visit.


func _ready() -> void:
	remember()
	var body := Shapes.lathe(PackedVector2Array([Vector2(0.018, -0.02), Vector2(0.034, 0.02), Vector2(0.043, 0.06), Vector2(0.043, 0.148), Vector2(0.038, 0.154), Vector2(0.0, 0.135)]), Blocks.material("#2b3f2c r0.4"), 10)
	var stroke := Blocks.box_mesh(Vector3(0.007, 0.004, 0.034), "#f4f1e6 r0.95")
	for side: int in 2:
		for kind: int in 2:
			var node := MultiMeshInstance3D.new()
			node.multimesh = MultiMesh.new()
			node.multimesh.transform_format = MultiMesh.TRANSFORM_3D
			node.multimesh.mesh = body if kind == 0 else stroke
			node.multimesh.instance_count = COLUMNS * ROWS
			node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
			node.visibility_range_end = 26.0 if kind == 0 else 9.0
			add_child(node)
			(_bottles if kind == 0 else _marks).append(node)
		var way := 1.0 if side == 0 else -1.0
		handle("Give them an eighth of a turn", Vector3(0.95, 1.1, 0.2), Vector3(0, 0.75, way * 0.36), func(_player: Player) -> void: riddle())
	_place(0.0)


## `at` counts eighths. The wave runs along the rack.
func _place(at: float) -> void:
	_shown = at
	for side: int in 2:
		var face := Basis(Vector3.UP, PI * side)
		for i: int in COLUMNS * ROWS:
			var column := i % COLUMNS
			var row := i / COLUMNS
			var here := Vector3((column - (COLUMNS - 1) / 2.0) * 0.148, 0.2 + row * 0.185, 0.0)
			here.z = 0.03 + (1.5 - here.y) * tan(LEAN)
			var whole := floorf(at)
			var own := whole + clampf((at - whole) * 3.0 - (column + row * 0.4) * 0.22, 0.0, 1.0) if at > whole else at
			if side == 0 and i == ahead:
				own += 1.0
			# The foot of the bottle points out of the board and up.
			var out := Basis(Vector3.RIGHT, PI / 2.0 - 0.55)
			var spin := out * Basis(Vector3.UP, own * PI / 4.0)
			var place := Transform3D(face, Vector3.ZERO) * Transform3D(spin, here)
			_bottles[side].multimesh.set_instance_transform(i, place)
			_marks[side].multimesh.set_instance_transform(i, place * Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 0.02)))


func riddle() -> void:
	if _turned:
		Captions.say(self, "Once a visit. They mustn't be rushed.")
		return
	_turned = true
	turns += 1
	sound("restaurant_cellar_riddle", Vector3(0, 0.8, 0.3), -2.0)
	create_tween().tween_method(_place, _shown, float(turns), 1.5)
	if turns % READY == 0:
		Captions.say(self, "All the way round. They are clear, and a little dizzy.")
	elif turns == 1:
		Captions.say(self, "An eighth to the right. One of them had gone ahead.")
	else:
		Captions.say(self, "%d eighths. %d to go." % [turns % READY, READY - turns % READY])


func capture() -> Variant:
	return turns


func restore(state: Variant) -> void:
	turns = int(state)
	_place(float(turns))
