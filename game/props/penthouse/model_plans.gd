extends Prop
## A blueprint drawn from the building's own data: the plan of one storey of the
## penthouse, or the whole tower seen from the front.

## "plan" for a storey, "tower" for the front of the building.
@export var sheet := "plan"
@export var storey := 0
@export var wide := 1.16
@export var high := 0.86

const WIDTH := 1400


func _ready() -> void:
	var size := Vector2(wide, high)
	var page := SubViewport.new()
	page.size = Vector2i(WIDTH, roundi(WIDTH * size.y / size.x))
	page.disable_3d = true
	add_child(page)
	var drawing := Drawing.new()
	drawing.sheet = sheet
	drawing.storey = storey
	drawing.size = page.size
	page.add_child(drawing)
	page.render_target_update_mode = SubViewport.UPDATE_ONCE
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = page.get_texture()
	paper.roughness = 0.9
	paper.emission_enabled = true
	paper.emission_texture = page.get_texture()
	paper.emission_energy_multiplier = 0.12
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = paper
	part(quad, Vector3(0, 0, 0.006))
	for x: float in [-0.5, 0.5]:
		for y: float in [-0.5, 0.5]: # Brass pins.
			ball(0.008, Vector3(x * (size.x - 0.05), y * (size.y - 0.05), 0.01), "pent_brass")
	var away := maxf(size.y, size.x / 1.6) * 0.54 / tan(deg_to_rad(25.0))
	var reading := station("Study the plan" if sheet == "plan" else "Study the drawing", "[Esc]  Step back", Vector3(size.x, size.y, 0.04), Vector3(0, 0, 0.02), Vector3(0, 0, away), Vector3.ZERO)
	reading.field_of_view = 50.0
	reading.event_name = &"item_read"


