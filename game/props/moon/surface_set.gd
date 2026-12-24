class_name MoonSurfaceSet
extends Prop
## A living room in New York, two walls of it, with the lights on, in a crater where the sun
## doesn't come. There is a camera on it, a clapper board, a telephone that rings and a tape of rain.
## The furniture that can be sat in stands beside it as props of its own. Only two lamps are live.

const RINGS_FROM := 7.0
const LINES: Array[String] = ["quiet", "weather", "home", "nobody"]
const BLACK := "#1b1c1e r0.6"
const PLY := "#b48d5c r0.85"
const PINE := "#cfae7a r0.85"
const STEEL := "#9aa0a4 r0.4 m0.6"
const WALL := 2.7
const BACK := -2.25
const SIDE := -2.85
const WINDOW := Rect2(0.75, 0.95, 1.5, 1.35) # x, y, wide, high
const DOOR := Vector2(0.55, 1.5) # From and to, along the side wall
const CAMERA := Vector3(0.35, 1.38, 4.35)
const BOARD := Vector3(1.55, 0.86, 3.55)
const PHONE := Vector3(0.55, 0.5, 0.15)

var take := 11
var lights_on := true
var rain_on := false
var tv_on := true
var door_open := false
var is_ringing := false
var answered := 0

var _spots: Array[SpotLight3D] = []
var _glass: Array[MeshInstance3D] = []
var _tube: ShaderMaterial
var _rain: AudioStreamPlayer3D
var _reels: Array[Node3D] = []
var _door: AnimatableBody3D
var _stick: Node3D
var _chalk: Label3D
var _handset: Node3D
var _voice: Voice
var _bell: AudioStreamPlayer3D
var _next_ring := 4.0
var _camera: PropStation
var _head: Node3D
var _mask: Node3D
var _film: AudioStreamPlayer
var _tally: MeshInstance3D
var _rolled := 0.0
var _pan := Vector2.ZERO
var _zoom := 46.0


func _ready() -> void:
	add_to_group(MoonBase.OUT_HERE)
	_walls()
	_dress()
	_lamps()
	_make_camera()
	_make_board()
	_make_phone()
	_make_tape()
	_make_tv()
	_make_door()
	remember()
	MoonSurfaceKit.arrive(self, 9.0, func() -> void: MoonBase.enter(self, "earth_set"))
	var near := Timer.new() # The bell looks for the player now and then.
	near.wait_time = 0.5
	near.autostart = true
	near.timeout.connect(_listen)
	add_child(near)
	_show()


