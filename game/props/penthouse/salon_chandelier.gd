extends Prop
## The salon's chandelier. The brass is the prop's boxes, and the glass that
## glows is made here. The house panel in the foyer sets how bright it is.

const GROUP := &"salon_chandelier"
const GLOW := 3.4
const LIGHT := 3.2

var level := 1.0

var _glass: StandardMaterial3D
var _light: OmniLight3D
var _tween: Tween


func _ready() -> void:
	add_to_group(GROUP)
	_glass = StandardMaterial3D.new()
	_glass.albedo_color = Color(0.9, 0.84, 0.72)
	_glass.roughness = 0.35
	_glass.emission_enabled = true
	_glass.emission = Color(1.0, 0.72, 0.42)
	for ring: Array in [[1.15, -1.93, 0.28], [0.82, -2.25, 0.28], [0.5, -2.57, 0.28]]:
		var radius: float = ring[0]
		var drum: Array[Vector2] = [Vector2(radius - 0.04, 0), Vector2(radius, 0), Vector2(radius, ring[2]), Vector2(radius - 0.04, ring[2])]
		var mesh := Shapes.lathe(PackedVector2Array(drum), _glass, 48)
		part(mesh, Vector3(0, ring[1], 0))
		var under: Array[Vector2] = [Vector2(maxf(radius - 0.36, 0.0), 0.005), Vector2(radius - 0.04, 0.005)]
		part(Shapes.lathe(PackedVector2Array(under), _glass, 48), Vector3(0, ring[1], 0))
	# A crown of glass blades standing on the widest ring.
	var blades := MultiMesh.new()
	blades.transform_format = MultiMesh.TRANSFORM_3D
	var blade := Blocks.box_mesh(Vector3(0.11, 1.0, 0.02), "lamp_glow")
	blade.material = _glass
	blades.mesh = blade
	blades.instance_count = 36
	for i: int in 36:
		var tall: float = [0.42, 0.3, 0.2][absi(i % 6 - 3) % 3]
		var turn := Basis(Vector3.UP, TAU * i / 36.0)
		blades.set_instance_transform(i, Transform3D(turn.scaled_local(Vector3(1, tall, 1)), turn * Vector3(0, -1.64 + tall / 2.0, 1.12)))
	var crown := MultiMeshInstance3D.new()
	crown.multimesh = blades
	crown.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(crown)
	_light = lamp(Vector3(0, -3.2, 0), Color("ffc07a"), LIGHT, 13.0)
	_light.omni_attenuation = 0.8
	_show(level)


func set_level(to: float, instant := false) -> void:
	if _tween != null:
		_tween.kill()
	if instant:
		_show(to)
		return
	_tween = create_tween()
	_tween.tween_method(_show, level, to, 1.6).set_trans(Tween.TRANS_SINE)


func _show(now: float) -> void:
	level = now
	# Bulbs redden as they dim.
	var warm := Color(1.0, 0.45, 0.16).lerp(Color(1.0, 0.72, 0.42), now)
	_glass.emission = warm
	_glass.emission_energy_multiplier = GLOW * now
	_light.light_color = Color(1.0, 0.55, 0.25).lerp(Color("ffc07a"), now)
	_light.light_energy = LIGHT * now
	_light.visible = now > 0.01
