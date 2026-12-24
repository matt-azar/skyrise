class_name GymScoreboard
extends Prop
## The big bulb scoreboard on the elevator wall. Every bulb is one mesh drawn many
## times, and nothing runs while the numbers stand still. The origin is the middle
## of its lower edge.

const PITCH := 0.088
const BULB := 0.031
const FACE := 0.135
const LIT := Color(1.0, 0.62, 0.2)
const DARK := Color(0, 0, 0)
## Which bulbs of a five by seven block make each figure.
const FIGURES: Array[String] = [
	".###.#...##...##...##...##...#.###.", "..#...##....#....#....#....#...###.", ".###.#...#....#..##..#...#....#####",
	".###.#...#....#..##.....##...#.###.", "...#...##..#.#.#..#.#####...#....#.", "######....####.....#....##...#.###.",
	".###.#....#....####.#...##...#.###.", "#####....#...#...#....#....#....#..", ".###.#...##...#.###.#...##...#.###.",
	".###.#...##...#.####....#....#.###.",
]
const BLANK := -1

var _bulbs: MultiMesh
var _names: Array[Label3D] = []
var _title: Label3D
var _letters: Array[Label3D] = []
var _places: Array[Vector2] = [] # Middle of each figure: home, clock, visitor, period.
var _shown: Array[int] = []
var _colon := false
var _first := true


func _ready() -> void:
	add_to_group(&"gym_scoreboard")
	for x: float in [-2.42, -1.87, -1.32, -0.62, 0.17, 0.72, 1.32, 1.87, 2.42]:
		_places.append(Vector2(x, 1.42))
	_places.append(Vector2(0, 0.5))
	_shown.resize(_places.size())
	_shown.fill(BLANK - 1)
	_bulbs = MultiMesh.new()
	_bulbs.transform_format = MultiMesh.TRANSFORM_3D
	_bulbs.use_colors = true
	_bulbs.mesh = Shapes.sphere(Vector3(BULB, BULB, BULB) * 2.0, null, 8)
	_bulbs.instance_count = _places.size() * 35 + 2
	for i: int in _places.size() * 35:
		var place := _places[i / 35]
		var column := i % 35 % 5
		var row := i % 35 / 5
		_bulbs.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(place.x + (column - 2) * PITCH, place.y + (3 - row) * PITCH, FACE)))
	for i: int in 2:
		_bulbs.set_instance_transform(_places.size() * 35 + i, Transform3D(Basis.IDENTITY, Vector3(-0.225, 1.42 + (i - 0.5) * 0.26, FACE)))
	for i: int in _bulbs.instance_count:
		_bulbs.set_instance_color(i, DARK)
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = _bulbs
	var glass := ShaderMaterial.new()
	glass.shader = load("res://game/props/gym/court_bulb.gdshader") as Shader
	shown.material_override = glass
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shown.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(shown)
	for side: int in 2:
		var x := -1.87 + side * 3.74
		_names.append(words(["HOME", "VISITOR"][side], 0.3, Vector3(x, 2.05, FACE - 0.02), Color("f1ece0"), "round"))
		for i: int in 5:
			_letters.append(words("HORSE"[i], 0.32, Vector3(x + (i - 2) * 0.34, 0.5, FACE - 0.02), Color("33425f"), "bold"))
	words("PERIOD", 0.13, Vector3(0, 0.92, FACE - 0.02), Color("f1ece0"), "round")
	_title = words("", 0.24, Vector3(0, 2.07, FACE - 0.02), Color("f2b632"), "round")


func show_state(home: int, visitor: int, period: int, clock: float, letters: Array[int], title: String) -> void:
	var seconds := ceili(clock)
	var wanted: Array[int] = []
	for score: int in [home, visitor]:
		wanted.append(score / 100 if score > 99 else BLANK)
		wanted.append(score / 10 % 10 if score > 9 else BLANK)
		wanted.append(score % 10)
	var minutes := seconds / 60
	wanted = [wanted[0], wanted[1], wanted[2], minutes, seconds % 60 / 10, seconds % 10, wanted[3], wanted[4], wanted[5], period]
	var changed := false
	for i: int in wanted.size():
		if _shown[i] != wanted[i]:
			_shown[i] = wanted[i]
			_light(i, wanted[i])
			changed = true
	if not _colon:
		_colon = true
		for i: int in 2:
			_bulbs.set_instance_color(_places.size() * 35 + i, LIT)
	_title.text = title
	for i: int in 10:
		var lit := letters.size() == 2 and i % 5 < letters[i / 5]
		_letters[i].modulate = Color("ff9a3c") if lit else Color("33425f")
	if changed and not _first:
		sound("gym_court_relay", Vector3(0, 1.2, 0.2), 3.0, randf_range(0.95, 1.05))
	_first = false


func _light(place: int, figure: int) -> void:
	for i: int in 35:
		var lit := figure >= 0 and FIGURES[figure][i] == "#"
		_bulbs.set_instance_color(place * 35 + i, LIT if lit else DARK)
