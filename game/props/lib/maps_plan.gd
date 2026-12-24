class_name LibMapsPlan
extends Prop
## Dr. Halloran's cork board with plans of both stories of this very floor, drawn
## true from data/floors. In the middle of each is a blank with a question mark.
## The back is at z = 0.

const WIDTH := 1.24
const SCALE := WIDTH / 41.0 ## Of the plan, metres to metres.
const HIGH := 1.02
const PAPER_Z := 0.02
const INK_Z := 0.0225
## What the blank covers: the elevator's core, which no door leads into.
const CORE := Rect2(-8, -5, 16, 6.3)
## A stair that is on no plan, as x and z: where the feet are heard.
const STAIR := Vector2(4.6, -4.4)


func _ready() -> void:
	part(Ironwork.join([
		[Ironwork.box(Vector3(WIDTH + 0.3, HIGH * 2.0 + 0.28, 0.02), 0.0, "#a97f52 r0.95"), Vector3(0, 0, 0.008)],
		[Ironwork.box(Vector3(WIDTH + 0.38, 0.05, 0.04), 0.008, "lib_oak_loose"), Vector3(0, HIGH + 0.15, 0.02)],
		[Ironwork.box(Vector3(WIDTH + 0.38, 0.05, 0.04), 0.008, "lib_oak_loose"), Vector3(0, -HIGH - 0.15, 0.02)],
		[Ironwork.box(Vector3(0.05, HIGH * 2.0 + 0.3, 0.04), 0.008, "lib_oak_loose"), Vector3(WIDTH / 2.0 + 0.165, 0, 0.02)],
		[Ironwork.box(Vector3(0.05, HIGH * 2.0 + 0.3, 0.04), 0.008, "lib_oak_loose"), Vector3(-WIDTH / 2.0 - 0.165, 0, 0.02)]]), Vector3.ZERO)
	var floor_data := Building.read_json("res://data/floors/grand_library.json")
	for storey: int in 2:
		_draw_plan(floor_data, storey, Vector3(0.0, (storey - 0.5) * (HIGH + 0.01), 0))
	var place := _at(STAIR, 0) + Vector3(0, -0.5 * (HIGH + 0.01), 0.002)
	_pin(place, "#b3261c r0.3")
	var card := place + Vector3(0.17, -0.42, 0.004)
	part(Ironwork.join([
		[Ironwork.rod(place + Vector3(0, 0, 0.012), card + Vector3(0, 0.05, 0.012), 0.0012, "#b3261c r0.8", 4), Vector3.ZERO],
		[Ironwork.box(Vector3(0.27, 0.12, 0.0015), 0.0, "#efe6cc r0.95"), card]]), Vector3.ZERO)
	_pin(card + Vector3(0, 0.05, 0.001), "#b3261c r0.3")
	words("Feet, going up. Twice on Monday.\nThere is no stair here.\nBehind MY SOUTH WALL.", 0.0165, card + Vector3(0, -0.008, 0.002), Color("2c3d63"), "hand")
	handle("Look at the plans", Vector3(WIDTH + 0.3, HIGH * 2.0 + 0.2, 0.05), Vector3(0, 0, 0.02), func(_player: Player) -> void:
		Captions.say(self, "This floor, both stories, drawn true. There is a blank in the middle of each, 52 feet by 21, and no door goes into it.", 5.0))
	var stop := station("Read the plans", "[Esc]  Step back", Vector3(0.0, 0.0, 0.0) + Vector3(0.5, 0.5, 0.06), Vector3(0, 0.0, 0.03), Vector3(0, 0, 1.75), Vector3.ZERO)
	stop.field_of_view = 66.0


## A place on the plan, from the middle of its sheet.
func _at(place: Vector2, _storey: int) -> Vector3:
	return Vector3(place.x * SCALE, -place.y * SCALE - 0.02, INK_Z)