func _walls() -> void:
	var shape := MoonSurfaceShape.new()
	# The floor is boards on a frame.
	for i: int in 20:
		var tone: String = ["#6d4a2e r0.5", "#755133 r0.5", "#64432a r0.5", "#7b5638 r0.5"][(i * 7) % 4]
		shape.box(Vector3(5.75, 0.06, 0.226), Vector3(0, 0.03, BACK + 0.13 + 0.23 * i), tone)
	Blocks.add_shape(self, "Floor", Vector3(5.75, 0.1, 4.62), Vector3(0, 0.01, 0.06))
	var right := WINDOW.end.x
	var back := [ # What is wall behind, around the window: x, y, wide, high
		Rect2(-2.87, 0.06, WINDOW.position.x + 2.87, WALL), Rect2(right, 0.06, 2.87 - right, WALL),
		Rect2(WINDOW.position.x, 0.06, WINDOW.size.x, WINDOW.position.y - 0.06), Rect2(WINDOW.position.x, WINDOW.end.y, WINDOW.size.x, WALL + 0.06 - WINDOW.end.y)]
	var side := [
		Rect2(BACK, 0.06, DOOR.x - BACK, WALL), Rect2(DOOR.y, 0.06, 2.3 - DOOR.y, WALL), Rect2(DOOR.x, 2.12, DOOR.y - DOOR.x, WALL + 0.06 - 2.12)]
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = load(MoonSurfaceKit.OWN + "wallpaper.jpg")
	paper.uv1_triplanar = true
	paper.uv1_scale = Vector3.ONE * 0.9
	paper.roughness = 0.9
	for one: Rect2 in back:
		_papered(one, Vector3(0, 0, BACK), 0.0, paper)
		shape.box(Vector3(one.size.x, one.size.y, 0.02), Vector3(one.get_center().x, one.get_center().y, BACK - 0.012), PLY)
		if one.size.y > 1.0 or one.position.y < 0.1:
			Blocks.add_shape(self, "Back", Vector3(one.size.x, one.size.y, 0.12), Vector3(one.get_center().x, one.get_center().y, BACK - 0.05))
	for one: Rect2 in side:
		_papered(one, Vector3(SIDE, 0, 0), PI / 2.0, paper)
		shape.box(Vector3(0.02, one.size.y, one.size.x), Vector3(SIDE - 0.012, one.get_center().y, one.get_center().x), PLY)
		if one.position.y < 0.1:
			Blocks.add_shape(self, "Side", Vector3(0.12, one.size.y, one.size.x), Vector3(SIDE - 0.05, one.get_center().y, one.get_center().x))
	# Skirting, a rail and a molding stop where the wall does.
	const TRIM := "#ece4cc r0.6"
	for bar: Vector2 in [Vector2(0.13, 0.14), Vector2(WALL + 0.0, 0.09)]:
		shape.box(Vector3(5.74, bar.y, 0.03), Vector3(0, bar.x, BACK + 0.016), TRIM)
		shape.box(Vector3(0.03, bar.y, DOOR.x - BACK - 0.1), Vector3(SIDE + 0.016, bar.x, (BACK + DOOR.x - 0.1) / 2.0), TRIM)
		shape.box(Vector3(0.03, bar.y, 2.3 - DOOR.y - 0.1), Vector3(SIDE + 0.016, bar.x, (2.3 + DOOR.y + 0.1) / 2.0), TRIM)
	# The window, with real glazing bars and no glass, and curtains.
	var middle := WINDOW.get_center()
	for x: float in [WINDOW.position.x, middle.x, WINDOW.end.x]:
		shape.box(Vector3(0.05 if x == middle.x else 0.1, WINDOW.size.y + 0.1, 0.07), Vector3(x, middle.y, BACK + 0.01), TRIM)
	for y: float in [WINDOW.position.y, middle.y, WINDOW.end.y]:
		shape.box(Vector3(WINDOW.size.x + 0.1, 0.05 if y == middle.y else 0.1, 0.07), Vector3(middle.x, y, BACK + 0.01), TRIM)
	shape.rounded(Vector3(WINDOW.size.x + 0.35, 0.04, 0.2), 0.012, Vector3(middle.x, WINDOW.position.y - 0.06, BACK + 0.1), TRIM)
	shape.tube([Vector3(WINDOW.position.x - 0.35, WINDOW.end.y + 0.16, BACK + 0.1), Vector3(WINDOW.end.x + 0.3, WINDOW.end.y + 0.16, BACK + 0.1)], 0.014, "#a8843c r0.35 m0.5")
	for hand: float in [-1.0, 1.0]:
		for i: int in 6:
			var x := middle.x + hand * (WINDOW.size.x / 2.0 + 0.24 - 0.062 * i)
			shape.lathe([Vector2(0.036, 0), Vector2(0.03, 0.9), Vector2(0.034, 1.75)], Vector3(x, 0.72, BACK + 0.1 + 0.018 * (i % 2)), "#b8642c r0.95" if i % 2 == 0 else "#a95826 r0.95", Vector3.ZERO, 8)
	# Behind: studs, braces and the weights that hold it up.
	for x: float in [-2.8, -1.65, -0.5, 0.65, 2.35, 2.8]:
		shape.box(Vector3(0.045, WALL, 0.09), Vector3(x, 0.06 + WALL / 2, BACK - 0.07), PINE)
	for z: float in [-2.2, -1.2, -0.25, DOOR.x - 0.04, DOOR.y + 0.04, 2.27]:
		shape.box(Vector3(0.09, WALL, 0.045), Vector3(SIDE - 0.07, 0.06 + WALL / 2, z), PINE)
	for y: float in [0.1, 2.45, WALL + 0.03]:
		shape.box(Vector3(5.7, 0.045, 0.09), Vector3(0, y, BACK - 0.07), PINE)
	shape.box(Vector3(0.09, 0.045, 4.5), Vector3(SIDE - 0.07, WALL + 0.03, 0), PINE)
	for x: float in [-2.2, 0.1, 2.6]:
		shape.box(Vector3(0.045, 2.5, 0.09), Vector3(x, 1.02, BACK - 0.78), PINE, Vector3(35, 0, 0))
		shape.box(Vector3(0.045, 0.09, 1.45), Vector3(x, 0.05, BACK - 0.8), PINE)
		shape.rounded(Vector3(0.46, 0.17, 0.3), 0.08, Vector3(x, 0.17, BACK - 1.3), "#8e8a7c r0.95", Vector3(0, 8, 4))
		shape.rounded(Vector3(0.44, 0.16, 0.3), 0.075, Vector3(x + 0.03, 0.33, BACK - 1.28), "#a29d8c r0.95", Vector3(0, -12, -3))
	for z: float in [-1.6, 1.95]:
		shape.box(Vector3(0.09, 2.5, 0.045), Vector3(SIDE - 0.78, 1.02, z), PINE, Vector3(0, 0, -35))
		shape.box(Vector3(1.45, 0.09, 0.045), Vector3(SIDE - 0.8, 0.05, z), PINE)
		shape.rounded(Vector3(0.3, 0.17, 0.46), 0.08, Vector3(SIDE - 1.3, 0.17, z), "#8e8a7c r0.95", Vector3(0, 10, 0))
	# The view, on a frame of its own.
	var sheet := QuadMesh.new()
	sheet.size = Vector2(4.35, 2.9)
	var sky := StandardMaterial3D.new()
	sky.albedo_texture = load(MoonSurfaceKit.OWN + "skyline.jpg")
	sky.roughness = 1.0
	sky.emission_enabled = true # Lit by strips of its own, laid along its foot.
	sky.emission_texture = sky.albedo_texture
	sky.emission_energy_multiplier = 0.75
	sheet.material = sky
	MoonSurfaceKit.show_mesh(self, sheet, Vector3(middle.x, 1.62, BACK - 1.75))
	for x: float in [-2.15, 0.0, 2.15]:
		shape.box(Vector3(0.05, 3.1, 0.05), Vector3(middle.x + x, 1.5, BACK - 1.8), PINE)
		shape.box(Vector3(0.05, 0.05, 1.1), Vector3(middle.x + x, 0.03, BACK - 2.1), PINE)
	for y: float in [0.2, 1.6, 3.05]:
		shape.box(Vector3(4.35, 0.05, 0.05), Vector3(middle.x, y, BACK - 1.8), PINE)
	shape.box(Vector3(4.33, 2.88, 0.008), Vector3(middle.x, 1.62, BACK - 1.765), "#c9bfa4 r0.95")
	Blocks.add_shape(self, "View", Vector3(4.35, 3.0, 0.2), Vector3(middle.x, 1.5, BACK - 1.8))
	MoonSurfaceKit.show_mesh(self, shape.finish(MoonSurfaceKit.paint(true))).name = "Walls"
	var ink := Color("3a2a1a")
	for word: Array in [["SCENE 1", 0.2, Vector3(-0.95, 1.55, BACK - 0.125), PI], ["THIS SIDE: MOON", 0.13, Vector3(-0.95, 1.25, BACK - 0.125), PI], ["EARTH, REAR", 0.24, Vector3(middle.x, 1.7, BACK - 1.83), PI], ["HANDLE WITH CARE", 0.12, Vector3(middle.x, 1.3, BACK - 1.83), PI], ["WALL B", 0.2, Vector3(SIDE - 0.125, 1.6, -0.75), -PI / 2.0]]:
		MoonSurfaceKit.lettering(self, word[0], word[1], word[2], ink, "bold").rotation.y = word[3]


func _papered(one: Rect2, at: Vector3, yaw: float, look: Material) -> void:
	var sheet := QuadMesh.new()
	sheet.size = one.size
	sheet.material = look
	var across := one.get_center().x
	var spot := at + (Vector3(across, one.get_center().y, 0.0) if yaw == 0.0 else Vector3(0, one.get_center().y, across))
	MoonSurfaceKit.show_mesh(self, sheet, spot).rotation.y = yaw


