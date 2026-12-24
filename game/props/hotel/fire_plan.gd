extends Prop
## A framed plan of one storey with the way out, drawn from the floor's own data.
## Some of what it shows is not there, and one room that is there is missing.

@export var storey := 2
## Where this plan hangs, as x and z in the floor's plan.
@export var here: Array = [0.0, 0.0]

const SHEET := Vector2i(1040, 800)

var _station: PropStation


func _ready() -> void:
	var sheet := SubViewport.new()
	sheet.size = SHEET
	sheet.disable_3d = true
	sheet.msaa_2d = Viewport.MSAA_2X
	sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(sheet)
	var plan := Plan.new()
	plan.storey = storey
	plan.here = Vector2(here[0], here[1])
	plan.size = SHEET
	sheet.add_child(plan)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.65, 0.5)
	var ink := StandardMaterial3D.new()
	ink.albedo_texture = sheet.get_texture()
	ink.emission_enabled = true
	ink.emission_texture = sheet.get_texture()
	ink.emission_energy_multiplier = 0.12
	ink.roughness = 0.5
	ink.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	quad.material = ink
	part(quad, Vector3(0, 0, 0.0245))
	_station = station("Read the fire plan", "[E]  Step away", Vector3(0.72, 0.56, 0.05), Vector3(0, 0, 0.03), Vector3(0, 0, 0.44), Vector3.ZERO)
	_station.event_name = &"item_read"
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"interact"):
			_station.leave())


class Plan extends Control:
	var storey := 0
	var here := Vector2.ZERO

	const INK := Color("#2a2420")
	const RED := Color("#a3281e")
	const SCALE := 20.0
	const MIDDLE := Vector2(520, 414)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#ece2c8"))
		draw_rect(Rect2(Vector2(14, 14), size - Vector2(28, 28)), INK, false, 3.0)
		var level := 22 + storey
		_text("IN CASE OF FIRE", Vector2(520, 62), 40, "deco", RED)
		_text("The Evenholm, level %d" % level, Vector2(520, 90), 24, "serif", INK)
		var data := Building.read_json("res://data/floors/hotel.json")
		for wall: Dictionary in data.walls:
			if int(wall.get("storey", 0)) == storey and not (storey == 3 and String(wall.id).begins_with("motel_") and wall.id != "motel_front"):
				_wall(wall)
		var well := Rect2(_at(-7, 6.5), Vector2(14, 8.35) * SCALE)
		draw_rect(well, Color("#d8ccb0"))
		draw_rect(well, INK, false, 1.5)
		_text("Open below", _at(0, 13.2), 18, "serif", INK)
		for flight: Dictionary in data.stairs:
			if int(flight.get("storey", 0)) == storey - 1:
				_stairs(flight)
		draw_rect(Rect2(_at(-1.1, -1.1), Vector2(2.2, 2.4) * SCALE), INK, false, 2.0)
		_text("Elevator", _at(0, -1.8), 18, "serif", INK)
		_text("Do not use", _at(0, 0.3), 12, "serif", RED)
		for room: Dictionary in data.rooms:
			if int(room.get("storey", 0)) != storey or room.id == "room_2508":
				continue
			var rect: Array = room.rect
			var name_of := String(room.id).trim_prefix("room_")
			if name_of.is_valid_int():
				_text(name_of, _at((rect[0] + rect[2]) / 2.0, (rect[1] + rect[3]) / 2.0), 22, "deco", INK)
			elif storey < 2 and not name_of.begins_with("s") and name_of != "gallery" and name_of != "hall":
				_text(name_of.replace("_", " ").capitalize(), _at((rect[0] + rect[2]) / 2.0, (rect[1] + rect[3]) / 2.0), 22, "serif", INK)
		if storey == 2: # Three rooms on this plan are not in the building.
			_text("2407", _at(-15, 8), 22, "deco", INK)
			for i: int in 3:
				var z := 7.3 + i * 2.55
				draw_rect(Rect2(_at(10, z), Vector2(10, 2.55) * SCALE), INK, false, 3.0)
				_text(str(2408 + i), _at(15, z + 1.6), 22, "deco", INK)
		# The way out, along the hall and down.
		var side := signf(here.x)
		var foot: float = [0.0, 2.4, -4.4, 4.4][storey]
		var way: Array[Vector2] = [here, Vector2(side * 8.7, 2.6), Vector2(foot, 3.2), Vector2(foot, 6.2)]
		for i: int in way.size() - 1:
			draw_dashed_line(_at(way[i].x, way[i].y), _at(way[i + 1].x, way[i + 1].y), RED, 4.0, 12.0)
		var tip := _at(foot, 6.7)
		draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-9, -16), tip + Vector2(9, -16)]), RED)
		draw_circle(_at(here.x, here.y), 9.0, RED, true, -1.0, true)
		_text("You are here", _at(here.x, here.y) + Vector2(side * 66, -14), 18, "serif", RED)
		_text("Leave by the stairs. Walk. Close every door behind you, including the ones you did not open.", Vector2(520, 758), 20, "serif", INK)

	func _at(x: float, z: float) -> Vector2:
		return MIDDLE + Vector2(x, z) * Vector2(SCALE, SCALE)

	func _wall(wall: Dictionary) -> void:
		var from := Vector2(wall.from[0], wall.from[1])
		var to := Vector2(wall.to[0], wall.to[1])
		var along := (to - from).normalized()
		var start := 0.0
		var gaps: Array = (wall.get("openings", []) as Array).duplicate()
		gaps.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.at < b.at)
		for gap: Dictionary in gaps:
			if storey == 3 and wall.id == "motel_front":
				break # Nobody has drawn a door here.
			_line(from + along * start, from + along * (gap.at - gap.width / 2.0))
			start = gap.at + gap.width / 2.0
		_line(from + along * start, to)

	func _line(a: Vector2, b: Vector2) -> void:
		draw_line(_at(a.x, a.y), _at(b.x, b.y), INK, 3.0, true)

	func _stairs(flight: Dictionary) -> void:
		var wide := float(flight.width)
		var down := Vector2(0, 1.0 if int(flight.yaw) == 180 else -1.0)
		for i: int in 11:
			var mid := Vector2(flight.at[0], flight.at[1]) + down * float(flight.run) * i / 10.0
			draw_line(_at(mid.x - wide / 2.0, mid.y), _at(mid.x + wide / 2.0, mid.y), INK, 1.5, true)

	func _text(words_: String, at: Vector2, points: int, font: String, color: Color) -> void:
		var face := Lettering.font(font)
		var wide := face.get_string_size(words_, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
		draw_string(face, at - Vector2(wide / 2.0, 0), words_, HORIZONTAL_ALIGNMENT_LEFT, -1, points, color)
