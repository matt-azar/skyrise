class_name DeepMap
extends Prop
## The keeper's map. It starts nearly blank, and whatever the player has walked or
## rowed through is inked in. A and D turn between the two levels. The origin is on
## the wall, behind the middle of the sheet.

const SHEET := Vector2(1.6, 1.06)
const PIXELS := Vector2i(1280, 848)

var page := 0
var _view: SubViewport
var _ink: Ink
var station_here: PropStation


func _ready() -> void:
	box(Vector3(SHEET.x + 0.12, SHEET.y + 0.12, 0.03), Vector3(0, 0, 0.015), "deep_wood_own")
	_view = SubViewport.new()
	_view.size = PIXELS
	_view.disable_3d = true
	add_child(_view)
	_ink = Ink.new()
	_ink.size = PIXELS
	_ink.owner_map = self
	_view.add_child(_ink)
	var quad := QuadMesh.new()
	quad.size = SHEET
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = _view.get_texture()
	paint.albedo_color = Color(0.86, 0.82, 0.74)
	paint.roughness = 0.9
	paint.emission_enabled = true
	paint.emission_texture = _view.get_texture()
	paint.emission_energy_multiplier = 0.1
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	quad.material = paint
	part(quad, Vector3(0, 0, 0.032))
	for x: float in [-0.76, 0.76]:
		for y: float in [-0.49, 0.49]:
			ball(0.012, Vector3(x, y, 0.036), "#8a7547 r0.36 m0.75")
	station_here = station("Read the keeper's map", "[A] [D]  Turn it over      [Esc]  Step away", Vector3(SHEET.x, SHEET.y, 0.1), Vector3(0, 0, 0.05), Vector3(0, 0, 1.02), Vector3.ZERO)
	station_here.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"left") or event.is_action_pressed(&"right"):
			page = 1 - page
			sound("page", Vector3.ZERO, -10.0)
			redraw())
	DeepWaters.of(self).changed.connect(func(_what: StringName) -> void: redraw())
	redraw()


func redraw() -> void:
	_ink.queue_redraw()
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE


class Ink extends Control:
	const SCALE := 11.6
	const BROWN := Color("4a3524")
	const NAMES := {
		"quay": "Quay", "pump_hall": "PUMPS", "lodge": "Lodge", "boathouse_w": "Boats", "lamp_store": "Lamps", "stairwell": "Down", "fallen": "Fell in, '51", "far_landing": "Far stair",
		"cistern": "THE GREAT CISTERN", "lock_side": "Lock", "sump_pool": "THE SUMP", "lost_pool": "found again", "west_cut": "", "long_2": "LONG CANAL",
		"dig": "Somebody digs", "piles": "Piles", "glass_room": "Glass", "lost_foot": "Up", "stair_foot": "Up", "last_room": "?", "oldest_s": "older", "second_s": "old", "third_s": "footings",
	}
	var owner_map: DeepMap

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("d9c79d"))
		for i: int in 60: # Damp.
			draw_circle(Vector2(fposmod(i * 397.0, size.x), fposmod(i * 211.0, size.y)), 30.0 + i % 7 * 14.0, Color(0.45, 0.34, 0.18, 0.035))
		var waters := DeepWaters.of(owner_map)
		if waters == null:
			return
		var hand := Lettering.font("hand")
		var storey := 1 - owner_map.page
		for room: Dictionary in DeepWaters.data().rooms:
			if int(room.storey) == storey:
				_room(room.id, room.rect, room.has("wet"), waters.seen.has(room.id))
		if storey == 1:
			_room("cistern", [22.5, -24, 50.5, 2.4], true, waters.seen.has("cistern"))
			if waters.seen.has("cistern"):
				for column: Array in DeepWaters.data().columns:
					draw_circle(_spot(column[0], column[1]), 3.0, BROWN)
			for place: Dictionary in DeepWaters.data().landings:
				if waters.done.has("moored:" + String(place.id)) or place.id == "quay":
					var at := _spot(place.at[0], place.at[1])
					draw_arc(at, 7.0, 0.0, TAU, 14, Color("8f2f22"), 2.5)
		else:
			if waters.seen.has("chamber"):
				_box(Rect2(_spot(-20, -15), Vector2(40, 30) * SCALE), Color("8f2f22"), 3.0)
				_box(Rect2(_spot(-8, -5.5), Vector2(16, 6.8) * SCALE), Color("8f2f22"), 2.0)
				draw_string(hand, _spot(-19, -10), "underneath. the same.", HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color("8f2f22"))
		var core := Rect2(_spot(-8, -5.5), Vector2(16, 6.8) * SCALE)
		_box(core, BROWN, 3.0)
		draw_string(hand, core.position + Vector2(38, 48), "the shaft", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, BROWN)
		draw_string(hand, Vector2(36, 66), "The Waterworks" if storey == 1 else "Below the Waterworks", HORIZONTAL_ALIGNMENT_LEFT, -1, 58, BROWN)
		draw_string(hand, Vector2(38, 104), "E. Hale, keeper. Fill in as you go." if storey == 1 else "I have not been to all of this.", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, BROWN)
		if storey == 1 and not waters.seen.has("lost_pool"):
			draw_string(hand, _spot(-36, 24), "there was a pool here", HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Color(0.29, 0.21, 0.14, 0.5))

	func _spot(x: float, z: float) -> Vector2:
		return Vector2((x + 52.0) * SCALE + 14.0, (z + 31.0) * SCALE + 56.0)

	func _room(id: String, rect: Array, wet: bool, known: bool) -> void:
		var area := Rect2(_spot(rect[0], rect[1]), Vector2(rect[2] - rect[0], rect[3] - rect[1]) * SCALE)
		if not known:
			return
		if wet:
			draw_rect(area, Color(0.24, 0.36, 0.38, 0.35))
			var y := area.position.y + 8.0
			while y < area.end.y - 3.0:
				draw_line(Vector2(area.position.x + 5.0 + fposmod(y * 3.7, 16.0), y), Vector2(area.end.x - 5.0 - fposmod(y * 5.3, 20.0), y + 1.0), Color(0.2, 0.3, 0.32, 0.4), 1.4)
				y += 11.0
		else:
			_box(area, BROWN, 2.2)
		var label: String = NAMES.get(id, "")
		if not label.is_empty():
			var font := Lettering.font("hand")
			var text_size := 30 if label == label.to_upper() and label.length() > 3 else 24
			var wide := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size).x
			draw_string(font, area.get_center() + Vector2(-wide / 2.0, 8.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, text_size, BROWN)

	## A rectangle by an unsteady hand.
	func _box(area: Rect2, color: Color, wide: float) -> void:
		var corners: Array[Vector2] = [area.position, Vector2(area.end.x, area.position.y), area.end, Vector2(area.position.x, area.end.y)]
		for i: int in 4:
			var from := corners[i]
			var to := corners[(i + 1) % 4]
			var line := PackedVector2Array()
			var steps := maxi(int(from.distance_to(to) / 26.0), 2)
			for j: int in steps + 1:
				var at := from.lerp(to, float(j) / steps)
				line.append(at + Vector2(sin(at.x * 0.31 + at.y * 0.17), cos(at.x * 0.23 + at.y * 0.29)) * 1.6)
			draw_polyline(line, color, wide, true)