## What makes a room of it.
func _dress() -> void:
	var shape := MoonSurfaceShape.new()
	shape.rounded(Vector3(2.9, 0.018, 2.0), 0.008, Vector3(-0.3, 0.068, 0.35), "#7c2f22 r0.95")
	shape.rounded(Vector3(2.66, 0.02, 1.76), 0.008, Vector3(-0.3, 0.0685, 0.35), "#c08a3a r0.95")
	shape.rounded(Vector3(2.5, 0.022, 1.6), 0.008, Vector3(-0.3, 0.069, 0.35), "#8a3a28 r0.95")
	for i: int in 5:
		shape.rounded(Vector3(0.3, 0.022, 0.3), 0.004, Vector3(-1.3 + 0.5 * i, 0.0705, 0.35), "#d9b26a r0.95", Vector3(0, 45, 0))
	# The low table, like a kidney
	const TOP := "#6b4327 r0.35"
	var table := Vector3(-0.1, 0.06, 0.35)
	shape.ball(Vector3(1.0, 0.045, 0.52), table + Vector3(-0.1, 0.385, 0), TOP, Vector3.ZERO, 24)
	shape.ball(Vector3(0.78, 0.045, 0.5), table + Vector3(0.38, 0.385, -0.12), TOP, Vector3(0, 18, 0), 24)
	for leg: Vector3 in [Vector3(-0.42, 0, 0.12), Vector3(-0.35, 0, -0.14), Vector3(0.56, 0, 0.02), Vector3(0.44, 0, -0.26)]:
		shape.tube([table + leg * 1.15, table + leg * 0.85 + Vector3(0, 0.37, 0)], 0.016, "#3f2716 r0.5")
	Blocks.add_shape(self, "Table", Vector3(1.4, 0.42, 0.6), table + Vector3(0.12, 0.21, -0.05))
	# A bowl of apples that are wax
	shape.lathe([Vector2(0.05, 0), Vector2(0.13, 0.05), Vector2(0.14, 0.055), Vector2(0.05, 0.015), Vector2(0, 0.015)], table + Vector3(-0.3, 0.405, 0.02), "#6f7a3a r0.4", Vector3.ZERO, 24)
	for i: int in 3:
		shape.ball(Vector3(0.075, 0.07, 0.075), table + Vector3(-0.33 + 0.06 * i, 0.455, 0.05 - 0.06 * (i % 2)), "#b3261c r0.25", Vector3.ZERO, 14)
	# A lamp on a pole, in the corner
	var lamp_at := Vector3(-2.3, 0.06, -1.75)
	shape.cylinder(0.15, 0.03, lamp_at + Vector3(0, 0.015, 0), "#a8843c r0.35 m0.5")
	shape.cylinder(0.013, 1.5, lamp_at + Vector3(0, 0.75, 0), "#a8843c r0.35 m0.5")
	Blocks.add_shape(self, "Lamp", Vector3(0.2, 1.5, 0.2), lamp_at + Vector3(0, 0.75, 0))
	# A shelf on the side wall. The books are one painted board.
	var shelf := Vector3(SIDE + 0.17, 0, -0.75)
	for y: float in [0.62, 1.02, 1.42]:
		shape.rounded(Vector3(0.28, 0.03, 1.2), 0.008, shelf + Vector3(0, y, 0), "#6b4327 r0.5")
	for z: float in [-0.58, 0.58]:
		shape.box(Vector3(0.28, 1.4, 0.03), shelf + Vector3(0, 0.76, z), "#6b4327 r0.5")
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	for y: float in [0.635, 1.035]:
		var z := -0.55
		while z < 0.32:
			var wide := dice.randf_range(0.025, 0.055)
			var high := dice.randf_range(0.2, 0.31)
			shape.box(Vector3(0.012, high, wide - 0.002), shelf + Vector3(0.08, y + high / 2, z + wide / 2), ["#7c2f22", "#2f4a44", "#c08a3a", "#3a3f5c", "#d8cdb0", "#5a6b3a"][dice.randi() % 6] + " r0.8")
			z += wide
	shape.ball(Vector3(0.24, 0.24, 0.24), shelf + Vector3(0.0, 1.58, -0.3), "#7fa0b8 r0.5", Vector3.ZERO, 18) # A globe, with nothing drawn on it yet
	shape.cylinder(0.07, 0.03, shelf + Vector3(0, 1.45, -0.3), "#3f2716 r0.5")
	shape.lathe([Vector2(0.04, 0), Vector2(0.07, 0.09), Vector2(0.03, 0.2), Vector2(0.04, 0.24), Vector2(0, 0.24)], shelf + Vector3(0, 1.435, 0.25), "#b8642c r0.3")
	Blocks.add_shape(self, "Shelf", Vector3(0.3, 1.5, 1.22), shelf + Vector3(0, 0.76, 0))
	# The picture over the sofa: two men looking at the Moon.
	shape.rounded(Vector3(0.98, 0.8, 0.035), 0.012, Vector3(-1.0, 1.78, BACK + 0.02), "#a8843c r0.4 m0.3")
	var art := QuadMesh.new()
	art.size = Vector2(0.86, 0.68)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load("res://art/pictures/hotel/moon_gazers.jpg")
	paint.roughness = 0.6
	art.material = paint
	MoonSurfaceKit.show_mesh(self, art, Vector3(-1.0, 1.78, BACK + 0.0395))
	MoonSurfaceKit.show_mesh(self, shape.finish(MoonSurfaceKit.paint(true))).name = "Things"
	var shade := lathe([Vector2(0.21, 1.42), Vector2(0.15, 1.72)], lamp_at, "#ffd9a0 r0.9 g0.9")
	_glass.append(shade)
	var inner := lathe([Vector2(0.149, 1.72), Vector2(0.209, 1.42)], lamp_at, "#fff0d0 r0.9 g1.6")
	_glass.append(inner)
	# Soft shadows, which these lamps don't throw.
	var under := StandardMaterial3D.new()
	under.albedo_texture = load(MoonSurfaceKit.OWN + "shade.png")
	under.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	under.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for dark: Array in [[Vector3(-1.0, 0.082, -1.5), Vector2(2.3, 1.3)], [Vector3(0.05, 0.083, 0.28), Vector2(1.6, 0.8)], [lamp_at + Vector3(0, 0.004, 0), Vector2(0.5, 0.5)], [Vector3(2.02, 0.066, 0.75), Vector2(0.9, 0.95)], [Vector3(1.9, 0.066, -1.2), Vector2(1.15, 1.15)], [Vector3(-2.65, 0.066, -0.75), Vector2(0.7, 1.6)]]:
		var sheet := PlaneMesh.new()
		sheet.size = dark[1]
		sheet.material = under
		var blot := MoonSurfaceKit.show_mesh(self, sheet, dark[0])
		blot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Two studio lamps on stands. One switch works both.
