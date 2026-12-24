class_name CathedralNaveRoundBook
extends Prop
## The verger's round book by the elevator. It lists Cathedral.ROUND, with where each duty is,
## and shows a tick for each the player has seen to.

const DATA := "res://data/cathedral/nave_round.json"

var _where: Dictionary = {}
var _leaves: CathedralNaveLeaves
var _station: PropStation


func _ready() -> void:
	_where = Building.read_json(DATA).where
	var slope := pivot(Vector3(0, 1.112, 0))
	slope.rotation_degrees.x = 20.0
	_leaves = CathedralNaveLeaves.make(slope, Vector3.ZERO, Vector2(0.60, 0.43), _paint)
	_station = station("Read the round book", "[Esc]  Step away", Vector3(0.8, 0.3, 0.5), Vector3(0, 1.17, 0), Vector3(0, 1.66, 0.33), Vector3(0, 1.13, 0.015))
	_station.field_of_view = 60.0
	_station.began.connect(func() -> void: sound("page", _station.position, -12.0))
	FloorManager.when_complete(func() -> void:
		var here := Cathedral.of(self)
		if here != null:
			here.changed.connect(_leaves.redraw)
			here.restored.connect(_leaves.redraw)
			_leaves.redraw())


func _paint(on: Control) -> void:
	CathedralNaveLeaves.fill(on)
	var here := Cathedral.of(self)
	var half := on.size.x / 2.0
	var ids := Cathedral.ROUND.keys()
	var each := ceili(ids.size() / 2.0)
	var tall := (on.size.y - 190.0) / each
	CathedralNaveLeaves.write(on, "The Round", Vector2(64, 26), half - 120, "serif_bold", 50, Color("7a2a22"))
	CathedralNaveLeaves.write(on, "Any order. No hurry.", Vector2(half + 56, 36), half - 120, "hand", 44, Color("2a2a58"), HORIZONTAL_ALIGNMENT_RIGHT)
	on.draw_line(Vector2(64, 96), Vector2(half - 60, 96), Color("7a2a22"), 2.0)
	on.draw_line(Vector2(half + 56, 96), Vector2(on.size.x - 64, 96), Color("7a2a22"), 2.0)
	var done := 0
	for i: int in ids.size():
		var x := 64.0 if i < each else half + 56.0
		var y := 108.0 + (i % each) * tall
		on.draw_rect(Rect2(x, y + 10, 30, 30), Color("5a4c3c"), false, 2.0)
		if here != null and here.has_kept(ids[i]):
			done += 1
			on.draw_polyline(PackedVector2Array([Vector2(x + 4, y + 22), Vector2(x + 13, y + 38), Vector2(x + 25, y + 12), Vector2(x + 40, y - 4)]), Color("1f3f94"), 6.0, true)
		CathedralNaveLeaves.write(on, Cathedral.ROUND[ids[i]], Vector2(x + 50, y), half - 170, "serif", 31)
		CathedralNaveLeaves.write(on, _where.get(ids[i], ""), Vector2(x + 50, y + 37), half - 170, "serif_italic", 24, Color("6a5c48"))
	var foot := "Nothing yet today. Start anywhere." if done == 0 else "All seen to. Thank you. Sit down a while. T." if done == ids.size() else "%d of %d seen to. Thank you. T." % [done, ids.size()]
	CathedralNaveLeaves.write(on, foot, Vector2(half + 56, on.size.y - 72), half - 120, "hand", 42, Color("2a2a58"), HORIZONTAL_ALIGNMENT_RIGHT)
