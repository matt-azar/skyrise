class_name HauntedServiceCard
extends HauntedProp
## The order of service, on an easel. It ticks off what has been done.

const INKED := Color("2a1c20")
const TOP := 0.13
const LINE := 0.066

var _marks: Array[MeshInstance3D] = []
var _lines: Array[Label3D] = []
var _foot: Label3D


func _ready() -> void:
	var page := pivot(Vector3(0, 1.05, -0.004))
	page.rotation.x = deg_to_rad(-6.5)
	for edge: Array in [[Vector3(0.5, 0.004, 0.002), Vector3(0, 0.34, 0)], [Vector3(0.5, 0.004, 0.002), Vector3(0, -0.34, 0)], [Vector3(0.004, 0.68, 0.002), Vector3(-0.25, 0, 0)], [Vector3(0.004, 0.68, 0.002), Vector3(0.25, 0, 0)]]:
		box(edge[0], edge[1], "#1a1216 r0.8", page)
	words("Order of Service", 0.05, Vector3(0, 0.285, 0.002), INKED, "serif_bold", page)
	words("for JOSIAH MERROW, 1829 to 1899\ndone again, and properly", 0.026, Vector3(0, 0.215, 0.002), INKED, "serif", page)
	var steps: Array = HauntedService.data().steps
	for i: int in steps.size():
		var y := TOP - i * LINE
		var line := words("%d.  %s" % [i + 1, steps[i].say], 0.0265, Vector3(-0.185, y, 0.002), INKED, "serif", page)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_lines.append(line)
		box(Vector3(0.026, 0.026, 0.001), Vector3(-0.21, y - 0.001, 0.0015), "#1a1216 r0.8", page)
		box(Vector3(0.02, 0.02, 0.001), Vector3(-0.21, y - 0.001, 0.0022), "#e8dfc8 r0.9", page)
		var mark := tube([Vector3(-0.218, y + 0.002, 0.004), Vector3(-0.211, y - 0.009, 0.004), Vector3(-0.194, y + 0.02, 0.004)], 0.0022, "#7a1f2a r0.7", page)
		_marks.append(mark)
	_foot = words("", 0.03, Vector3(0, -0.29, 0.002), Color("5a2030"), "hand", page)
	var reading := station("Read the card", "", Vector3(0.6, 0.8, 0.1), Vector3(0, 1.05, 0), Vector3(0, 1.17, 0.72), Vector3(0, 1.03, 0))
	reading.event_name = &"item_read"
	HauntedService.when_restored(self, _write)
	var house := HauntedHouse.of(self)
	if house != null:
		house.news.connect(_on_news)


func _on_news(what: StringName, _about: Dictionary) -> void:
	if what == &"service":
		sound("pen_scratch", Vector3(0, 1.05, 0), -14.0)
		_write()
	elif what in [&"rested", &"toll"]:
		_write()


func _write() -> void:
	var house := HauntedHouse.of(self)
	var steps: Array = HauntedService.data().steps
	var left := 0
	for i: int in steps.size():
		var done := HauntedService.is_done(self, steps[i].id)
		_marks[i].visible = done
		_lines[i].modulate = Color(INKED, 0.55 if done else 1.0)
		left += 0 if done else 1
		if steps[i].id == "bell" and not done and house != null and house.memory.get("service_bell", 0) > 0:
			_lines[i].text = "%d.  %s (%d)" % [i + 1, steps[i].say, house.memory.service_bell]
	_foot.text = "Done properly.  J. M." if left == 0 else "Only the lid now." if left == 1 and not _marks[-1].visible else "Any order will do. The lid is last.\nHis hymns are marked in the hymnal."