func _lamps() -> void:
	var shape := MoonSurfaceShape.new()
	for i: int in 2:
		var foot: Vector3 = [Vector3(-2.75, 0, 3.6), Vector3(3.15, 0, 3.0)][i]
		var head := foot + Vector3(0, [2.75, 2.45][i], 0)
		var aim: Vector3 = [Vector3(0.1, 0.7, -0.9), Vector3(-0.5, 0.8, -0.7)][i]
		for k: int in 3:
			var a := TAU * k / 3.0 + i
			shape.tube([foot + Vector3(sin(a) * 0.55, 0.02, cos(a) * 0.55), foot + Vector3(0, 0.75, 0)], 0.017, STEEL)
			shape.rounded(Vector3(0.3, 0.12, 0.2), 0.055, foot + Vector3(sin(a) * 0.45, 0.08, cos(a) * 0.45), "#8e8a7c r0.95", Vector3(0, rad_to_deg(a), 0))
		shape.tube([foot + Vector3(0, 0.3, 0), head - Vector3(0, 0.26, 0)], 0.022, STEEL)
		var way := Basis.looking_at(aim - head)
		shape.frame = Transform3D(way, head)
		shape.lathe([Vector2(0, -0.24), Vector2(0.15, -0.22), Vector2(0.19, -0.1), Vector2(0.2, 0.2), Vector2(0.23, 0.2), Vector2(0.23, 0.25), Vector2(0.17, 0.25), Vector2(0.17, 0.2)], Vector3.ZERO, "#5d6a62 r0.5", Vector3(-90, 0, 0), 24)
		for k: int in 5:
			shape.lathe([Vector2(0.195, 0), Vector2(0.212, 0.005), Vector2(0.212, 0.012), Vector2(0.195, 0.017)], Vector3(0, 0, 0.12 - 0.05 * k), "#4a554e r0.5", Vector3(-90, 0, 0), 24)
		shape.tube([Vector3(-0.24, 0, 0), Vector3(-0.24, -0.27, 0), Vector3(0.24, -0.27, 0), Vector3(0.24, 0, 0)], 0.014, STEEL)
		for hand: float in [-1.0, 1.0]: # Barn doors
			shape.box(Vector3(0.012, 0.36, 0.24), Vector3(hand * 0.28, 0, -0.34), BLACK, Vector3(0, hand * -24, 0))
			shape.box(Vector3(0.36, 0.012, 0.24), Vector3(0, hand * 0.28, -0.34), BLACK, Vector3(hand * 24, 0, 0))
		shape.frame = Transform3D.IDENTITY
		Blocks.add_shape(self, "Stand", Vector3(0.35, 2.0, 0.35), foot + Vector3(0, 1, 0))
		var lens := cylinder(0.165, 0.01, head + way * Vector3(0, 0, -0.235), ["#ffe0a8 r0.3 g3.2", "#ffecc8 r0.3 g2.4"][i])
		lens.basis = way * Basis(Vector3.RIGHT, PI / 2.0)
		lens.visibility_range_end = 0.0
		_glass.append(lens)
		var spot := SpotLight3D.new()
		spot.light_color = [Color("ffc884"), Color("ffdcb0")][i]
		spot.light_energy = [9.0, 4.0][i]
		spot.spot_range = 9.5
		spot.spot_angle = [44.0, 40.0][i]
		spot.spot_angle_attenuation = 0.7
		spot.spot_attenuation = 0.8
		spot.light_specular = 0.3
		spot.light_bake_mode = Light3D.BAKE_DISABLED
		spot.distance_fade_enabled = true
		spot.distance_fade_begin = 130.0
		spot.distance_fade_length = 30.0
		add_child(spot)
		spot.transform = Transform3D(way, head + way * Vector3(0, 0, -0.1))
		_spots.append(spot)
	# The switch, on a box beside the camera, and the cables.
	var box_at := Vector3(-0.95, 0, 4.75)
	shape.rounded(Vector3(0.36, 0.5, 0.26), 0.02, box_at + Vector3(0, 0.25, 0), "#4f6256 r0.5")
	shape.box(Vector3(0.22, 0.26, 0.01), box_at + Vector3(0, 0.3, 0.133), "#e8e2d0 r0.6")
	for z: float in [3.6, 3.0]:
		var to := Vector3(-2.75 if z == 3.6 else 3.15, 0.02, z)
		shape.tube([box_at + Vector3(0, 0.02, 0), box_at.lerp(to, 0.35) + Vector3(0, 0.02, 0.35), box_at.lerp(to, 0.7) + Vector3(0, 0.02, -0.1), to], 0.014, BLACK)
	Blocks.add_shape(self, "Switch", Vector3(0.36, 0.5, 0.26), box_at + Vector3(0, 0.25, 0))
	MoonSurfaceKit.show_mesh(self, shape.finish(MoonSurfaceKit.paint(true))).name = "Lights"
	words("LIGHTS", 0.05, box_at + Vector3(0, 0.4, 0.14), Color("26302b"), "sign").shaded = true
	var lever := pivot(box_at + Vector3(0, 0.27, 0.15))
	lever.name = "Lever"
	box(Vector3(0.03, 0.13, 0.03), Vector3(0, 0.05, 0.02), "#d2571e r0.5", lever)
	handle("Throw the switch", Vector3(0.4, 0.5, 0.2), box_at + Vector3(0, 0.3, 0.1), func(_who: Player) -> void:
		lights_on = not lights_on
		sound("moon_surface_breaker", box_at)
		_show())


