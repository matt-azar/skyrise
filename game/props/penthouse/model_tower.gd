extends Prop
## This tower at 1:100, with the nearest streets around it. One window is lit,
## on whatever level the player is on. The brass dial goes through every level.

const SCALE := 0.01
const PLINTH := 0.12 # How high the streets lie.
const TIERS: Array[Array] = [ # Up to this level, and half its width and depth.
	[4, 0.285, 0.235], [10, 0.262, 0.212], [24, 0.243, 0.193], [44, 0.226, 0.176], [66, 0.212, 0.162], [81, 0.2, 0.15],
]
const SITE := Rect2(-0.62, -0.55, 1.24, 1.1)

var level := 80

var _top := 81
var _paint: ShaderMaterial
var _station: PropStation
var _number: Label3D
var _title: Label3D
var _needle: Node3D
var _eye := 1.5
var _until_step := 0.0


func _ready() -> void:
	_paint = ShaderMaterial.new()
	_paint.shader = preload("res://game/props/penthouse/model_tower.gdshader")
	_paint.set_shader_parameter(&"storey", float(Building.data().storey_height) * SCALE)
	_paint.set_shader_parameter(&"lobby", float(Building.data().lobby_height) * SCALE)
	_build_tower()
	await FloorManager.breathe(self)
	_build_streets()
	await FloorManager.breathe(self)
	# The dial stands at the front edge of the plinth.
	var dial := pivot(Vector3(0, 0.95, 0.86))
	dial.rotation.x = -0.75
	cylinder(0.115, 0.02, Vector3.ZERO, "pent_brass", dial).rotation.x = PI / 2.0
	cylinder(0.1, 0.004, Vector3(0, 0, 0.012), "pent_cream", dial).rotation.x = PI / 2.0
	for i: int in 41:
		var turn := deg_to_rad(-150.0 + i * 7.5)
		var mark := box(Vector3(0.0016, 0.012 if i % 5 == 0 else 0.007, 0.001), Vector3(sin(turn) * 0.09, cos(turn) * 0.09, 0.0145), "#2a1c10 r0.8", dial)
		mark.rotation.z = -turn
		if i % 5 == 0:
			words("L" if i == 0 else str(i * 2), 0.014, Vector3(sin(turn) * 0.072, cos(turn) * 0.072, 0.0145), Color("2a1c10"), "deco", dial)
		await FloorManager.breathe(self)
	_needle = pivot(Vector3(0, 0, 0.02), dial)
	rounded(Vector3(0.007, 0.075, 0.004), 0.0015, Vector3(0, 0.034, 0), "pent_rust", _needle)
	cylinder(0.03, 0.03, Vector3(0, 0, 0.012), "pent_brass", _needle).rotation.x = PI / 2.0
	rounded(Vector3(0.05, 0.012, 0.014), 0.004, Vector3(0, 0, 0.03), "pent_walnut", _needle)
	_number = words("", 0.075, Vector3(0, 0.0, 0), Color("ffd79a"), "deco")
	_title = words("", 0.03, Vector3(0, 0.0, 0), Color("e8c890"), "serif")
	_number.hide()
	_title.hide()
	_station = station("Turn the brass dial", "[A] [D]  Next stop   [W] [S]  One level   [Esc]  Step back", Vector3(0.34, 0.3, 0.3), Vector3(0, 0.98, 0.88), Vector3(0, 1.62, 1.25), Vector3(0, 1.4, 0))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_begin)
	_station.finished.connect(func() -> void:
		_number.hide()
		_title.hide()
		_show_here())
	Blocks.light_from_probes(self)
	_show_here()


func _build_tower() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var low := 0.0
	for tier: Array in TIERS:
		var high := _height(int(tier[0]) + 1)
		_block(tool, Vector3(tier[1] * 2.0, high - low, tier[2] * 2.0), Vector3(0, (low + high) / 2.0, 0))
		low = high
	var mesh := tool.commit()
	mesh.surface_set_material(0, _paint)
	part(mesh, Vector3(0, PLINTH, 0)).name = "Tower"
	low = 0.0
	for tier: Array in TIERS: # A brass edge on every setback.
		low = _height(int(tier[0]) + 1)
		box(Vector3(tier[1] * 2.0 + 0.008, 0.007, tier[2] * 2.0 + 0.008), Vector3(0, PLINTH + low, 0), "pent_brass")
	var crown := PLINTH + low
	for step: Array in [[0.15, 0.1, 0.03], [0.1, 0.065, 0.055], [0.055, 0.035, 0.075]]:
		box(Vector3(step[0] * 2.0, step[2], step[1] * 2.0), Vector3(0, crown + step[2] / 2.0, 0), "#8f7d5e r0.6")
	cylinder(0.004, 0.09, Vector3(0, crown + 0.115, 0), "pent_brass")


static func _block(tool: SurfaceTool, size: Vector3, at: Vector3) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	tool.append_from(Shapes.loose(mesh), 0, Transform3D(Basis.IDENTITY, at))


