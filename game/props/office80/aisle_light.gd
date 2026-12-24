class_name Office80AisleLight
extends Prop
## Fluorescent fixtures over an aisle that come on as somebody walks under them.
## The origin is on the ceiling, and the fixtures run along X, one every 3 m.
## Office80AisleWatch decides which are lit.

const SPACING := 3.0
const TUBE := 1.18

@export var length := 6.0

static var _housing: Mesh
static var _glass: Mesh
static var _paints: Array[StandardMaterial3D] = []

var _tubes: Array[MeshInstance3D] = []


func _ready() -> void:
	if _housing == null:
		_make_meshes()
	var count := maxi(roundi(length / SPACING), 1)
	for i: int in count:
		var at := Vector3((i - (count - 1) / 2.0) * SPACING, 0, 0)
		part(_housing, at)
		var tubes := part(_glass, at)
		tubes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_tubes.append(tubes)
		show_glow(i, 0.0)
	var watch := Office80AisleWatch.of(self)
	for i: int in count:
		var fixture := Office80AisleWatch.Fixture.new()
		fixture.place = to_global(_tubes[i].position)
		fixture.along = global_basis.x.normalized()
		fixture.half = SPACING / 2.0
		fixture.owner = self
		fixture.number = i
		watch.fixtures.append(fixture)


func _exit_tree() -> void:
	Office80AisleWatch.forget(self)


## Shows how bright one fixture's tubes are, from 0 to 1.
func show_glow(number: int, glow: float) -> void:
	var step := 0 if glow < 0.1 else (1 if glow < 0.75 else 2)
	_tubes[number].material_override = _paints[step]


static func _make_meshes() -> void:
	for glow: float in [0.0, 0.7, 3.2]:
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color("d9d8cc")
		paint.roughness = 0.4
		paint.emission_enabled = glow > 0.0
		paint.emission = Color("fff3d6") if glow > 1.0 else Color("e0a070")
		paint.emission_energy_multiplier = glow
		_paints.append(paint)
	var root := Prop.new()
	const ENAMEL := "#c6c3b2 r0.45"
	root.part(Shapes.prism(PackedVector2Array([Vector2(-0.05, 0), Vector2(0.05, 0), Vector2(0.05, -0.05), Vector2(0.15, -0.085), Vector2(0.15, -0.092), Vector2(0.046, -0.062),
			Vector2(-0.046, -0.062), Vector2(-0.15, -0.092), Vector2(-0.15, -0.085), Vector2(-0.05, -0.05)]), 1.3, Blocks.material(ENAMEL)), Vector3.ZERO).rotation.y = PI / 2.0
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			root.box(Vector3(0.02, 0.05, 0.026), Vector3(x * (TUBE / 2.0 + 0.012), -0.082, z * 0.06), "#b9b6a8 r0.5", root)
	root.cylinder(0.022, 0.035, Vector3(0.52, -0.078, 0), "#8e8a78 r0.4", root) # The motion eye.
	root.ball(0.014, Vector3(0.52, -0.097, 0), "#5a1512 r0.15", root)
	_housing = Office80Goods.join(root).mesh
	for old: Node in root.get_children():
		old.free()
	for z: float in [-1.0, 1.0]:
		root.tube([Vector3(-TUBE / 2.0, -0.092, z * 0.06), Vector3(TUBE / 2.0, -0.092, z * 0.06)], 0.013, "white_gloss")
	_glass = Office80Goods.join(root).mesh
	root.free()