func _make_camera() -> void:
	var shape := MoonSurfaceShape.new()
	var foot := Vector3(CAMERA.x, 0, CAMERA.z)
	for k: int in 3:
		var a := TAU * k / 3.0 + PI
		shape.tube([foot + Vector3(sin(a) * 0.55, 0.02, cos(a) * 0.55), foot + Vector3(sin(a) * 0.07, 1.08, cos(a) * 0.07)], 0.026, "#8a5a34 r0.5")
		shape.tube([foot + Vector3(sin(a) * 0.36, 0.4, cos(a) * 0.36), foot + Vector3(0, 0.36, 0)], 0.01, STEEL)
	shape.cylinder(0.11, 0.09, foot + Vector3(0, 1.1, 0), STEEL)
	MoonSurfaceKit.show_mesh(self, shape.finish(MoonSurfaceKit.paint(true)))
	Blocks.add_shape(self, "Tripod", Vector3(0.45, 1.5, 0.5), foot + Vector3(0, 0.75, 0))
	_head = pivot(CAMERA)
	var top := MoonSurfaceShape.new() # Its lens is at -Z.
	top.rounded(Vector3(0.24, 0.3, 0.5), 0.03, Vector3(0, 0, 0), "#3a4340 r0.5")
	top.rounded(Vector3(0.2, 0.2, 0.1), 0.02, Vector3(0, 0.02, -0.29), "#26292b r0.5")
	for i: int in 3: # Three lenses on a turret
		var a := TAU * i / 3.0
		top.lathe([Vector2(0.035, 0), Vector2(0.038, 0.1), Vector2(0.046, 0.11), Vector2(0.046, 0.14), Vector2(0.034, 0.14), Vector2(0.03, 0.1), Vector2(0, 0.1)], Vector3(sin(a) * 0.055, cos(a) * 0.055 + 0.02, -0.33), BLACK, Vector3(-90, 0, 0), 16)
	for z: float in [-0.12, 0.15]: # The reels' housing, like two ears
		top.lathe([Vector2(0, -0.06), Vector2(0.17, -0.06), Vector2(0.18, -0.04), Vector2(0.18, 0.04), Vector2(0.17, 0.06), Vector2(0, 0.06)], Vector3(0, 0.31, z), "#3a4340 r0.5", Vector3(0, 0, 90), 28)
		top.cylinder(0.05, 0.13, Vector3(0, 0.31, z), STEEL, Vector3(0, 0, 90))
	top.tube([Vector3(0.14, 0.03, -0.18), Vector3(0.18, 0.03, -0.1), Vector3(0.18, 0.03, 0.3)], 0.022, BLACK)
	top.cylinder(0.035, 0.05, Vector3(0.18, 0.03, 0.32), "#26292b r0.8", Vector3(90, 0, 0))
	top.tube([Vector3(-0.1, -0.12, 0.2), Vector3(-0.14, -0.3, 0.62)], 0.014, STEEL)
	top.rounded(Vector3(0.045, 0.045, 0.14), 0.02, Vector3(-0.145, -0.33, 0.68), "#d2571e r0.6", Vector3(-23, 0, 0))
	MoonSurfaceKit.show_mesh(self, top.finish(MoonSurfaceKit.paint(true)), Vector3.ZERO, _head)
	_tally = ball(0.014, Vector3(0.07, 0.17, 0.255), "#ff2a18 r0.3 g3", _head)
	_tally.hide()
	var plate := words("UNIT ONE", 0.03, Vector3(0, 0.05, 0.2525), Color("e8e2d0"), "sign", _head)
	plate.shaded = true
	_camera = station("Look through the camera", "[A] [D]  Turn     [W] [S]  Zoom     [E]  Roll film     [Esc]  Step away",
			Vector3(0.55, 0.9, 0.5), CAMERA + Vector3(0, 0.05, 0.25), CAMERA + Vector3(0, 0.02, -0.52), Vector3(-0.2, 1.05, -1.0))
	_camera.name = "Camera"
	_camera.field_of_view = _zoom
	_mask = pivot(Vector3(0, 0, -0.3), _camera.view)
	for hand: float in [-1.0, 1.0]:
		box(Vector3(0.6, 1.0, 0.001), Vector3(hand * (0.155 + 0.3), 0, 0), "#020202 r1", _mask)
		box(Vector3(1.4, 0.4, 0.001), Vector3(0, hand * (0.115 + 0.2), 0), "#020202 r1", _mask)
		for up: float in [-1.0, 1.0]:
			box(Vector3(0.025, 0.0008, 0.0008), Vector3(hand * 0.125, up * 0.092, 0), "#e8e2d0 r1 g0.8", _mask)
			box(Vector3(0.0008, 0.025, 0.0008), Vector3(hand * 0.137, up * 0.08, 0), "#e8e2d0 r1 g0.8", _mask)
	_mask.hide()
	_film = MoonSurfaceKit.over_radio(self, "loop_moon_surface_camera", -14.0)
	_camera.began.connect(func() -> void:
		_mask.show()
		_head.hide()
		_aim())
	_camera.finished.connect(func() -> void:
		_mask.hide()
		_head.show()
		_cut())
	_camera.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"interact"):
			if _film.playing:
				_cut()
			else:
				_film.play()
				_rolled = 0.0)
	set_process(false)
	_camera.began.connect(set_process.bind(true))
	_camera.finished.connect(set_process.bind(false))


func _process(delta: float) -> void:
	var stick := _camera.stick()
	if stick != Vector2.ZERO:
		_pan.x = clampf(_pan.x - stick.x * delta * 22.0 * _zoom / 46.0, -34.0, 34.0)
		_zoom = clampf(_zoom + stick.y * delta * 24.0, 14.0, 60.0)
		_aim()
	if _film.playing:
		_rolled += delta
		if int(_rolled * 1.5) != int((_rolled - delta) * 1.5):
			_camera.say_hint("Rolling   %d ft     [E]  Cut" % int(_rolled * 1.5))


