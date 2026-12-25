class_name SchoolPapers
extends Prop
## Paper on a wall: a cork board full of drawings and notices, or one sheet
## taped up. Looking brings the nearest sheet close, and A and D go on from there.

## Names from data/school/pictures.json, in rows.
@export var pictures: Array = []
@export var columns := 4
## Height of each sheet in meters.
@export var tall := 0.3
@export var gap := 0.07
## Paper cut in scallops around the edge, and cork behind. Without it the sheets
## are taped to the wall.
@export var border := "#d9a21f r0.9"
@export var cork := true
@export var eyes := 0.0 # How close to look, or 0 for whatever fits.

var _spots: Array[Vector3] = []
var _station: PropStation
var _now := 0


func _ready() -> void:
	var cells: Array[Array] = []
	var wide := 0.0
	for id: Variant in pictures:
		wide = maxf(wide, tall * float(SchoolKit.about(String(id)).shape))
	var rows := ceili(float(pictures.size()) / columns)
	var full := Vector2(columns * (wide + gap) + gap, rows * (tall + gap) + gap)
	if cork:
		cells.append([Blocks.box_mesh(Vector3(full.x + 0.1, full.y + 0.1, 0.02), "school_cork"), SchoolKit.at(0, 0, 0.01)])
		cells.append([_scallops(full + Vector2.ONE * 0.1), SchoolKit.at(0, 0, 0.022)])
		for side: float in [-1.0, 1.0]:
			cells.append([Blocks.rounded_mesh(Vector3(full.x + 0.15, 0.032, 0.03), 0.007, "maple"), SchoolKit.at(0, side * (full.y / 2.0 + 0.06), 0.015)])
			cells.append([Blocks.rounded_mesh(Vector3(0.032, full.y + 0.15, 0.028), 0.007, "maple"), SchoolKit.at(side * (full.x / 2.0 + 0.06), 0, 0.015)])
	var z := 0.024 if cork else 0.004
	for i: int in pictures.size():
		var id := String(pictures[i])
		var across := mini(columns, pictures.size() - i / columns * columns)
		var spot := Vector3((i % columns - (across - 1) / 2.0) * (wide + gap), full.y / 2.0 - gap - tall / 2.0 - (i / columns) * (tall + gap), z)
		var size := Vector2(tall * float(SchoolKit.about(id).shape), tall)
		var tilt := sin(i * 7.3 + pictures.size()) * 0.035 if pictures.size() > 1 else 0.0
		cells.append([SchoolKit.picture(id, size), SchoolKit.at(spot.x, spot.y, spot.z, Vector3(0, 0, tilt))])
		if cork:
			cells.append([Shapes.sphere(Vector3(0.012, 0.012, 0.012), Blocks.material(["#b23a2c r0.3", "#3a6f9c r0.3", "#e3b02e r0.3"][i % 3]), 6), SchoolKit.at(spot.x, spot.y + tall / 2.0 - 0.015, z + 0.005)])
		else:
			for side: float in [-1.0, 1.0]:
				cells.append([Blocks.box_mesh(Vector3(0.05, 0.018, 0.0006), "#e9dfb8 r0.6"), SchoolKit.at(spot.x + side * (size.x / 2.0 - 0.01), spot.y + tall / 2.0 - 0.008, z + 0.0006, Vector3(0, 0, side * 0.7))])
		_spots.append(spot)
	part(SchoolKit.join(cells), Vector3.ZERO)
	var many := pictures.size() > 1
	_station = station("Look closer", "[A] [D]  The next one      [Esc]  Step back" if many else "[Esc]  Step back", Vector3(full.x, full.y, 0.05), Vector3(0, 0, 0.03), Vector3(0, 0, 1), Vector3.ZERO)
	_station.event_name = &"item_read"
	_station.began.connect(func() -> void:
		var look := _station.player.camera.global_transform
		var plane := Plane(global_basis.z.normalized(), global_position)
		var hit: Variant = plane.intersects_ray(look.origin, -look.basis.z)
		var from: Vector3 = to_local(hit) if hit != null else Vector3.ZERO
		var best := 0
		for i: int in _spots.size():
			if _spots[i].distance_to(from) < _spots[best].distance_to(from):
				best = i
		show_one(best))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"right"):
			show_one(posmod(_now + 1, _spots.size()))
		elif event.is_action_pressed(&"left"):
			show_one(posmod(_now - 1, _spots.size())))


func show_one(which: int) -> void:
	_now = which
	var away := eyes if eyes > 0.0 else tall * 0.95
	_station.view.position = _spots[which] + Vector3(0, 0, away) - _station.position
	_station.view.rotation = Vector3.ZERO
	var line := SchoolKit.says(String(pictures[which]))
	if not line.is_empty():
		Captions.say(self, line)


func _scallops(full: Vector2) -> ArrayMesh:
	var pieces: Array[Array] = []
	var one := Blocks.cylinder_mesh(Vector3(0.075, 0.002, 0.075), border)
	one.radial_segments = 10
	for i: int in ceili(full.x / 0.06) + 1:
		for side: float in [-1.0, 1.0]:
			pieces.append([one, SchoolKit.at(-full.x / 2.0 + i * full.x / ceili(full.x / 0.06), side * full.y / 2.0, 0, Vector3(PI / 2.0, 0, 0))])
	for i: int in range(1, ceili(full.y / 0.06)):
		for side: float in [-1.0, 1.0]:
			pieces.append([one, SchoolKit.at(side * full.x / 2.0, -full.y / 2.0 + i * full.y / ceili(full.y / 0.06), 0, Vector3(PI / 2.0, 0, 0))])
	return SchoolKit.join(pieces)