## The real buildings next door, cut off where the table ends. The tallest
## are left as empty lots with a pin.
func _build_streets() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var edge := PackedVector2Array([SITE.position, Vector2(SITE.end.x, SITE.position.y), SITE.end, Vector2(SITE.position.x, SITE.end.y)])
	var ours := Rect2(-0.3, -0.25, 0.6, 0.5)
	for building: Array in Building.read_json("res://data/city/buildings.json").buildings:
		if absf(building[3][0]) > 1600.0 or absf(building[3][1]) > 1600.0:
			continue
		var ring := CityBuilder.points_of(building[3])
		for i: int in ring.size():
			ring[i] *= SCALE
		for piece: PackedVector2Array in Geometry2D.intersect_polygons(ring, edge):
			var bounds := Rect2(piece[0], Vector2.ZERO)
			for point: Vector2 in piece:
				bounds = bounds.expand(point)
			if bounds.intersects(ours) or minf(bounds.size.x, bounds.size.y) < 0.02:
				continue
			var tall := float(building[2]) * SCALE
			if tall > (0.65 if bounds.get_center().y > 0.0 else 1.9): # Nor may one hide the tower.
				cylinder(0.003, 0.12, Vector3(bounds.get_center().x, PLINTH + 0.06, bounds.get_center().y), "pent_brass")
				ball(0.008, Vector3(bounds.get_center().x, PLINTH + 0.125, bounds.get_center().y), "pent_rust")
				continue
			var up := Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, tall / 2.0, 0))
			tool.append_from(Shapes.loose(Shapes.prism(piece, tall, null)), 0, up)
	var mesh := tool.commit()
	mesh.surface_set_material(0, Blocks.material("#6e5a44 r0.75"))
	part(mesh, Vector3(0, PLINTH, 0)).name = "Streets"


static func _height(of_level: int) -> float:
	return Building.elevation(of_level) * SCALE


func _begin() -> void:
	level = _here()
	_number.show()
	_title.show()
	_eye = PLINTH + _height(level)
	_show(level, true)


## The level the player is on. Upstairs in the penthouse counts as the next one.
func _here() -> int:
	var floors := FloorManager.containing(self)
	if floors == null:
		return _top
	var up := 0
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player != null and player.global_position.y - floors.global_position.y - Building.elevation(floors.level) > 3.0:
		up = 1
	return mini(floors.level + up, _top)


func _show_here() -> void:
	level = _here()
	_paint.set_shader_parameter(&"whole", 0.0)
	_paint.set_shader_parameter(&"lit_level", float(level))
	_turn_needle(true)


func _turn_needle(instant := false) -> void:
	var turn := -deg_to_rad(-150.0 + (level if level > 1 else 0) * 3.75)
	if instant:
		_needle.rotation.z = turn
	else:
		create_tween().tween_property(_needle, "rotation:z", turn, 0.18)


func _on_pressed(event: InputEvent) -> void:
	var step := int(event.is_action_pressed(&"right") or event.is_action_pressed(&"interact")) - int(event.is_action_pressed(&"left"))
	if step != 0:
		var stops := Building.stops_above_ground().map(func(stop: Dictionary) -> int: return int(stop.level))
		if step < 0:
			stops.reverse()
		var next: int = stops[0]
		for stop: int in stops:
			if (stop - level) * step > 0:
				next = stop
				break
		turn_to(next)


func turn_to(new_level: int) -> void:
	new_level = clampi(new_level, 1, _top)
	if new_level == level:
		return
	level = new_level
	sound("penthouse_dial", Vector3(0, 0.95, 0.86), -10.0, randf_range(0.95, 1.05))
	_show(level, true)
	_turn_needle()


func _show(at_level: int, all: bool) -> void:
	_paint.set_shader_parameter(&"whole", 1.0 if all else 0.0)
	_paint.set_shader_parameter(&"lit_level", float(at_level))
	var stop := Building.stop_at(at_level)
	_number.text = String(stop.get("label", str(at_level)))
	if not stop.is_empty():
		_title.text = Visited.name_of(stop)
	elif at_level == _top:
		_title.text = "Upstairs"
	else:
		_title.text = ["Not on the panel", "Dark", "Rented, never moved in", "Dark", "No stairs reach it", "Dark", "Somebody left a radio on"][at_level * 5 % 7]


func _process(delta: float) -> void:
	if not _station.in_use():
		return
	var push := -_station.stick().y
	_until_step -= delta
	if absf(push) > 0.3 and _until_step <= 0.0:
		turn_to(level + int(signf(push)))
		_until_step = 0.13
	_eye = lerpf(_eye, PLINTH + _height(level), 1.0 - exp(-5.0 * delta))
	# The view climbs beside the tower, a little above the level it shows.
	var from := to_global(Vector3(0.42, clampf(_eye + 0.16, 0.5, 3.3), 0.98))
	_station.aim(Transform3D(Basis.looking_at(to_global(Vector3(0.12, _eye, 0)) - from), from))
	_number.position = Vector3(0.36, _eye + 0.035, 0.2)
	_title.position = Vector3(0.36, _eye - 0.025, 0.2)
	var turn := _station.view.global_rotation
	_number.global_rotation = turn
	_title.global_rotation = turn
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_number.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