func _aim() -> void:
	var at := CAMERA + Vector3(0, 0.02, 0) + Basis(Vector3.UP, deg_to_rad(_pan.x)) * Vector3(0, 0, -0.52)
	_camera.view.transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(-4), deg_to_rad(_pan.x), 0)), at - _camera.position)
	_camera.field_of_view = _zoom
	var wide := tan(deg_to_rad(_zoom) / 2.0) / tan(deg_to_rad(46.0) / 2.0)
	_mask.scale = Vector3(wide, wide, 1)
	_head.rotation.y = deg_to_rad(_pan.x)


## The end of a take, if one was running.
func _cut() -> void:
	if not _film.playing:
		return
	_film.stop()
	_camera.say_hint("[A] [D]  Turn     [W] [S]  Zoom     [E]  Roll film     [Esc]  Step away")
	Captions.say(self, "Take %d: %s" % [take, "too short." if _rolled < 3.0 else ["very good. Once more.", "nobody came. Good.", "that was Tuesday exactly.", "once more, for the rain."][take % 4]], 3.5)
	take += 1
	_write()


func _make_board() -> void:
	var stand := MoonSurfaceShape.new()
	stand.rounded(Vector3(0.5, 0.42, 0.36), 0.01, BOARD + Vector3(0, -0.65, 0), "#9a7748 r0.9")
	stand.rounded(Vector3(0.44, 0.4, 0.34), 0.01, BOARD + Vector3(0, -0.24, 0), "#8a673e r0.9", Vector3(0, 7, 0))
	stand.rounded(Vector3(0.32, 0.23, 0.014), 0.004, BOARD + Vector3(0, 0.12, 0), "#24312c r0.9", Vector3(-10, 0, 0))
	stand.box(Vector3(0.05, 0.16, 0.012), BOARD + Vector3(0, 0.07, -0.07), "#8a673e r0.9", Vector3(28, 0, 0))
	for i: int in 6:
		stand.box(Vector3(0.026, 0.028, 0.0165), BOARD + Vector3(-0.13 + 0.053 * i, 0.234, -0.02), "#ece8dc r0.7" if i % 2 == 0 else BLACK, Vector3(-10, 0, 0))
	MoonSurfaceKit.show_mesh(self, stand.finish(MoonSurfaceKit.paint(true)))
	Blocks.add_shape(self, "Crates", Vector3(0.5, 0.85, 0.36), BOARD + Vector3(0, -0.44, 0))
	_chalk = MoonSurfaceKit.lettering(self, "", 0.032, BOARD + Vector3(0, 0.116, 0.0095), Color("e8e8e0"), "hand")
	_chalk.rotation.x = deg_to_rad(-10)
	_chalk.line_spacing = -8.0
	_stick = pivot(BOARD + Vector3(-0.155, 0.255, -0.022))
	for i: int in 6:
		box(Vector3(0.0535, 0.028, 0.016), Vector3(0.027 + 0.0525 * i, 0.012, 0), "#ece8dc r0.7" if i % 2 == 1 else BLACK, _stick)
	_stick.rotation.z = deg_to_rad(20)
	handle("Clap the board", Vector3(0.4, 0.36, 0.2), BOARD + Vector3(0, 0.15, 0.02), func(_who: Player) -> void: clap())
	_write()


func clap() -> void:
	var tween := create_tween()
	tween.tween_property(_stick, ^"rotation:z", deg_to_rad(34), 0.16)
	tween.tween_property(_stick, ^"rotation:z", 0.0, 0.07).set_ease(Tween.EASE_IN)
	tween.tween_callback(sound.bind("moon_surface_clap", BOARD))
	tween.tween_interval(0.5)
	tween.tween_property(_stick, ^"rotation:z", deg_to_rad(20), 0.5)
	take += 1
	_write()


func _write() -> void:
	_chalk.text = "\"EARTH\"   INTERIOR, EVENING\nSCENE 1        TAKE %d\nJULY 20        RAIN" % take


func _make_phone() -> void:
	var at := pivot(PHONE)
	at.rotation.y = -0.35
	var shape := MoonSurfaceShape.new()
	const IVORY := "#d8c9a0 r0.25"
	shape.prism([Vector2(-0.1, 0), Vector2(0.1, 0), Vector2(0.095, 0.035), Vector2(-0.02, 0.095), Vector2(-0.075, 0.1), Vector2(-0.1, 0.07)], 0.19, Vector3(0, -0.02, 0), IVORY, Vector3(0, -90, 0))
	shape.lathe([Vector2(0.066, 0), Vector2(0.06, 0.012), Vector2(0, 0.014)], Vector3(0, 0.055, 0.03), "#efe6cc r0.3", Vector3(28, 0, 0))
	for i: int in 10:
		var a := deg_to_rad(30 * i - 60)
		shape.cylinder(0.0085, 0.006, Vector3(0, 0.055, 0.03) + Basis(Vector3.RIGHT, deg_to_rad(28)) * Vector3(sin(a) * 0.045, 0.0125, cos(a) * 0.045), BLACK, Vector3(28, 0, 0))
	MoonSurfaceKit.show_mesh(self, shape.finish(MoonSurfaceKit.paint(true)), Vector3.ZERO, at)
	_handset = pivot(Vector3(0, 0.1, -0.045), at)
	var piece := MoonSurfaceShape.new()
	piece.tube([Vector3(-0.09, 0.012, 0), Vector3(-0.05, 0.03, 0), Vector3(0.05, 0.03, 0), Vector3(0.09, 0.012, 0)], 0.014, IVORY, 8)
	for hand: float in [-1.0, 1.0]:
		piece.lathe([Vector2(0.026, -0.025), Vector2(0.031, -0.01), Vector2(0.024, 0.014), Vector2(0, 0.02)], Vector3(hand * 0.095, 0.005, 0), IVORY, Vector3.ZERO, 14)
	MoonSurfaceKit.show_mesh(self, piece.finish(MoonSurfaceKit.paint(true)), Vector3.ZERO, _handset)
	_bell = AudioStreamPlayer3D.new()
	_bell.stream = Sounds.stream("hotel_ring")
	_bell.unit_size = 5.0
	_bell.max_distance = 45.0
	_bell.position = PHONE
	add_child(_bell)
	_voice = Voice.add_to(self, PHONE)
	_voice.said.connect(func(_line: String) -> void: _handset.position = Vector3(0, 0.1, -0.045))
	handle("Answer the telephone", Vector3(0.28, 0.24, 0.28), Vector3(0, 0.08, 0), func(_who: Player) -> void: answer(), at)


