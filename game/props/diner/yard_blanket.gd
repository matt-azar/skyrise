class_name DinerYardBlanket
extends Prop
## A blanket on the grass to lie on, and Ruthie's notebook, which ticks off what has
## been seen in the sky.

const PIXELS := Vector2i(620, 800)

var bed: PierSeat
var _sheet: ManagerSheet


func _ready() -> void:
	var mount := pivot(Vector3(0, 0, -0.1))
	mount.rotation.x = deg_to_rad(58)
	bed = PierSeat.add(self, "Lie down and look up", "[Esc]  Get up", Vector3(1.0, 0.24, 1.3), Vector3(-0.1, 0.1, -0.15), mount, Vector3(0, 0.2, 0.2))
	bed.name = "Bed"
	_sheet = DinerYard.page(self, PIXELS, Vector2(0.17, 0.22), Vector3(0.44, 0.052, 0.62), Vector3(-90, 12, 0), _paint, 0.22)
	var read := station("Read Ruthie's notebook", "[Esc]  Put it down", Vector3(0.24, 0.1, 0.28), Vector3(0.44, 0.06, 0.62), Vector3(0.44, 0.36, 0.7), Vector3(0.44, 0.05, 0.62))
	read.name = "Notebook"
	read.view.rotation = Vector3(-deg_to_rad(78), deg_to_rad(12), 0)
	read.view.position = Vector3(0.455, 0.34, 0.69) - read.position
	read.field_of_view = 48.0
	FloorManager.when_complete(func() -> void:
		var watch := DinerMoonwatch.of(self)
		if watch != null:
			watch.sighted.connect(func(_id: String) -> void: _sheet.redraw()))
	read.began.connect(_sheet_again)
	Blocks.light_from_probes(self)


func _sheet_again() -> void:
	_sheet.redraw()


func _paint(on: Control) -> void:
	var pencil := Color("34383f")
	on.draw_rect(Rect2(Vector2.ZERO, on.size), Color("efe8d4"))
	for i: int in 15:
		on.draw_line(Vector2(0, 118 + i * 46), Vector2(620, 118 + i * 46), Color(0.4, 0.55, 0.75, 0.4), 1.5)
	on.draw_line(Vector2(74, 0), Vector2(74, 800), Color(0.8, 0.35, 0.35, 0.5), 1.5)
	DinerYard.write(on, "THINGS THAT CROSS THE SKY", Vector2(84, 66), 46, pencil)
	DinerYard.write(on, "by Ruthie Tarrant, 9.  Private.", Vector2(84, 108), 36, pencil)
	var watch := DinerMoonwatch.of(self)
	for i: int in DinerMoonwatch.SIGHTINGS.size():
		var sighting := DinerMoonwatch.SIGHTINGS[i]
		var y := 164.0 + i * 70.0
		DinerYard.write(on, "%d" % (i + 1), Vector2(30, y), 42, pencil)
		var line := String(sighting.title)
		DinerYard.write(on, line, Vector2(86, y), 40 if line.length() < 32 else 36, pencil)
		if watch != null and sighting.id in watch.sightings:
			on.draw_polyline(PackedVector2Array([Vector2(556, y - 14), Vector2(570, y), Vector2(598, y - 34)]), Color("b5302a"), 5.0, true)
	DinerYard.write(on, "If you see all of them you win.", Vector2(86, 676), 40, pencil)
	DinerYard.write(on, "Then lie down and don't talk.", Vector2(86, 722), 40, pencil)
