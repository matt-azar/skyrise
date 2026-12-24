extends Prop
## The plot board: the site from above with a lamp for each place, lit once
## somebody has been there, and magnets for the rover and the lander. The panel
## beside it says what the room's machines are doing. The origin is on the wall,
## at the middle of the board.

const MAP := 1.8 # Meters across, for 600 m.
const MAP_AT := Vector3(-0.87, 0, 0.032)
const SIDE_AT := Vector3(0.98, 0, 0.032)
const SIDE := Vector2(1.66, 1.8)
const NAMES: Dictionary[String, String] = {"rover_park": "Motor pool", "home_pad": "Home pad", "far_pad": "Far pad", "rim_pad": "Rim pad", "earth_set": "Lot 7", "probe": "Probe",
	"golf_tee": "The tee", "array": "Array", "dish": "Dish", "instruments": "Instruments", "chairs": "Supper Hill", "house_rock": "House Rock", "well": "The Well"}
const HINT := "[Space]  Step back"

var net: MoonControl

var _bulbs: Dictionary[String, MeshInstance3D] = {}
var _side: BackRoomArt
var _magnets: Dictionary[Node3D, MeshInstance3D] = {}
var _tick := 0.0
var _signature := ""


func _ready() -> void:
	var sheet := QuadMesh.new()
	sheet.size = Vector2.ONE * MAP
	var look := StandardMaterial3D.new()
	look.albedo_texture = load("res://art/textures/moon_control/plot.webp")
	look.roughness = 0.75
	look.emission_enabled = true # The strip light along the top of the frame.
	look.emission_texture = look.albedo_texture
	look.emission_energy_multiplier = 0.16
	look.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sheet.material = look
	part(sheet, MAP_AT)
	var places: Dictionary = Building.read_json("res://data/moon/rocks.json").places
	for id: String in NAMES:
		var at := _on_map(Vector2(places[id][0], places[id][2]))
		cylinder(0.0125, 0.008, at, "#2a2d2e r0.7").rotation.x = PI / 2.0
		_bulbs[id] = ball(0.009, at + Vector3(0, 0, 0.004), "#6b2c14 r0.35")
	_side = BackRoomArt.add(self, Vector2i(922, 1000), SIDE, SIDE_AT, _paint, 0.14)
	var view := station("Study the plot", HINT, Vector3(MAP + 0.1, MAP + 0.1, 0.06), MAP_AT, Vector3(MAP_AT.x, 0, 1.12), MAP_AT)
	view.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire"):
			view.leave())
	FloorManager.when_complete(func() -> void:
		net = MoonControl.of(self)
		if net != null:
			net.changed.connect(func(_what: StringName) -> void: _show())
		for id: Array in [["RoverBuggy", "#d2571e r0.5"], ["LanderKatydid", "#dfe2dc r0.4"]]:
			var found := get_parent().get_node_or_null(NodePath(id[0])) as Node3D
			if found != null:
				_magnets[found] = rounded(Vector3(0.034, 0.05, 0.012), 0.005, Vector3.ZERO, id[1])
		_show())


func _on_map(at: Vector2) -> Vector3:
	return MAP_AT + Vector3(at.x, -at.y, 0) / 600.0 * MAP + Vector3(0, 0, 0.004)


func _show() -> void:
	if net == null:
		return
	for id: String in _bulbs:
		_bulbs[id].mesh.surface_set_material(0, Blocks.material("#ffb13d g2.6" if id in net.visited else "#6b2c14 r0.35"))
	var now := "%d %d %d %s %s" % [net.visited.size(), int(net.dish.x), int(net.power() * 10.0), net.floods, net.beacon]
	if now != _signature: # Painting it is the only work here worth saving.
		_signature = now
		_side.repaint()


func _process(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 1.0
	var camera := get_viewport().get_camera_3d()
	if camera == null or camera.global_position.distance_to(global_position) > 12.0:
		return
	for thing: Node3D in _magnets:
		if is_instance_valid(thing):
			var at := MoonControlRadar.place_of(thing) / 300.0
			_magnets[thing].position = _on_map(at.clamp(-Vector2.ONE, Vector2.ONE) * 292.0) + Vector3(0.02, 0.02, 0.006)


func _paint(canvas: Control) -> void:
	var size := canvas.size
	canvas.draw_rect(Rect2(Vector2.ZERO, size), Color("2f3a35"))
	var cream := Color("eef0ea")
	var dim := Color("8fa392")
	var amber := Color("ffc070")
	for i: int in 3: # The station's mark: a circle over still water.
		canvas.draw_line(Vector2(54, 98 + i * 9), Vector2(116, 98 + i * 9), cream, 3.0)
	canvas.draw_arc(Vector2(85, 66), 20, 0, TAU, 32, cream, 3.0, true)
	BackRoomArt.write(canvas, "STILLWATER STATION", Vector2(146, 62), 42, cream, "sign", false)
	BackRoomArt.write(canvas, "SITE PLOT - 600 METERS - NORTH IS UP", Vector2(146, 106), 23, dim, "sign_light", false)
	canvas.draw_line(Vector2(40, 146), Vector2(size.x - 40, 146), dim, 2.0)
	BackRoomArt.write(canvas, "WHERE WE'VE BEEN TODAY", Vector2(44, 180), 27, amber, "sign", false)
	var i := 0
	for id: String in NAMES:
		var at := Vector2(58 + (i % 2) * 420, 232 + (i / 2) * 44)
		var been := net != null and id in net.visited
		canvas.draw_circle(at, 9, amber if been else Color("151a18"))
		BackRoomArt.write(canvas, NAMES[id].to_upper(), at + Vector2(28, 0), 28, cream if been else dim, "sign", false)
		i += 1
	canvas.draw_line(Vector2(40, 552), Vector2(size.x - 40, 552), dim, 2.0)
	var rows: Array[Array] = []
	if net != null:
		rows.append(["DISH", "%03d DEG.  EARTH %d%%" % [int(net.dish.x), roundi(net.hearing() * 100.0)]])
		rows.append(["ARRAY", "%.1f KILOWATTS" % net.power()])
		rows.append(["OUTSIDE", "%s, %s" % ["FLOODS ON" if net.floods else "FLOODS OFF", "BEACON ON" if net.beacon else "BEACON OFF"]])
	for row: Array in [["VISITORS", "TWO. 1,200 MILES WEST."], ["CREW IN", "0"], ["CREW OUT", "6"], ["CHAIRS OUT", "7"]]:
		rows.append(row)
	for row: Array in rows:
		var y := 592.0 + rows.find(row) * 48.0
		BackRoomArt.write(canvas, row[0], Vector2(44, y), 28, dim, "sign", false)
		BackRoomArt.write(canvas, row[1], Vector2(290, y), 29, cream, "typed", false)
	BackRoomArt.write(canvas, "count them again  - P.", Vector2(560, 900), 36, Color("ffe9a8"), "hand", false)