## It rings while the player is on the set, until somebody picks it up, and then not for a while.
func _listen() -> void:
	var who := get_tree().get_first_node_in_group(&"player") as Player
	if who == null or who.global_position.distance_to(to_global(Vector3(0, 0, 0.5))) > RINGS_FROM or _voice.is_speaking():
		is_ringing = false
		return
	_next_ring -= 0.5
	if _next_ring > 0.0:
		return
	if not is_ringing:
		is_ringing = true
		if answered == 0:
			Captions.say(self, "A telephone is ringing. You feel it in the boards.", 3.5)
	_next_ring = 4.5
	_bell.play()
	var tween := create_tween()
	for i: int in 14:
		tween.tween_property(_handset, ^"rotation:z", 0.05 if i % 2 == 0 else -0.05, 0.05)
	tween.tween_property(_handset, ^"rotation:z", 0.0, 0.05)


func answer() -> void:
	if _voice.is_speaking():
		return
	_bell.stop()
	is_ringing = false
	_next_ring = 75.0
	_handset.position = Vector3(-0.02, 0.28, 0.06)
	_voice.speak("moon_surface/" + LINES[answered % LINES.size()])
	_voice.bus = &"Master"
	answered += 1


func _make_tape() -> void:
	var at := Vector3(2.35, 0, 4.35)
	var turn := pivot(at)
	turn.rotation.y = -0.3
	var shape := MoonSurfaceShape.new()
	shape.rounded(Vector3(0.5, 0.55, 0.42), 0.01, Vector3(0, 0.275, 0), "#9a7748 r0.9")
	shape.rounded(Vector3(0.44, 0.13, 0.36), 0.02, Vector3(0, 0.62, 0), "#8fa392 r0.5")
	shape.box(Vector3(0.4, 0.006, 0.32), Vector3(0, 0.687, 0), "#d8dcd4 r0.4")
	shape.rounded(Vector3(0.1, 0.03, 0.05), 0.006, Vector3(0, 0.7, 0.09), "#26292b r0.5")
	for x: float in [0.08, 0.12, 0.16]:
		shape.rounded(Vector3(0.026, 0.02, 0.04), 0.004, Vector3(x, 0.697, 0.135), "#d2571e r0.5" if x == 0.08 else "#26292b r0.5")
	shape.rounded(Vector3(0.18, 0.015, 0.18), 0.003, Vector3(-0.36, 0.008, 0.2), "#c9bfa4 r0.9", Vector3(0, 20, 0))
	MoonSurfaceKit.show_mesh(self, shape.finish(MoonSurfaceKit.paint(true)), Vector3.ZERO, turn)
	Blocks.add_shape(self, "Tape", Vector3(0.5, 0.68, 0.42), at + Vector3(0, 0.34, 0))
	for x: float in [-0.1, 0.1]:
		var reel := pivot(Vector3(x, 0.705, -0.04), turn)
		cylinder(0.085, 0.004, Vector3(0, 0.008, 0), "#c9cdd0 r0.3 m0.5", reel)
		cylinder(0.06 if x < 0 else 0.045, 0.008, Vector3(0, 0.001, 0), "#4a2f22 r0.5", reel)
		for k: int in 3:
			box(Vector3(0.02, 0.002, 0.05), Basis(Vector3.UP, TAU * k / 3.0) * Vector3(0, 0.011, 0.05), "#4a2f22 r0.5", reel).rotation.y = TAU * k / 3.0
		_reels.append(reel)
	var tag := words("RAIN ON A WINDOW\nNO THUNDER", 0.026, Vector3(0, 0.62, 0.183), Color("26302b"), "hand", turn)
	tag.shaded = true
	_rain = AudioStreamPlayer3D.new()
	_rain.stream = Sounds.stream("loop_hotel_odd_rain")
	_rain.unit_size = 5.0
	_rain.max_distance = 26.0
	_rain.volume_db = -5.0
	_rain.position = at + Vector3(0, 0.7, 0)
	add_child(_rain)
	handle("Play or stop the rain", Vector3(0.5, 0.25, 0.42), Vector3(0, 0.66, 0), func(_who: Player) -> void:
		rain_on = not rain_on
		sound("click", at)
		_show(), turn)


func _make_tv() -> void:
	var turn := pivot(Vector3(2.05, 0.06, 0.75))
	turn.rotation.y = deg_to_rad(-128) # It faces the sofa.
	var shape := MoonSurfaceShape.new()
	const CASE := "#6b4327 r0.4"
	shape.rounded(Vector3(0.74, 0.56, 0.42), 0.03, Vector3(0, 0.68, 0), CASE)
	shape.rounded(Vector3(0.42, 0.36, 0.2), 0.06, Vector3(-0.05, 0.68, -0.27), "#3a2a1c r0.8")
	shape.rounded(Vector3(0.7, 0.5, 0.02), 0.008, Vector3(0, 0.68, 0.207), "#d8c9a0 r0.5")
	shape.rounded(Vector3(0.52, 0.42, 0.03), 0.014, Vector3(-0.07, 0.68, 0.212), "#1a1c1c r0.4")
	for y: float in [0.82, 0.72]:
		shape.cylinder(0.026, 0.03, Vector3(0.272, y, 0.228), "#a8843c r0.35 m0.5", Vector3(90, 0, 0))
	for i: int in 5:
		shape.box(Vector3(0.09, 0.006, 0.006), Vector3(0.272, 0.5 + 0.025 * i, 0.219), "#6b4327 r0.5")
	for x: float in [-0.3, 0.3]:
		for z: float in [-0.13, 0.15]:
			shape.tube([Vector3(x * 1.15, 0, z * 1.3), Vector3(x, 0.41, z)], 0.014, "#3f2716 r0.5")
	for hand: float in [-1.0, 1.0]:
		shape.tube([Vector3(0, 0.96, -0.05), Vector3(hand * 0.24, 1.4, -0.08)], 0.004, STEEL, 5)
	shape.ball(Vector3(0.1, 0.06, 0.1), Vector3(0, 0.965, -0.05), BLACK)
	MoonSurfaceKit.show_mesh(self, shape.finish(MoonSurfaceKit.paint(true)), Vector3.ZERO, turn)
	Blocks.add_shape(self, "Television", Vector3(0.7, 0.95, 0.7), Vector3(2.05, 0.5, 0.75))
	_tube = ShaderMaterial.new()
	_tube.shader = load("res://game/props/moon/surface_tv.gdshader")
	_tube.set_shader_parameter(&"picture", load(MoonSurfaceKit.OWN + "tv.jpg"))
	var glass := QuadMesh.new()
	glass.size = Vector2(0.48, 0.36)
	glass.material = _tube
	MoonSurfaceKit.show_mesh(self, glass, Vector3(-0.07, 0.68, 0.2285), turn)
	handle("Turn the television on or off", Vector3(0.74, 0.6, 0.12), Vector3(0, 0.68, 0.22), func(_who: Player) -> void:
		tv_on = not tv_on
		sound("click", turn.position)
		_show(), turn)


