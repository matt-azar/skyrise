class_name HauntedLantern
extends Held
## The Merrows' spirit lantern. F turns its shutter: plain light for the dark
## rooms, or spirit light, which shows what a HauntedVeil hides.

const ID := &"spirit_lantern"
const SPIRIT := Color(0.42, 0.95, 0.72)
const PLAIN := Color(1.0, 0.7, 0.4)

var is_spirit := false

var _light: OmniLight3D
var _glass: MeshInstance3D


## How well a point is lit by spirit light, from 0 to 1.
static func shining_on(from: Node, point: Vector3, reach := HauntedVeil.REACH) -> float:
	for lantern: Node in from.get_tree().get_nodes_in_group(ID):
		var lit := lantern as HauntedLantern
		if lit.is_spirit and lit.is_inside_tree():
			var away := lit.global_position.distance_to(point)
			if away < reach:
				return clampf(remap(away, reach, reach * HauntedVeil.CLEAR / HauntedVeil.REACH, 0.0, 1.0), 0.0, 1.0)
	return 0.0


func _init() -> void:
	super(ID, "Spirit lantern", Vector3(0.14, 0.3, 0.14))
	verb = "Turn the shutter"
	on_use = func(_player: Player) -> void: turn(not is_spirit)
	pose = Transform3D(Basis.from_euler(Vector3(0.05, 0.3, 0)), Vector3(0.3, -0.42, -0.62))
	mass = 0.8
	_build()


func _enter_tree() -> void:
	add_to_group(ID)
	turn(is_spirit, false)


func turn(spirit: bool, heard := true) -> void:
	is_spirit = spirit
	var color := SPIRIT if spirit else PLAIN
	_light.light_color = color
	_light.light_energy = 1.0 if spirit else 1.3
	_glass.material_override = Blocks.paint("#%s r0.3 g%s" % [color.to_html(false), "2.4" if spirit else "2.0"])
	if heard and is_inside_tree():
		Sounds.play(self, "haunted_shutter", Vector3.ZERO, -10.0)


func _build() -> void:
	var iron := "haunted_iron"
	var brass := "haunted_brass"
	Blocks.add_mesh(self, "Foot", Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.062, 0.012), Vector2(0.05, 0.03), Vector2(0.044, 0.05), Vector2(0, 0.05)]), Blocks.material(brass)), Vector3.ZERO)
	_glass = Blocks.add_mesh(self, "Glass", Blocks.cylinder_mesh(Vector3(0.062, 0.11, 0.062), "#ffffff"), Vector3(0, 0.105, 0))
	for i: int in 6:
		var around := Vector3(0.043, 0, 0).rotated(Vector3.UP, TAU * i / 6.0)
		Blocks.add_mesh(self, "Bar%d" % i, Blocks.box_mesh(Vector3(0.005, 0.116, 0.005), iron), around + Vector3(0, 0.107, 0))
	Blocks.add_mesh(self, "Cap", Shapes.lathe(PackedVector2Array([Vector2(0, 0.075), Vector2(0.014, 0.07), Vector2(0.018, 0.05), Vector2(0.03, 0.035), Vector2(0.054, 0.012), Vector2(0.054, 0), Vector2(0, 0)]), Blocks.material(brass)), Vector3(0, 0.162, 0))
	Blocks.add_mesh(self, "Ring", Shapes.tube(PackedVector3Array(range(17).map(func(i: int) -> Vector3: return Vector3(cos(PI * i / 16.0) * 0.05, 0.19 + sin(PI * i / 16.0) * 0.09, 0))), 0.003, Blocks.material(iron)), Vector3.ZERO)
	_light = OmniLight3D.new()
	_light.position = Vector3(0, 0.12, 0)
	_light.omni_range = 7.0
	_light.light_specular = 0.2
	_light.light_bake_mode = Light3D.BAKE_DISABLED
	add_child(_light)
