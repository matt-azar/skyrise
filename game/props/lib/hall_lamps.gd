class_name LibHallLamps
extends Prop
## Every reading lamp on the long tables. Each has a chain that works. The light in the
## glass is only paint: the last lamp touched is the one that really shines, and until
## then it is the night reader's.

const GROUP := &"lib_hall_lamps"
const TOP := 0.385 ## The top of the glass, above the table's spine.
const GLASS := "res://game/props/lib/hall_lamp_glass.gdshader"
const PULL_SECONDS := 0.16

## The tables' x, and the lamps' z along each of them.
@export var tables: Array = []
@export var places: Array = []
## The lamps that are out to begin with.
@export var dark: Array = []
## The night reader's.
@export var reader := 12

var lit: Array[bool] = []

var _glass: MultiMesh
var _light: OmniLight3D
var _shining := -1


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	var many := tables.size() * places.size()
	var bodies := _copies(_body(), many, false)
	_glass = _copies(_shade(), many, true)
	for i: int in many:
		var at := place_of(i)
		bodies.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
		_glass.set_instance_transform(i, Transform3D(Basis.IDENTITY, at))
		lit.append(i not in dark)
		handle("Pull the chain", Vector3(0.36, 0.22, 0.36), at + Vector3(0, 0.3, 0), func(_player: Player) -> void: pull(i))
	_light = lamp(Vector3.ZERO, Color("ffcf94"), 1.5, 3.4)
	for i: int in many:
		_glass.set_instance_custom_data(i, Color(1.0 if lit[i] else 0.0, 0, 0))
	_shine(reader)


## Where a lamp stands, from the prop.
func place_of(i: int) -> Vector3:
	return Vector3(tables[i / places.size()], 0, places[i % places.size()])


func pull(i: int) -> void:
	sound("office80_pull_chain", place_of(i) + Vector3(0.1, 0.2, 0), -12.0, randf_range(0.96, 1.05))
	set_lit(i, not lit[i])


func set_lit(i: int, now: bool) -> void:
	lit[i] = now
	_glass.set_instance_custom_data(i, Color(1.0 if now else 0.0, 0, 0))
	if now:
		_shine(i)
	elif i == _shining:
		_shining = -1
		_light.hide()


## The real light goes to this lamp.
func _shine(i: int) -> void:
	_shining = i
	_light.position = place_of(i) + Vector3(0, 0.2, 0)
	_light.visible = lit[i]


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	var list := state as Array
	for i: int in mini(list.size(), lit.size()):
		lit[i] = bool(list[i])
		_glass.set_instance_custom_data(i, Color(1.0 if lit[i] else 0.0, 0, 0))
	_shine(reader)


func _copies(mesh: Mesh, many: int, custom: bool) -> MultiMesh:
	var copies := MultiMesh.new()
	copies.transform_format = MultiMesh.TRANSFORM_3D
	copies.use_custom_data = custom
	copies.mesh = mesh
	copies.instance_count = many
	var node := MultiMeshInstance3D.new()
	node.multimesh = copies
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return copies


func _body() -> ArrayMesh:
	var brass := "lib_brass_loose"
	var pieces: Array[Array] = [
		[Ironwork.spun([Vector2(0.085, 0), Vector2(0.09, 0.012), Vector2(0.06, 0.028), Vector2(0.025, 0.04), Vector2(0.016, 0.07), Vector2(0.011, 0.12), Vector2(0.017, 0.14), Vector2(0.011, 0.16), Vector2(0.011, 0.3)] as Array[Vector2], brass, 14), Vector3.ZERO],
		[Ironwork.spun([Vector2(0.055, 0), Vector2(0.05, 0.012), Vector2(0.02, 0.022), Vector2(0.012, 0.04), Vector2(0.004, 0.05)] as Array[Vector2], brass, 12), Vector3(0, TOP - 0.008, 0)],
		[Ironwork.box(Vector3(0.004, 0.14, 0.004), 0.0, brass), Vector3(0.105, 0.21, 0)],
		[Shapes.sphere(Vector3.ONE * 0.016, Blocks.material(brass), 6), Vector3(0.105, 0.14, 0)],
	]
	for i: int in 3: # The arms that hold the glass
		var way := Basis(Vector3.UP, TAU * i / 3.0)
		pieces.append([Ironwork.box(Vector3(0.17, 0.005, 0.005), 0.0, brass), Transform3D(way, way * Vector3(0.085, 0.262, 0))])
	return Ironwork.join(pieces, "lib_hall_lamp")


func _shade() -> ArrayMesh:
	var look := ShaderMaterial.new()
	look.shader = load(GLASS) as Shader
	return Shapes.lathe(PackedVector2Array([Vector2(0.172, 0.248), Vector2(0.176, 0.256), Vector2(0.168, 0.3), Vector2(0.14, 0.343), Vector2(0.095, 0.371), Vector2(0.052, TOP - 0.004)]), look, 20)