## It opens on the Moon.
func _make_door() -> void:
	_door = AnimatableBody3D.new()
	_door.name = "Door"
	_door.sync_to_physics = false
	_door.position = Vector3(SIDE - 0.02, 0.06, DOOR.x + 0.03)
	add_child(_door)
	var long := DOOR.y - DOOR.x - 0.06
	var leaf := MoonSurfaceShape.new() # From its hinge toward +Z
	leaf.box(Vector3(0.04, 2.02, long), Vector3(0, 1.015, long / 2), "#5a6b4a r0.5")
	for hand: float in [-1.0, 1.0]:
		for one: Vector2 in [Vector2(0.55, 0.62), Vector2(1.42, 0.86)]:
			leaf.rounded(Vector3(0.014, one.y, long - 0.26), 0.005, Vector3(hand * 0.022, one.x, long / 2), "#66785a r0.5")
		leaf.ball(Vector3(0.055, 0.055, 0.055), Vector3(hand * 0.06, 1.0, long - 0.07), "#a8843c r0.3 m0.5")
	leaf.cylinder(0.012, 0.05, Vector3(0.01, 1.52, long / 2), "#a8843c r0.3 m0.5", Vector3(0, 0, 90))
	leaf.box(Vector3(0.012, 0.03, 0.16), Vector3(0.026, 1.25, long - 0.1), "#a8843c r0.3 m0.5")
	MoonSurfaceKit.show_mesh(self, leaf.finish(MoonSurfaceKit.paint(true)), Vector3.ZERO, _door)
	Blocks.add_shape(_door, "Leaf", Vector3(0.05, 2.02, long), Vector3(0, 1.01, long / 2))
	var number := words("4B", 0.09, Vector3(-0.031, 1.66, long / 2), Color("c8a050"), "serif_bold", _door)
	number.rotation.y = -PI / 2.0
	number.shaded = true
	var trim := MoonSurfaceShape.new()
	for z: float in [DOOR.x - 0.04, DOOR.y + 0.04]:
		trim.box(Vector3(0.05, 2.12, 0.09), Vector3(SIDE + 0.02, 1.12, z), "#ece4cc r0.6")
	trim.box(Vector3(0.05, 0.09, DOOR.y - DOOR.x + 0.17), Vector3(SIDE + 0.02, 2.16, (DOOR.x + DOOR.y) / 2), "#ece4cc r0.6")
	trim.rounded(Vector3(0.7, 0.02, 0.5), 0.008, Vector3(SIDE - 0.55, 0.03, (DOOR.x + DOOR.y) / 2), "#8a673e r1")
	MoonSurfaceKit.show_mesh(self, trim.finish(MoonSurfaceKit.paint(true)))
	var knob := handle("Open the door", Vector3(0.24, 0.5, 0.4), Vector3(0, 1.05, long - 0.2), func(_who: Player) -> void: pass, _door)
	knob.used.connect(func(_who: Player) -> void:
		door_open = not door_open
		knob.prompt = "Close the door" if door_open else "Open the door"
		sound("click", _door.position, 0.0, 0.6)
		var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		tween.tween_property(_door, ^"rotation:y", -1.75 if door_open else 0.0, 1.1).set_trans(Tween.TRANS_SINE))


func _show() -> void:
	for spot: SpotLight3D in _spots:
		spot.visible = lights_on
	for lens: MeshInstance3D in _glass:
		lens.visible = lights_on or lens.position.y < 0.5 # The shades stay, being cloth.
	(get_node(^"Lever") as Node3D).rotation.x = 0.0 if lights_on else PI * 0.8
	_tube.set_shader_parameter(&"on", 1.0 if tv_on else 0.0)
	if rain_on and not _rain.playing:
		_rain.play()
	elif not rain_on:
		_rain.stop()
	for i: int in _reels.size():
		if rain_on and not _reels[i].has_meta(&"turns"):
			var turn := create_tween().set_loops()
			turn.tween_property(_reels[i], ^"rotation:y", TAU, 2.6 - 0.5 * i).from(0.0)
			_reels[i].set_meta(&"turns", turn)
		elif not rain_on and _reels[i].has_meta(&"turns"):
			(_reels[i].get_meta(&"turns") as Tween).kill()
			_reels[i].remove_meta(&"turns")


func capture() -> Dictionary:
	return {"take": take, "lights": lights_on, "rain": rain_on, "tv": tv_on, "door": door_open, "answered": answered}


func restore(state: Dictionary) -> void:
	take = int(state.get("take", take))
	lights_on = bool(state.get("lights", lights_on))
	rain_on = bool(state.get("rain", rain_on))
	tv_on = bool(state.get("tv", tv_on))
	answered = int(state.get("answered", answered))
	door_open = bool(state.get("door", door_open))
	_door.rotation.y = -1.75 if door_open else 0.0
	_write()
	_show()


## For pictures.
func show_film() -> void:
	_mask.hide()
