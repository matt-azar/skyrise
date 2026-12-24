extends Prop
## Five alphabet blocks. Each turns to another letter. Left alone and out of sight,
## three of them get turned to a name.

const SIDE := 0.052
const LETTERS: Array[String] = ["IOTA", "VLSE", "YMCR", "BDUN", "GHPW"]
const PLACES: Array[Vector3] = [Vector3(-0.09, 0, 0.05), Vector3(-0.025, 0, 0.056), Vector3(0.04, 0, 0.048), Vector3(0.1, 0, -0.03), Vector3(0.01, 0, -0.045)]
const COLORS: Array[String] = ["#a8503f r0.8", "#4b7f79 r0.8", "#2a3752 r0.8", "#c98a3a r0.8"]

var turns: Array = [1, 2, 3, 0, 1]

var _blocks: Array[Node3D] = []
var _touched := false


func _ready() -> void:
	remember()
	for i: int in 5:
		var node := pivot(PLACES[i] + Vector3(0, SIDE / 2.0, 0))
		var art := BowlingAssembly.new()
		art.rounded(Vector3.ONE * SIDE, 0.004, Vector3.ZERO, "#c9ad7c r0.85")
		for side: int in 4:
			var way := Basis(Vector3.UP, side * PI / 2.0)
			var color := COLORS[(i + side) % 4]
			for edge: int in 4:
				var off := Vector3(0, SIDE * 0.4, 0).rotated(Vector3.BACK, edge * PI / 2.0)
				art.box(Vector3(SIDE * 0.82, 0.0022, 0.0004), way * (off + Vector3(0, 0, SIDE / 2.0 + 0.0001)), color, Vector3(0, side * 90.0, edge * 90.0))
			art.text(LETTERS[i][side], SIDE * 0.86, way * Vector3(0, -0.001, SIDE / 2.0 + 0.0004), color, "bold", Vector3(0, side * 90.0, 0))
		art.text("*", SIDE * 0.8, Vector3(0, SIDE / 2.0 + 0.0004, 0.004), COLORS[i % 4], "round", Vector3(-90, 0, 0))
		var made := part(art.build(), Vector3.ZERO, node)
		made.visibility_range_end = 14.0
		handle("Turn the block", Vector3.ONE * (SIDE + 0.008), Vector3.ZERO, _turn.bind(i), node)
		_blocks.append(node)
	_show()
	var watch := Timer.new()
	watch.wait_time = 1.5
	watch.autostart = true
	watch.timeout.connect(tidy)
	add_child(watch)
	PierStoryModels.fade(self, 13.0)


func capture() -> Variant:
	return turns


func restore(state: Variant) -> void:
	turns = (state as Array).map(func(turn: float) -> int: return int(turn))
	_show()


## What the front row says from where the chairs are.
func spelled() -> String:
	var said := ""
	for i: int in 3:
		said += LETTERS[i][int(turns[i]) % 4]
	return said


func _show() -> void:
	for i: int in 5:
		_blocks[i].rotation.y = -PI / 2.0 * int(turns[i]) + (i * 37 % 11 - 5) * 0.03


func _turn(_player: Player, i: int) -> void:
	_touched = true
	turns[i] = (int(turns[i]) + 1) % 4
	sound("pier_story_block_%d" % (i % 2), _blocks[i].position, -8.0, randf_range(0.95, 1.1))
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_blocks[i], "position:y", SIDE * 0.75, 0.09)
	tween.tween_property(_blocks[i], "rotation:y", -PI / 2.0 + _blocks[i].rotation.y, 0.16)
	tween.tween_property(_blocks[i], "position:y", SIDE / 2.0, 0.08)
	tween.tween_callback(_show)


## Only after somebody played with them, and only behind their back.
func tidy() -> void:
	var pier := Pier.of(self)
	if not _touched or pier == null or PierStoryModels.is_near(self, 3.0) or pier.is_watched(global_position + Vector3.UP * 0.1):
		return
	_touched = false
	turns[0] = 0
	turns[1] = 0
	turns[2] = 0
	_show()
