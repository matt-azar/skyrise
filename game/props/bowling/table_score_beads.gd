class_name ScoreBeads
extends Prop
## Two wires of beads across the hall for keeping count. Games of pool nearby
## move one bead along when they end.

const GROUP := &"bowling_beads"
const COUNT := 25
const WIDE := 1.5
const FAT := 0.024 # Along the wire, with a little air.

@export var ceiling := 3.4
@export var height := 2.12

var counts: Array[int] = [0, 0]

var _rows: Array[Array] = [[], []]


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	var brass := "#b08a3c r0.28 m1"
	for x: float in [-WIDE / 2.0, WIDE / 2.0]:
		tube([Vector3(x, height - 0.06, 0), Vector3(x, ceiling, 0)], 0.008, brass)
		cylinder(0.035, 0.012, Vector3(x, ceiling - 0.006, 0), brass)
		ball(0.014, Vector3(x, height - 0.066, 0), brass)
	var shape := Shapes.sphere(Vector3(FAT * 0.96, 0.036, 0.036), null, 14)
	for row: int in 2:
		var y := height + 0.09 * (1 - row)
		tube([Vector3(-WIDE / 2.0, y, 0), Vector3(WIDE / 2.0, y, 0)], 0.002, brass)
		for i: int in COUNT:
			var bead := part(shape, Vector3(_bead_x(row, i), y, 0))
			bead.material_override = Blocks.material(brass if i % 5 == 4 else "#efe2c6 r0.3" if row == 0 else "#d4622a r0.3")
			_rows[row].append(bead)
		handle("Slide a bead", Vector3(WIDE, 0.085, 0.14), Vector3(0, y, 0), func(_player: Player) -> void: count(row))


## Moves the bead of whoever won on the nearest wires, if there are any.
static func count_near(from: Node3D, who: int) -> void:
	var best: ScoreBeads = null
	for node: Node in from.get_tree().get_nodes_in_group(GROUP):
		var beads := node as ScoreBeads
		var far := beads.global_position.distance_to(from.global_position)
		if far < 5.0 and (best == null or far < best.global_position.distance_to(from.global_position)):
			best = beads
	if best != null:
		best.count(who)


## Slides the next bead across, or all of them back when they have run out.
func count(row: int) -> void:
	counts[row] = (counts[row] + 1) % (COUNT + 1)
	sound("bowling_bead", Vector3(0, height, 0), -3.0, 1.0 if row == 0 else 0.92)
	var tween := create_tween().set_parallel()
	for i: int in COUNT:
		if not is_equal_approx(_rows[row][i].position.x, _bead_x(row, i)):
			tween.tween_property(_rows[row][i], "position:x", _bead_x(row, i), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func capture() -> Array:
	return counts.duplicate()


func restore(state: Array) -> void:
	for row: int in 2:
		counts[row] = int(state[row])
		for i: int in COUNT:
			_rows[row][i].position.x = _bead_x(row, i)


## Beads wait on the right and are counted off on the left.
func _bead_x(row: int, i: int) -> float:
	if i < counts[row]:
		return -WIDE / 2.0 + 0.03 + i * FAT
	return WIDE / 2.0 - 0.03 - (COUNT - 1 - i) * FAT
