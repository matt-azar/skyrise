extends Prop
## The coverage map: every lamp is a set tuned to Channel 45 tonight. There are
## always a few more than last time you looked.

const SIZE := Vector2(2.3, 1.3)
const MOST := 420
const PACE := 2.5

var count := 60

var _sets: MultiMesh
var _wait := PACE
var _tally: Label3D


func _ready() -> void:
	remember()
	var sheet := SubViewport.new()
	sheet.size = Vector2i(1150, 650)
	sheet.disable_3d = true
	sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(sheet)
	sheet.add_child(Chart.new())
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = sheet.get_texture()
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	paper.roughness = 0.5
	var quad := QuadMesh.new()
	quad.size = SIZE
	quad.material = paper
	part(quad, Vector3(0, SIZE.y / 2.0 + 0.05, 0.042))
	_sets = MultiMesh.new()
	_sets.transform_format = MultiMesh.TRANSFORM_3D
	_sets.mesh = Blocks.box_mesh(Vector3(0.007, 0.007, 0.004), "#ffc060 g3")
	_sets.instance_count = MOST
	var dice := RandomNumberGenerator.new()
	dice.seed = 45
	var land := Chart.land()
	for i: int in MOST:
		var at := Vector2.ZERO
		while true: # Thicker near the tower, and never in the water.
			at = Vector2(575, 330) + Vector2.from_angle(dice.randf() * TAU) * 320.0 * pow(dice.randf(), 0.8)
			if land.any(func(shape: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(at, shape)):
				break
		_sets.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3((at.x / 1150.0 - 0.5) * SIZE.x, (1.0 - at.y / 650.0) * SIZE.y + 0.05, 0.045)))
	var lamps := MultiMeshInstance3D.new()
	lamps.multimesh = _sets
	lamps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lamps)
	_tally = words("", 0.06, Vector3(0.78, 0.16, 0.048), Color("#ffc060"), "terminal")
	handle("Count the sets", Vector3(SIZE.x, SIZE.y, 0.06), Vector3(0, SIZE.y / 2.0, 0.05), func(_player: Player) -> void:
		Captions.say(self, "%d sets on. By the look of the city, nobody home." % (count * 4500))
		sound("click", Vector3(0, 0.6, 0), -12.0))
	_show()


func capture() -> Variant:
	return count


func restore(state: Variant) -> void:
	count = clampi(int(state), 60, MOST)
	_show()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0 and count < MOST:
		_wait = PACE
		count += 1
		_show()


func _show() -> void:
	_sets.visible_instance_count = count
	_tally.text = "SETS ON: %d" % (count * 4500)


## The harbor, simplified, with rings of signal.
class Chart extends TapeArt:
	func _init() -> void:
		size = Vector2(1150, 650)

	func _process(_delta: float) -> void:
		pass

	static func land() -> Array[PackedVector2Array]:
		return [
			PackedVector2Array([Vector2(0, 0), Vector2(610, 0), Vector2(566, 150), Vector2(520, 290), Vector2(492, 380), Vector2(430, 420), Vector2(400, 480), Vector2(330, 500), Vector2(300, 650), Vector2(0, 650)]),
			PackedVector2Array([Vector2(640, 40), Vector2(662, 90), Vector2(618, 220), Vector2(566, 350), Vector2(538, 412), Vector2(520, 396), Vector2(536, 320), Vector2(580, 180)]),
			PackedVector2Array([Vector2(660, 0), Vector2(1150, 0), Vector2(1150, 60), Vector2(900, 120), Vector2(780, 140), Vector2(700, 120), Vector2(684, 70)]),
			PackedVector2Array([Vector2(690, 180), Vector2(790, 190), Vector2(920, 170), Vector2(1150, 110), Vector2(1150, 470), Vector2(900, 510), Vector2(700, 520), Vector2(590, 500), Vector2(570, 440), Vector2(620, 330)]),
			PackedVector2Array([Vector2(400, 520), Vector2(480, 500), Vector2(500, 540), Vector2(420, 620), Vector2(350, 630)]),
		]

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#1d4a55"))
		for shape: PackedVector2Array in land():
			draw_colored_polygon(shape, Color("#cbb98c"))
			draw_polyline(shape + PackedVector2Array([shape[0]]), NAVY, 3)
		for i: int in 5:
			draw_arc(Vector2(588, 285), 70.0 + i * 78.0, 0, TAU, 96, Color(ORANGE, 0.9 - i * 0.14), 4)
		draw_circle(Vector2(588, 285), 11, ORANGE)
		draw_rect(Rect2(0, 0, 1150, 62), NAVY)
		draw_string(Lettering.font("round"), Vector2(28, 45), "WHERE CHANNEL 45 IS SEEN", HORIZONTAL_ALIGNMENT_LEFT, -1, 36, CREAM)
		draw_rect(Rect2(820, 540, 330, 110), NAVY)