class Drawing extends Control:
	const PAPER := Color("1b3350")
	const LINE := Color("d6e2ea")
	const PENCIL := Color("f2c98a")

	var sheet := "plan"
	var storey := 0

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), PAPER)
		for i: int in range(0, int(size.x), 35):
			draw_line(Vector2(i, 0), Vector2(i, size.y), Color(LINE, 0.05), 1.0)
		for i: int in range(0, int(size.y), 35):
			draw_line(Vector2(0, i), Vector2(size.x, i), Color(LINE, 0.05), 1.0)
		draw_rect(Rect2(Vector2.ONE * 22, size - Vector2.ONE * 44), LINE, false, 3.0)
		if sheet == "plan":
			_draw_plan()
		else:
			_draw_tower()

	func _draw_plan() -> void:
		var storeys := PenthouseMini.read({}, false)
		if storey >= storeys.size():
			return
		var plan := storeys[storey]
		var scale_by := minf((size.x - 160.0) / 40.0, (size.y - 240.0) / 30.0)
		var middle := Vector2(size.x / 2.0, (size.y - 90.0) / 2.0)
		var serif := Lettering.font("serif")
		var hand := Lettering.font("hand")
		for id: String in plan.rooms:
			var area := plan.rooms[id]
			var here := Rect2(middle + area.position * scale_by, area.size * scale_by)
			if id == "model_room": # Not on any plan but this one, and only in pencil.
				for i: int in 16:
					var x := here.position.x + here.size.x * i / 16.0
					draw_line(Vector2(x, here.end.y), Vector2(minf(x + here.size.y * 0.5, here.end.x), here.position.y), Color(LINE, 0.35), 1.5, true)
				draw_multiline_string(hand, here.position + Vector2(16, 52), "8 m by 5 m,\nnot on the plan", HORIZONTAL_ALIGNMENT_LEFT, here.size.x, 33, 2, PENCIL)
				continue
			draw_string(serif, here.get_center() + Vector2(-150, 4), id.replace("_", " ").to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 300, 25 if area.size.x > 5.0 else 18, LINE)
			draw_string(serif, here.get_center() + Vector2(-150, 32), "%.1f × %.1f" % [area.size.x, area.size.y], HORIZONTAL_ALIGNMENT_CENTER, 300, 19, Color(LINE, 0.65))
		for wall: Dictionary in plan.walls:
			var from := middle + Vector2(wall.from[0], wall.from[1]) * scale_by
			var to := middle + Vector2(wall.to[0], wall.to[1]) * scale_by
			var way := (to - from).normalized()
			var thin: bool = wall.has("windows")
			draw_line(from, to, LINE, 3.0 if thin else 8.0, true)
			if thin:
				draw_line(from + way.orthogonal() * 5.0, to + way.orthogonal() * 5.0, LINE, 2.0, true)
			for opening: Dictionary in wall.get("openings", []):
				if opening.kind == "window":
					continue
				var a: Vector2 = from + way * float(opening.at - opening.width / 2.0) * scale_by
				var b: Vector2 = from + way * float(opening.at + opening.width / 2.0) * scale_by
				draw_line(a, b, PAPER, 11.0)
				if opening.kind == "door": # And the way it swings.
					var wide := a.distance_to(b)
					draw_line(a, a + way.orthogonal() * wide, LINE, 2.0, true)
					draw_arc(a, wide, way.angle(), way.orthogonal().angle(), 16, Color(LINE, 0.6), 1.5, true)
		var deco := Lettering.font("deco")
		draw_string(deco, Vector2(60, size.y - 62), "PENTHOUSE", HORIZONTAL_ALIGNMENT_LEFT, -1, 58, LINE)
		draw_string(serif, Vector2(470, size.y - 66), "Lower storey, level 80" if storey == 0 else "Upper storey", HORIZONTAL_ALIGNMENT_LEFT, -1, 32, LINE)
		draw_string(hand, Vector2(size.x - 420, size.y - 60), "made for two.  A.V.", HORIZONTAL_ALIGNMENT_RIGHT, 370, 50, PENCIL)

	func _draw_tower() -> void:
		var serif := Lettering.font("serif")
		var hand := Lettering.font("hand")
		var foot := size.y - 150.0
		var unit := (size.y - 330.0) / 3.36
		var middle := size.x * 0.4
		draw_line(Vector2(60, foot), Vector2(size.x - 60, foot), LINE, 4.0)
		var shaft := 0.4 * unit
		var top := foot - Building.elevation(82) * 0.01 * unit
		draw_rect(Rect2(middle - shaft / 2.0, top, shaft, foot - top), LINE, false, 3.0)
		for i: int in range(1, 14):
			var x := middle - shaft / 2.0 + shaft * i / 14.0
			draw_line(Vector2(x, top), Vector2(x, foot), Color(LINE, 0.55 if i % 2 == 0 else 0.25), 1.5)
		for step: Array in [[0.3, 0.03], [0.2, 0.05], [0.11, 0.07]]:
			var wide := float(step[0]) * unit
			draw_rect(Rect2(middle - wide / 2.0, top - float(step[1]) * unit, wide, float(step[1]) * unit), LINE, false, 2.5)
		draw_line(Vector2(middle, top - 0.07 * unit), Vector2(middle, top - 0.17 * unit), LINE, 3.0)
		var called: Dictionary = Building.data().get("directory", {})
		var last := foot + 18.0 # The first label clears the ground line.
		for stop: Dictionary in Building.stops_above_ground():
			if int(stop.get("storey", 0)) > 0:
				continue # One label for each floor, however many storeys it has.
			var id := String(stop.floor)
			var highest := String(Building.storeys(id)[-1].label)
			var numbers := String(stop.label) if highest == String(stop.label) else "%s–%s" % [stop.label, highest]
			var at := foot - Building.elevation(int(stop.level)) * 0.01 * unit - 0.02 * unit
			var y := minf(at, last - 36.0) # Close floors keep their labels apart.
			last = y
			draw_line(Vector2(middle + 0.215 * unit, at), Vector2(middle + 0.44 * unit, y), LINE, 2.0, true)
			draw_string(serif, Vector2(middle + 0.47 * unit, y + 9), "%s   %s" % [numbers, called.get(id, stop.name) if Visited.has_floor(id) else Visited.UNKNOWN], HORIZONTAL_ALIGNMENT_LEFT, -1, 30, LINE)
		draw_string(hand, Vector2(70, foot - 2.4 * unit), "no stairs drawn", HORIZONTAL_ALIGNMENT_LEFT, -1, 50, PENCIL)
		draw_string(hand, Vector2(70, foot - 2.4 * unit + 54), "past 80. Built anyway.", HORIZONTAL_ALIGNMENT_LEFT, -1, 50, PENCIL)
		draw_string(Lettering.font("deco"), Vector2(60, size.y - 62), "THE TOWER, 1 : 100", HORIZONTAL_ALIGNMENT_LEFT, -1, 58, LINE)