func _draw_plan(floor_data: Dictionary, storey: int, middle: Vector3) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material("#2c2a3a r0.9"))
	for wall: Dictionary in floor_data.walls:
		if int(wall.get("storey", 0)) != storey:
			continue
		var a := Vector2(wall.from[0], wall.from[1])
		var c := Vector2(wall.to[0], wall.to[1])
		var way := (c - a).normalized()
		var cuts: Array[Vector2] = []
		for opening: Dictionary in wall.get("openings", []):
			if opening.kind != "window":
				cuts.append(Vector2(float(opening.at) - float(opening.width) / 2.0, float(opening.at) + float(opening.width) / 2.0))
			else: # Windows are a thin line across the gap.
				var from := a + way * (float(opening.at) - float(opening.width) / 2.0)
				cuts.append(Vector2(float(opening.at) - float(opening.width) / 2.0, float(opening.at) + float(opening.width) / 2.0))
				_line(tool, middle, from, from + way * float(opening.width), 0.07)
		if wall.has("windows"): # As floor_generator.gd spaces them.
			var step := float(wall.windows.width) + float(wall.windows.gap)
			var count := floori((a.distance_to(c) - float(wall.windows.gap)) / step)
			for i: int in count:
				var at := (a.distance_to(c) - (count - 1) * step) / 2.0 + i * step
				cuts.append(Vector2(at, at) + Vector2(-0.5, 0.5) * float(wall.windows.width))
				_line(tool, middle, a + way * cuts[-1].x, a + way * cuts[-1].y, 0.07)
		cuts.sort()
		var start := 0.0
		for cut: Vector2 in cuts:
			if cut.x > start:
				_line(tool, middle, a + way * start, a + way * cut.x, 0.22)
			start = maxf(start, cut.y)
		if start < a.distance_to(c):
			_line(tool, middle, a + way * start, c, 0.22)
	for stair: Dictionary in floor_data.get("stairs", []):
		if String(stair.id).begins_with("hidden") or CORE.has_point(Vector2(stair.at[0], stair.at[-1])) or int(stair.get("storey", 0)) != storey:
			continue
		var yaw := deg_to_rad(float(stair.get("yaw", 0)))
		var up := Vector2(-sin(yaw), -cos(yaw))
		for i: int in 12:
			var middle_of := Vector2(stair.at[0], stair.at[-1]) + up * float(stair.run) * i / 11.0
			var half := up.orthogonal() * float(stair.width) / 2.0
			_line(tool, middle, middle_of - half, middle_of + half, 0.05)
	tool.generate_normals()
	var sheet := BoxMesh.new()
	sheet.size = Vector3(WIDTH, HIGH - 0.06, 0.002)
	sheet.material = Blocks.material("#e9dfc6 r0.95")
	part(sheet, middle + Vector3(0, 0, PAPER_Z))
	var lines := part(tool.commit(), Vector3.ZERO)
	lines.visibility_range_end = 14.0
	# The blank: paper over whatever lies in the core, and one sign.
	var blank := BoxMesh.new()
	blank.size = Vector3(CORE.size.x - 0.24, CORE.size.y - 0.24, 0) * SCALE + Vector3(0, 0, 0.001)
	blank.material = Blocks.material("#f3ecd8 r0.95")
	var core := middle + _at(CORE.get_center(), storey)
	part(blank, core + Vector3(0, 0, 0.0008))
	words("?", 0.15, core + Vector3(0, 0, 0.003), Color("b3261c"), "serif")
	for room: Array in [["Reading Room", 0, 9], ["Stacks", -14, -7], ["Bindery", 0, -10], ["Children", 14, -10], ["Stair", 14, -1.6]] if storey == 0 else [["Gallery", 0, 2.7], ["Stacks", -14, -7], ["Maps. (I am here.)", 0, -10], ["Rare books", 14, -10], ["Stair", 15.5, 0]]:
		words(room[0], 0.026, middle + _at(Vector2(room[1], room[2]), storey), Color("2c2a3a"), "serif_italic")
	words("Level %d,  measured by E. Halloran" % (28 + storey), 0.021, middle + Vector3(0, HIGH / 2.0 - 0.062, INK_Z), Color("2c2a3a"), "serif")
	for x: float in [-1.0, 1.0]:
		_pin(middle + Vector3(x * (WIDTH / 2.0 - 0.03), HIGH / 2.0 - 0.055, PAPER_Z), Ironwork.BRASS)


func _line(tool: SurfaceTool, middle: Vector3, from: Vector2, to: Vector2, thick: float) -> void:
	var side := (to - from).normalized().orthogonal() * thick / 2.0
	var corners: Array[Vector3] = []
	for place: Vector2 in [from + side, to + side, to - side, from - side]:
		corners.append(middle + _at(place, 0))
	for i: int in [0, 1, 2, 0, 2, 3]:
		tool.add_vertex(corners[i])


func _pin(at: Vector3, color: String) -> void:
	part(Ironwork.join([
		[Ironwork.rod(Vector3.ZERO, Vector3(0, 0, 0.014), 0.0012, "#c9ccd0 r0.3 m0.9", 5), Vector3.ZERO],
		[Shapes.sphere(Vector3.ONE * 0.013, Blocks.material(color)), Vector3(0, 0, 0.016)]]), at)
